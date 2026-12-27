import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:geolocator/geolocator.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sixam_mart_delivery/features/address/domain/models/record_location_body_model.dart';
import 'package:sixam_mart_delivery/features/auth/controllers/auth_controller.dart';
import 'package:sixam_mart_delivery/features/profile/controllers/profile_controller.dart';
import 'package:sixam_mart_delivery/features/profile/domain/services/profile_service.dart';
import 'package:sixam_mart_delivery/features/ride_module/ride_order/controllers/ride_controller.dart';
import 'package:sixam_mart_delivery/helper/location_point_buffer.dart';
import 'package:sixam_mart_delivery/helper/ride_location_dispatcher.dart';
import 'package:sixam_mart_delivery/helper/ride_meter_service.dart';
import 'package:sixam_mart_delivery/helper/location_send_gate_helper.dart';
import 'package:sixam_mart_delivery/helper/ride_background_location_service.dart';
import 'package:sixam_mart_delivery/helper/rider_gps_stream.dart';
import 'package:sixam_mart_delivery/util/app_constants.dart';
import 'package:sixam_mart_delivery/util/enums.dart';

/// The one place the rider's own position leaves the app.
///
/// It owns both ways of reporting and the switch between them:
///
/// * **the resting clock** — every [AppConstants.locationRecordInterval] it reads a fix and reports
///   it to `record-location`, which is what a driver who is not on a ride sends — over the websocket
///   where the server has one, and over http otherwise.
/// * **the ride stream** — a subscription to [RiderGpsStream], far faster, whose fixes go to the ride
///   `track` endpoint.
///
/// [setRideId] is the switch. A ride id means the stream is the record of where the driver is, so
/// the clock stands down; clearing it stops the stream and the clock takes over again. Because one
/// object owns the stream, the id and the clock, there is no flag another screen can leave set and
/// no way for both to be quiet at once — which is what used to strand the driver's position.
///
/// It is the ride that holds the id, not a screen: `RideController` sets it while the journey is
/// live and clears it when it ends. The stream carries the idle and delay meters as well as
/// `track`, and those are the ride's money — they cannot stop because the driver put the map down.
///
/// While a ride is being tracked the stream keeps running with the app off screen: Android holds it
/// open behind a foreground-service notification, iOS behind the background location mode. There
/// the fix goes to `record-location` and nowhere else — one carrier per fix, and the same one
/// [RideBackgroundLocationService] uses, so nothing about what the server receives depends on which
/// of the two is awake. `ride/track` is the foreground's carrier here; only with the app gone does
/// [RideBackgroundLocationService] ping it, alongside `record-location`, for the ride's own record.
///
/// [RideBackgroundLocationService] is brought up only where both halves are true at once — a ride
/// in progress and the app off screen — whichever of the two becomes true last. Between rides the
/// backgrounded app runs no service at all and reports nothing; see
/// [_handOverToBackgroundService].
///
/// Whoever wants to draw the fixes listens to [fixes] rather than opening a stream of its own, so
/// there is exactly one GPS subscription in the app however many screens are watching.
class RiderLocationSender {
  RiderLocationSender._();

  static final RiderLocationSender instance = RiderLocationSender._();

  final LocationSendGate _gate = LocationSendGate();

  /// The resting clock.
  Timer? _timer;
  bool get isRunning => _timer != null;

  /// The ride stream.
  StreamSubscription<Position>? _streamSubscription;
  final StreamController<Position> _fixes = StreamController<Position>.broadcast();

  /// Every fix the ride stream delivers, for whoever is drawing them.
  Stream<Position> get fixes => _fixes.stream;

  /// The ride the stream was started for, or null when no ride is being tracked.
  String? _rideId;

  /// A tick is still resolving an address and a zone when the next one fires, and two reports of the
  /// same position racing each other is how one of them ends up overwriting the other's anchor.
  bool _reporting = false;

  /// The last body that was actually sent, for whoever wants to read back the driver's position.
  RecordLocationBodyModel? _lastSent;
  RecordLocationBodyModel? get lastSent => _lastSent;

  /// The latest fix whose send failed. The next tick sends it again if it has no newer one of its
  /// own; one fix, never a queue.
  Position? _undelivered;

  /// The last `location` string the geocoder gave, and where and when it was asked. A send uses it
  /// as it stands and never waits for a new one. See [_addressFor].
  String? _address;
  Position? _addressAskedAt;
  DateTime? _addressAskedTime;
  bool _resolvingAddress = false;

  /// Whether the app is off screen — backgrounded, locked, or on its way out.
  bool _isBackgrounded = false;

  /// Watches the app leave and come back, for as long as a ride is being tracked. Nothing listens
  /// between rides: the resting clock has nothing to do differently off screen, and on iOS it is
  /// suspended there anyway.
  AppLifecycleListener? _lifecycleListener;

  /// Whether the open ride stream is the one putting up the location notification, as settled when
  /// it was opened. Null while no stream is open.
  ///
  /// Kept so [_syncRideStreamNotificationOwner] can tell a change in ownership from no change, and
  /// re-open the stream only where there is something to fix.
  bool? _streamCarriesOwnNotification;

  /// The last fix the ride stream delivered. The moment the app goes off screen there is then a
  /// position to sync straight away, rather than a wait for the next fix that on a driver sitting at
  /// a light can be minutes.
  Position? _lastRideFix;

  /// When the `track` marker the background service reads was last refreshed, and how often it is
  /// worth refreshing. See [_publishTrackPing].
  DateTime? _lastTrackPingPublishedAt;
  static const Duration _trackPingPublishInterval = Duration(seconds: 3);

  /// Whether the driver is on duty.
  ///
  /// A driver who switched themselves offline is not carrying anything, and nothing of theirs
  /// should be reported from the background. Only an explicit `0` counts as off: the profile may not
  /// be loaded yet, and reading "not yet known" as offline would keep a live ride from reporting.
  bool get _isDriverOffline {
    if(!Get.isRegistered<ProfileController>()) return false;
    return Get.find<ProfileController>().profileModel?.active == 0;
  }

  /// Whether the ride stream is standing in for the resting clock.
  ///
  /// Asked of the subscription, not of the id alone: a ride id with no stream behind it — permission
  /// refused, the stream died — is reporting nothing, and then the clock has to take over rather
  /// than stay quiet on its behalf.
  bool get isRideTrackingActive => _rideId != null && _streamSubscription != null;

  /// A delivery shift keeps the background service up for as long as the driver is online.
  bool get _isDeliveryMode => AppConstants.appMode == AppMode.delivery;

  /// Starts the resting clock. A no-op while it is already running, so a repeated call does not
  /// reset the clock or send an extra report.
  void start() {
    if(isRunning) return;
    _timer?.cancel();
    _timer = Timer.periodic(AppConstants.locationRecordInterval, (_) => reportNow());

    /// Watched for the whole shift, not just for a ride: the app can be put down and picked up
    /// between rides, and the lifecycle state this tracks is what tells a ride starting later
    /// whether it is starting into a backgrounded app.
    _lifecycleListener ??= AppLifecycleListener(onStateChange: _onLifecycleState);

    /// The clock above is started first and does not wait: whatever comes of the handover below,
    /// the driver's position keeps being reported on the interval.
    _beginReporting();
  }

  /// Takes reporting back into the app, and makes the shift's first report.
  ///
  /// The background service is for the time the app is not running. While the app is on screen it
  /// reports through its own flow — which is the one everything else in the app hangs off, the
  /// profile, the zone header and the screens that read where the driver was last seen — so a
  /// service still up from before is taken down rather than left reporting alongside it. There
  /// can be one: the app was killed mid-ride and has just been relaunched.
  ///
  /// A ride can already be streaming when this runs — the driver toggles themselves online from the
  /// map, or the app comes back on screen mid-ride — so which of the two carries the foreground
  /// notification is settled behind the answer. A profile refresh no longer gets here ([start] is a
  /// no-op while running), and does not need to: every start of the service goes through
  /// [_handOverToBackgroundService], which settles it right after.
  Future<void> _beginReporting() async {
    try {
      /// Between rides only. A tracked ride keeps the service up for its whole length, because the
      /// app can lose the process at a moment it gets no say in: a swipe from the recents switcher
      /// kills it before `paused` is delivered, and anything started from that callback is racing
      /// the process's own death. Up from the start of the ride, it is already there to be left
      /// behind, and it idles while the app is in front.
      if(_rideId == null) {
        if(_isDeliveryMode) {
          // Back on screen, so an order the service was ringing has been seen.
          await Get.find<SharedPreferences>().remove(AppConstants.pendingOrderAlert);
          await _handOverToBackgroundService();
        } else {
          await RideBackgroundLocationService.stop();
        }
      }
      await _syncRideStreamNotificationOwner();
    } catch(e) {
      // Never at the cost of the report below: a service that will not come down is still a driver
      // this isolate has to report for.
      debugPrint('background location service handover skipped: $e');
    }

    await reportNow();
  }

  /// Stops everything: the clock, the ride stream, the background service and the ride id with it.
  ///
  /// This is the driver going off duty or logging out, which is the one thing that must take the
  /// background service down — nothing else will, and a service left running would keep reporting
  /// the position of someone who is no longer working.
  void stop() {
    _timer?.cancel();
    _timer = null;
    _stopRideStream();
    RiderGpsStream.instance.stop();

    // The shift's, so it goes with the shift and not with a ride.
    _lifecycleListener?.dispose();
    _lifecycleListener = null;
    _isBackgrounded = false;

    RideBackgroundLocationService.stop();
    _rideId = null;
    reset();
  }

  /// Clears what is in flight. [lastSent] deliberately survives: it is a record of where the driver
  /// was, not live state, and the order screens draw their marker from it — forgetting it on a stop
  /// is how that marker ends up at 0, 0.
  void reset() {
    _gate.reset();
    _reporting = false;
    _undelivered = null;
  }

  /// Signing out is the one time [lastSent] must go: it is the last rider's position.
  void forgetLastSent() => _lastSent = null;

  /// Points the sender at a ride, or clears it.
  ///
  /// With an id the GPS stream opens and its fixes go to `track`; without one the stream closes and
  /// the resting clock reports again. Setting the same id twice leaves the running stream alone.
  Future<void> setRideId(String? rideId) async {
    if(rideId == _rideId) return;

    _rideId = rideId;

    // Reset on both edges, so the first report after a switch is always sent however far the driver
    // moved while the other pipe had them.
    _gate.reset();
    _undelivered = null;

    if(rideId == null) {
      RideMeterService.instance.stop();
      _stopRideStream();
      // Between rides nothing keeps the GPS open; each tick of the resting clock opens it for one read.
      RiderGpsStream.instance.stop();

      /// The ride is what the service was up for, and a ride can end with the app off screen — the
      /// driver completes it from the notification, or the server ends it under them. Nothing else
      /// would take it down until they went off duty, and until then it would be reporting the
      /// position of someone carrying nobody.
      await RideBackgroundLocationService.stop();
      return;
    }
    await _startRideStream();

    // After the stream, so the meters' subscription finds a stream to listen to.
    RideMeterService.instance.start();
  }

  Future<void> _startRideStream() async {
    if(_streamSubscription != null) return;

    /// Before the permission check, not after it. A ride whose stream cannot open is the one that
    /// needs the handover most — off screen the resting clock is suspended and the driver, with a
    /// passenger aboard, reports nothing at all — and returning below without this listener meant
    /// the app never learnt it had been put down, so the service was never raised.
    _lifecycleListener ??= AppLifecycleListener(onStateChange: _onLifecycleState);

    // A quiet check. Asking the driver for permission belongs to the screen that can show them a
    // dialog, not to a singleton reporting in the background.
    final LocationPermission permission = await Geolocator.checkPermission();
    if(permission == LocationPermission.denied || permission == LocationPermission.deniedForever) {
      debugPrint('ride location stream not started: permission $permission');
      // With a ride on and no stream, the service is the only thing that can report at all.
      await _handOverToBackgroundService();
      return;
    }

    /// Raised with the ride, not when the app is put down.
    ///
    /// Waiting for [_onLifecycleState] was enough for the driver who presses home: `paused`
    /// arrives, the service goes up, and killing the app afterwards leaves it running. It was never
    /// enough for the driver who opens the recents switcher and swipes the app away — the process
    /// dies before that state is delivered, or before `startService` has answered, and they were
    /// left with no notification and nothing reporting a ride they were still driving.
    ///
    /// Up for the whole ride, the service only ever *exists*; which of the two is actually
    /// reporting is settled by the track-ping hold, not by whether it is running — see the guard in
    /// [_recordRideFix], which is what made an earlier attempt at this silence both sides.
    ///
    /// Ahead of the stream, not after it: [_openRideStream] settles which of the two puts up the
    /// notification by asking whether the service holds the slot, and asking before starting it
    /// would answer no — the stream would raise a notification of its own and the service a second
    /// one a moment later, and the driver would watch them both appear.
    await _handOverToBackgroundService();

    await _openRideStream();
  }

  /// Opens the GPS subscription, behind whichever of the two foreground notifications is not
  /// already on the driver's screen.
  Future<void> _openRideStream() async {
    final bool withOwnNotification = await _shouldStreamCarryOwnNotification();

    // Answering took a platform round trip, and the ride can have ended or the stream been opened
    // by the caller behind us while it was in flight.
    if(_rideId == null || _streamSubscription != null) return;

    _streamCarriesOwnNotification = withOwnNotification;
    // Before [RiderGpsStream.start], so the stream opens under the ride's settings; one already open
    // for something else is reopened under them.
    RiderGpsStream.instance.setRideMode(live: true, withForegroundNotification: withOwnNotification);
    RiderGpsStream.instance.start();
    _streamSubscription = RiderGpsStream.instance.frames.listen(_onRideFix, onError: (Object e) {
      debugPrint('ride location stream error: $e');
    });
  }

  /// Whether the ride stream has to put up a notification of its own, which is only where
  /// [RideBackgroundLocationService] has not already put up the same one.
  ///
  /// Asked of the platform, because the one thing worse than no notification is two of them saying
  /// the same thing.
  Future<bool> _shouldStreamCarryOwnNotification() async {
    if(!GetPlatform.isAndroid) return false;
    return !await RideBackgroundLocationService.isHoldingServiceSlot();
  }

  /// Re-opens the ride stream when the background service has come up, or gone down, since the
  /// stream was opened.
  ///
  /// Which of the two puts up the notification is settled once, when the stream opens, and it can
  /// stop being true afterwards: the service goes up on a later [start] after an earlier one was
  /// refused, leaving two notifications; or it stands itself down on a rejected token, leaving the
  /// stream with no foreground service at all and Android free to stop feeding it in the
  /// background. Either way the stream is re-opened to match.
  Future<void> _syncRideStreamNotificationOwner() async {
    if(_streamSubscription == null) return;

    final bool withOwnNotification = await _shouldStreamCarryOwnNotification();
    if(withOwnNotification == _streamCarriesOwnNotification) return;

    await _streamSubscription?.cancel();
    _streamSubscription = null;
    await _openRideStream();
  }

  void _stopRideStream() {
    // No fixes after this, so nothing would ever end an idle stop the ride controller is timing.
    if(Get.isRegistered<RideController>()) {
      RideMeterService.instance.pauseIdleTracking();
    }

    _streamSubscription?.cancel();
    _streamSubscription = null;
    // Back to the resting settings, which also takes down the stream's own notification.
    RiderGpsStream.instance.setRideMode(live: false);

    _streamCarriesOwnNotification = null;
    _clearTrackPing();
    _lastRideFix = null;
    // The intervals are the dispatcher's now, and a new ride should not wait out the last one's.
    RideLocationDispatcher.instance.reset();
    LocationPointBuffer.instance.clear();
  }

  /// The app leaving the screen or coming back to it, while a ride is being tracked.
  ///
  /// `inactive` is not a departure — it is also the app switcher, the notification shade and an
  /// incoming call, and treating it as one would sync twice for every glance at a notification.
  void _onLifecycleState(AppLifecycleState state) {
    final bool offScreen = state == AppLifecycleState.paused
        || state == AppLifecycleState.hidden
        || state == AppLifecycleState.detached;

    if(offScreen == _isBackgrounded) return;
    _isBackgrounded = offScreen;

    // Nothing reports an idle driver off screen, so nothing needs the GPS. [reportNow] reopens it.
    if(offScreen && _rideId == null) RiderGpsStream.instance.stop();

    if(!offScreen) {
      /// Back on screen, so reporting comes back to the app and the service goes down with its
      /// notification. [_beginReporting] is the same handover [start] makes, and it re-settles
      /// which of the two carries the notification — the moment the driver is looking at them.
      _beginReporting();
      return;
    }

    /// Sent before the service is started below, so it goes while this isolate is still the one
    /// reporting: the server then has the driver's position as of the moment the app went away.
    /// On `detached` the process may not live long enough for the call to land — it is the same
    /// send either way, and best effort is all there is to have.
    final Position? fix = _lastRideFix;
    if(fix != null) {
      // Named, not asked for: the socket is on its way down with the app, and a trigger into it
      // would answer success while reaching nobody.
      _recordRideFix(fix, forceChannel: RideLocationChannel.recordLocation);
    }
    _handOverToBackgroundService();
  }

  /// Hands reporting to the background service as the app leaves the screen.
  ///
  /// This is the whole reason the service exists: from here the app's own clock is suspended by the
  /// platform and the process may be killed outright, and neither is anything the driver did. Once
  /// it is up, [reportNow] and [_recordRideFix] stand down for it.
  ///
  /// Never for a driver who is offline: the service outlives the app, and one started for someone
  /// who has gone off duty would keep reporting their position with nothing on screen to say so.
  ///
  /// Never without a ride either. An idle driver off screen has nothing the service is for — no
  /// passenger whose position anyone is waiting on — and the cost of starting it anyway is a
  /// permanent notification and a GPS read every interval for the rest of their shift. The price of
  /// this is that an idle driver stops reporting while the app is away: the resting clock is a
  /// plain [Timer] and the platform suspends it, so nothing of theirs is sent until they open the
  /// app again.
  ///
  /// The ride is read off [_rideId] rather than [isRideTrackingActive], which also wants a live
  /// stream behind it. A ride whose stream never opened or has died is the one case that needs
  /// this service most: off screen the resting clock that would otherwise cover it is suspended,
  /// so refusing here on a dead stream would leave a driver with a passenger reporting nothing at
  /// all.
  Future<void> _handOverToBackgroundService() async {
    if(_isDriverOffline) return;
    if(_rideId == null && !_isDeliveryMode) return;

    try {
      await RideBackgroundLocationService.start();
      // The stream's own notification and the service's are the same thing to the driver, so only
      // one of them puts it up — which one depends on the service that has just come up.
      await _syncRideStreamNotificationOwner();
    } catch(e) {
      debugPrint('background location service start skipped: $e');
    }
  }

  /// Reports a ride fix to `record-location` when `track` cannot carry it.
  ///
  /// The ride stream is normally the only reporter during a ride, and `track` is what it reports
  /// to. Where the endpoint refuses the ride's current status there is nothing else carrying the
  /// driver's position, and a driver nobody can see is worse than a position the ride's own record
  /// does not have. Same rate limit and same gate as the backgrounded case below.
  Future<void> recordRideFix(Position fix) => _recordRideFix(fix);

  /// Reports a ride fix over whichever carrier is not `track`.
  ///
  /// Two cases reach it. The driver's position goes by pusher while the server wants it there —
  /// `track` is not called at all then — and it goes to `record-location` while the app is off
  /// screen, because everything else that reads where this driver is (the order screens, the admin
  /// map, the zone they count against) reads that endpoint, and the resting clock that normally
  /// tells it is suspended the moment the app is put down.
  ///
  /// The interval is the dispatcher's, per carrier, so this no longer keeps a clock of its own: it
  /// had one of `locationRecordInterval`, which would have held a pusher fix to ten seconds where
  /// four is asked for. The distance gate still applies.
  Future<void> _recordRideFix(Position fix, {RideLocationChannel? forceChannel}) async {
    if(_reporting) return;

    /// Yielded to only when this app has no stream of its own to report from.
    ///
    /// Two reports of one position racing each other is how one overwrites the other's anchor, so
    /// one of the two has to stand down — but "the service exists" is not "the service is
    /// covering". The service holds off for as long as this app keeps publishing track pings, and
    /// [_onRideFix] publishes one for every fix it gets. Reading the mere existence of the service
    /// as a reason to stay quiet left both sides silent: this method returned here, the service
    /// read the fresh ping and held off, and with pusher as the carrier — which routes every ride
    /// fix through here — the driver reported nothing at all.
    if(RideBackgroundLocationService.isReporting && _streamSubscription == null) return;
    if(_isDriverOffline) return;

    if(!Get.isRegistered<AuthController>() || !Get.find<AuthController>().isLoggedIn()) return;

    if(!_gate.accept(fix)) return;

    _reporting = true;
    try {
      await _send(fix, fromRideStream: true, forceChannel: forceChannel);
    } catch(e) {
      debugPrint('background location report skipped: $e');
    } finally {
      _reporting = false;
    }
  }

  /// Sent ahead of anything else: the backend scores samples itself, and it measures coverage
  /// against moving time, so a fix the app will not draw still has to reach it.
  void _onRideFix(Position position) {
    final String? rideId = _rideId;
    if(rideId == null) return;

    _lastRideFix = position;

    /// Which carrier takes this fix is the dispatcher's answer, not this method's. `track` used to
    /// be the only one the stream knew, so with the server asking for positions over the socket the
    /// ride's fixes went nowhere near it.
    ///
    /// Off screen the answer is overridden to `record-location`, which is the one carrier that path
    /// uses — the same one [RideBackgroundLocationService] uses when it takes over, so the driver's
    /// position does not change pipe depending on whether the service managed to start. It is also
    /// the row everything other than the ride itself reads, and the position still reaches the
    /// customer: `dm_location` is fed from it, and `get-routes` keeps answering.
    final RideLocationChannel channel = _isBackgrounded
        ? RideLocationChannel.recordLocation
        : RideLocationDispatcher.instance.channelNow();

    if(channel == RideLocationChannel.track) {
      // A throw in a stream callback takes the subscription with it, and then the driver's position
      // stops without anything saying so.
      if(Get.isRegistered<RideController>()) {
        Get.find<RideController>().sendTrackingPing(position, rideId: rideId);
      }
    } else {
      _recordRideFix(position, forceChannel: _isBackgrounded ? channel : null);
    }

    /// Published whichever carrier it was. It tells the background service's isolate that this app
    /// is covering the driver, so it holds `record-location` — and that is as true of a fix sent
    /// over the socket as of one sent to `track`.
    _publishTrackPing();

    /// One channel per fix, off screen as well as on it.
    ///
    /// A fix used to go to `record-location` as well as `track` while the app was away. It reached
    /// the server twice — the same point on two inputs, which is exactly what the backend was told
    /// could not happen, and which would arrive at the customer twice over once `dm_location` is
    /// fed from both. Off screen there is one carrier now and it is chosen above.

    if(_fixes.hasListener) {
      _fixes.add(position);
    }
  }

  /// Tells the background service's isolate that `track` is carrying the driver's position, so it
  /// holds `record-location` the way the app itself always has.
  ///
  /// Throttled, because the stream delivers a fix every couple of seconds and this is a write to
  /// disk. [AppConstants.trackPingHoldWindow] is several times this interval, so a write skipped by
  /// the throttle never lets the hold lapse under a ride that is still being tracked.
  ///
  /// Written only alongside a ping that actually went out: the marker's job is to say `track` is
  /// covering this driver, and where there is no [RideController] to send it nothing is.
  void _publishTrackPing() {
    if(!Get.isRegistered<SharedPreferences>()) return;

    final DateTime now = DateTime.now();
    if(_lastTrackPingPublishedAt != null
        && now.difference(_lastTrackPingPublishedAt!) < _trackPingPublishInterval) {
      return;
    }
    _lastTrackPingPublishedAt = now;

    try {
      Get.find<SharedPreferences>().setInt(
        AppConstants.lastTrackPingAt, now.millisecondsSinceEpoch,
      );
    } catch(e) {
      debugPrint('track ping marker not written: $e');
    }
  }

  /// Drops the marker when the ride stops being tracked, so the service takes `record-location`
  /// back on its next tick rather than waiting out the hold window.
  void _clearTrackPing() {
    _lastTrackPingPublishedAt = null;

    if(!Get.isRegistered<SharedPreferences>()) return;

    try {
      Get.find<SharedPreferences>().remove(AppConstants.lastTrackPingAt);
    } catch(e) {
      debugPrint('track ping marker not cleared: $e');
    }
  }

  /// The settings the ride stream runs under, background included.
  ///
  /// Both platforms stop a backgrounded app's location updates unless it says, in the way that
  /// platform asks, that it is navigating. Android wants a foreground service of type `location`;
  /// iOS wants the background location mode, declared in `Info.plist` and asked for here. Without
  /// these the driver's position froze the moment the phone was pocketed.
  ///
  /// On Android that service is normally [RideBackgroundLocationService], which is already running
  /// for the whole shift — and one such service anywhere in the process is enough to keep this
  /// stream fed in the background. `geolocator` can start a second one of its own, but then the
  /// driver is looking at two permanent notifications for one thing, so it is only asked to when
  /// ours is not up: the slot was taken, the permission was refused, the service failed to start.
  ///
  /// [withOwnNotification] is decided by [_shouldStreamCarryOwnNotification], which asks the
  /// platform rather than reading a flag — a flag that says "not running" about a service that is
  /// in fact up is exactly how the driver ends up with both notifications.

  /// Reads one fix and reports it to `record-location`, unless the ride stream is already reporting
  /// or the gate decides this fix is not worth the call.
  ///
  /// Never throws. A tick that cannot get a fix is a tick that reports nothing — not an error that
  /// takes the clock down with it and leaves the driver's position frozen.
  Future<void> reportNow() async {
    // A delivery shift's service is up throughout; this marker holds it off while the app reports.
    if(_isDeliveryMode) _publishTrackPing();

    // Every tick of a ride: this is what reopens a GPS stream an error closed. Between rides the
    // stream is not held open; [RiderGpsStream.currentPosition] below opens it for one frame and
    // closes it again, so the GPS is not on at full power for the whole shift.
    if(_rideId != null) RiderGpsStream.instance.start();

    if(_reporting || isRideTrackingActive) return;

    // A ride the app has forgotten can still be reported on by the service — the app was killed
    // mid-ride and relaunched somewhere other than the map. It owns the endpoint while it is up.
    if(!_isDeliveryMode && RideBackgroundLocationService.isReporting) return;

    if(!Get.find<AuthController>().isLoggedIn()) return;

    _reporting = true;
    try {
      // Before the wait for a frame, which takes a different moment each time. See [_send].
      final DateTime tickedAt = DateTime.now();
      final Position? read = await RiderGpsStream.instance.currentPosition();
      // Latest wins: a new fix replaces one that failed to send, which is retried only without one.
      final Position? fix = read != null && _gate.accept(read) ? read : _undelivered;
      if(fix != null) {
        await _send(fix, at: tickedAt);
      }
    } catch(e) {
      debugPrint('location report skipped: $e');
    } finally {
      _reporting = false;
    }
  }

  Future<void> _send(Position fix, {bool fromRideStream = false, DateTime? at,
      RideLocationChannel? forceChannel}) async {
    final ProfileService profileService = Get.find<ProfileService>();

    /// Taken before the address lookup below, not after it.
    ///
    /// The resting clock ticks on a fixed interval, and the lookup takes a different moment each
    /// time. Timed from after it, a tick that resolved the address faster than the last one reads
    /// as less than an interval since the last send and is dropped — which halves the reporting
    /// rate on roughly every other tick. Timed from here, the interval is the clock's.
    final DateTime now = at ?? DateTime.now();

    /// Which carrier and how often is the dispatcher's to say, not this method's. It used to read
    /// the socket flag here while the ride's own pings were throttled in `RideController`, so
    /// nothing knew the whole of what the app was sending.
    final RideLocationDispatcher dispatcher = RideLocationDispatcher.instance;

    // Buffered whether or not this is the fix the interval carries. Dropped, it is a stretch of the
    // driver's path the customer's map never sees and has to guess at.
    LocationPointBuffer.instance.add(fix);

    /// The carrier, named by the caller where it has already decided — off screen it has.
    ///
    /// Asking [RideLocationDispatcher.recordChannelNow] again here is what silenced a backgrounded
    /// app: `_onRideFix` picked `record-location`, this method asked again and got pusher, and the
    /// trigger went to a socket the platform had already suspended. A trigger answers nothing, so
    /// the fix counted as sent, the interval was charged, and the background service — held off by
    /// this app's own track ping — stayed quiet too. Neither side reported anything at all.
    final RideLocationChannel picked = forceChannel ?? dispatcher.recordChannelNow();

    // Frames outrun every interval, and each one past here is a call to the platform geocoder.
    if(!dispatcher.allows(picked, now)) return;

    final String address = _addressFor(fix);
    final String zoneId = _cachedZoneId;

    /// A ride can start while the fix was being read, and by then the stream is the better record of
    /// the two. Not asked of the stream's own background sync, which is the one case where a running
    /// stream is the caller.
    if(!fromRideStream && isRideTrackingActive) return;

    final RecordLocationBodyModel body = RecordLocationBodyModel.fromPosition(
      fix, location: address, zoneId: zoneId,
    );

    RideLocationChannel channel = picked;

    if(!dispatcher.allows(channel, now)) return;

    /// Taken only once the call is certain to go out, so a fix dropped above does not cost the
    /// points behind it. The newest of them is the `latitude`/`longitude` the body already carries.
    body.points = LocationPointBuffer.instance.take(
      cap: channel == RideLocationChannel.pusher
          ? AppConstants.locationPointsCapPusher : AppConstants.locationPointsCapHttp,
    );
    body.sequence = now.millisecondsSinceEpoch;

    bool delivered = true;
    if(channel == RideLocationChannel.pusher) {
      /// A socket that is not connected takes a trigger without a word, so the answer matters: a
      /// fix that never left must not move the gate's anchor, or the driver's position stops going
      /// anywhere while every log line says it went. The interval is charged either way.
      dispatcher.commit(channel, now);
      final bool sent = await profileService.recordWebSocketLocation(body, zoneId);
      if(!sent) {
        // Socket down: the fix goes over HTTP instead of nowhere, which left a moving driver frozen
        // on the server for as long as the socket stayed down.
        debugPrint('[location] socket not connected, falling back to recordLocation');
        channel = RideLocationChannel.recordLocation;
        if(!dispatcher.allows(channel, now)) return;
        dispatcher.commit(channel, now);
        delivered = (await profileService.recordLocation(body, zoneId)).statusCode == 200;
      }
    } else {
      dispatcher.commit(channel, now);
      delivered = (await profileService.recordLocation(body, zoneId)).statusCode == 200;
    }

    if(!delivered) {
      // The interval was charged with the call and the gate was not, so the next tick the interval
      // lets through sends this again, measured from what the server has.
      debugPrint('[location] ${channel.name} send failed, kept for the next tick');
      _undelivered = fix;
      return;
    }

    // Only now, with the position actually away: the gate measures the next fix against what the
    // server has, not against what we tried to send it.
    _lastSent = body;
    _gate.commit(fix);
    _undelivered = null;

    await _refreshZoneId(fix);
  }

  /// The `location` string to send with [fix]: the last one the geocoder gave, never waited on.
  ///
  /// A new lookup starts in the background only after [AppConstants.addressRefreshInterval] or a
  /// move of [AppConstants.addressRefreshDistanceMeters]. It used to run before every send, which
  /// held each one for up to [AppConstants.locationFixTimeout] and ran into the iOS geocoder's
  /// limit. Until the first lookup answers, the string sent is the one a failed lookup gives.
  String _addressFor(Position fix) {
    final DateTime now = DateTime.now();
    final Position? askedAt = _addressAskedAt;
    final bool due = askedAt == null
        || now.difference(_addressAskedTime!) >= AppConstants.addressRefreshInterval
        || Geolocator.distanceBetween(askedAt.latitude, askedAt.longitude, fix.latitude, fix.longitude)
            >= AppConstants.addressRefreshDistanceMeters;

    if(due && !_resolvingAddress) {
      _resolvingAddress = true;
      _addressAskedAt = fix;
      _addressAskedTime = now;
      Get.find<ProfileService>().addressPlaceMark(fix).then((String address) {
        _address = address;
      }).catchError((Object e) {
        debugPrint('address lookup skipped: $e');
      }).whenComplete(() {
        _resolvingAddress = false;
      });
    }
    return _address ?? 'Unknown Location Found';
  }

  /// The zone the driver is in, looked up once the position is away.
  ///
  /// Every report refreshes it, so the next one — and every other request the app makes in between,
  /// which read it off the headers — is sent under the zone the driver is in now rather than the one
  /// they came on duty in. [ProfileRepository.getZoneId] asks whichever endpoint this build has and
  /// is what caches it.
  ///
  /// Failure is nothing to act on: the previous zone stands and the next report asks again.
  Future<void> _refreshZoneId(Position fix) async {
    try {
      await Get.find<ProfileService>().getZoneId(fix);
    } catch(e) {
      debugPrint('zone id refresh skipped: $e');
    }
  }

  /// What the last lookup found, which is also what `ApiClient` builds the `zoneId` header from.
  String get _cachedZoneId {
    try {
      return Get.find<SharedPreferences>().getString(AppConstants.cacheZoneId) ?? '0';
    } catch(e) {
      return '0';
    }
  }
}

// SUMMARY
// Singleton that owns every way the rider's own position leaves the app: the resting clock that
// reports to `record-location`, the GPS stream whose fixes go to the ride `track` endpoint, and the
// ride id that decides which of the two is talking. Keeps the ride stream alive with the app off
// screen — a foreground service on Android, the background location mode on iOS — and reports those
// fixes to `record-location` too while it is there, at the resting clock's cadence, because the
// clock itself is suspended in the background. Refreshes a `track` marker in shared preferences as
// it pings, which is how the background service — in its own isolate, with no sight of any of this —
// knows to hold `record-location` while a ride is being tracked. Reads fixes with a deadline and never lets one
// bad read stop the clock, commits the send gate's anchor only once a report has landed so a failed
// send does not cost the driver the next one, and republishes the stream on `fixes` so the map draws
// from the same subscription instead of opening a second one.
