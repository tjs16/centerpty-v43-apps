import 'dart:async';
import 'dart:convert';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_foreground_task/flutter_foreground_task.dart';
import 'package:geocoding/geocoding.dart' as geo_coding;
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:sixam_mart_delivery/api/reusable_http_client.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sixam_mart_delivery/features/ride_module/map/domain/idle_time_tracker.dart';
import 'package:sixam_mart_delivery/helper/location_point_buffer.dart';
import 'package:sixam_mart_delivery/helper/location_send_gate_helper.dart';
import 'package:sixam_mart_delivery/helper/open_idle_stop.dart';
import 'package:sixam_mart_delivery/helper/ride_billing_snapshot.dart';
import 'package:sixam_mart_delivery/helper/rider_gps_stream.dart';
import 'package:sixam_mart_delivery/helper/zone_boundary.dart';
import 'package:sixam_mart_delivery/util/app_constants.dart';

/// Keeps reporting the driver's position to `record-location` once the app is no longer running.
///
/// In a ride build its life is a ride, and nothing wider: it goes up with a ride in progress and
/// comes down when the ride ends, or when the driver goes off duty or logs out — see
/// [RiderLocationSender]. Between rides a backgrounded app reports nothing.
///
/// In a delivery build it is up for the whole online shift, because the delivery man's position is
/// wanted whether or not the app is open. While the app is alive it holds off (see
/// [RideLocationTaskHandler._isHeldByTrack]); once the app is gone it reports on its own. It also
/// rings order pushes that arrive while it holds the one foreground-service slot.
///
/// Everything else that sends the driver's position — the resting clock and the ride stream in
/// [RiderLocationSender] — lives in the app's own isolate, and that isolate dies with the app. A
/// driver who swipes the app away, or whose phone kills it to reclaim memory, simply stopped
/// reporting.
///
/// This is an Android foreground service with its *own* Flutter isolate, started while the app is
/// still alive and left running by the system when the app goes. Because the isolate is its own,
/// nothing from the app is available to it — no GetX bindings, no `ApiClient`, no controllers — so
/// [RideLocationTaskHandler] reads the token straight out of shared preferences, asks the backend
/// which zone each fix is in, and posts to `record-location` over plain http.
///
/// iOS has no equivalent: a terminated iOS app cannot run code, and the location background mode
/// only keeps a *live* app reporting. There the handling in [RiderLocationSender] is the whole
/// story, which is why [isReporting] answers false on iOS and the in-app background sync stays on.
class RideBackgroundLocationService {
  RideBackgroundLocationService._();

  /// Its own id and channel, kept apart from the order-notification service in
  /// `notification_helper.dart` so the two never share a notification.
  static const int _serviceId = 257;
  static const String _channelId = '6ammart_ride_location';

  /// The pinned notification's words. Shared with the handler, which re-posts the same notification
  /// when a driver on Android 14 swipes it away — two copies of this text is how the one that comes
  /// back ends up reading differently from the one that went.
  static const String notificationTitle = 'You are online';
  static const String notificationText = 'Sharing your location until you go offline.';

  /// Whether the service is up and reporting, so the app's own background sync can stand down
  /// rather than post the same fix twice. False on iOS and on any Android start that did not take.
  static bool _isReporting = false;
  static bool get isReporting => _isReporting;

  /// The start already in flight, so that two callers asking at once get one start between them
  /// rather than one each.
  ///
  /// There is one foreground-service slot in the process and [FlutterForegroundTask.startService]
  /// throws `ServiceAlreadyStartedException` on the second call, which used to come back as a
  /// failure and be read as "the service is not ours" — clearing [_isReporting] and the claim
  /// underneath a service that had in fact just started. The ride stream then opened behind a
  /// notification of its own and the driver was looking at two identical ones.
  ///
  /// Both callers are routine, and both are in [RiderLocationSender]: the app going off screen
  /// with a ride in progress, and a ride starting with the app already off screen.
  static Future<void>? _starting;

  /// Starts the service for a driver who is on duty with a ride in progress, if it is not already
  /// up. Whether there is a ride is the caller's to know — see
  /// `RiderLocationSender._handOverToBackgroundService`, which is the only way in.
  ///
  /// Never throws: a driver whose service will not start still has the in-app reporting, and losing
  /// the ride screen to an exception from here would cost them that too.
  static Future<void> start() {
    if(!_isAndroid) return Future<void>.value();

    if(_isReporting) return Future<void>.value();

    return _starting ??= _start().whenComplete(() => _starting = null);
  }

  static Future<void> _start() async {
    try {
      if(await FlutterForegroundTask.isRunningService) {
        /// Already ours: the app was killed and relaunched while the service carried on
        /// reporting. Nothing to start — but this isolate has to know the service is up, or its own
        /// background sync would post the same fixes a second time.
        if(await _wasStartedByUs()) {
          _isReporting = true;
          return;
        }

        /// Something else holds the single service slot — the order-notification service, which
        /// starts from a push in its own isolate. Taking it over would silence that notification,
        /// and the app's own reporting covers the ride until it is gone.
        debugPrint('ride location service not started: another foreground service is running');
        return;
      }

      final NotificationPermission permission = await FlutterForegroundTask.checkNotificationPermission();
      if(permission != NotificationPermission.granted) {
        /// Android 13+ hides the notification without this, and a foreground service with no
        /// notification is stopped. Asked for here rather than at login because this is the one
        /// moment it is about to matter.
        await FlutterForegroundTask.requestNotificationPermission();
      }

      _init();

      // Claimed before the service exists rather than after it is up. The claim is the only thing
      // that tells the push isolate, and our own [stop], that the running service is this one; for
      // as long as the service is up without it, both read it as somebody else's.
      await _markRunning(true);

      final ServiceRequestResult result = await FlutterForegroundTask.startService(
        serviceId: _serviceId,
        // Location only: Play asks a justification per type, and Android 15 caps dataSync at 6 h a day.
        serviceTypes: const [ForegroundServiceTypes.location],
        notificationTitle: notificationTitle,
        notificationText: notificationText,
        callback: rideLocationServiceCallback,
      );

      // A failure here is not proof that nothing is running: the service may have started and then
      // the state check timed out. Asked of the platform rather than assumed, because reading a
      // running service as stopped is what puts a second notification on the driver's screen.
      _isReporting = result is ServiceRequestSuccess || await FlutterForegroundTask.isRunningService;

      if(!_isReporting) {
        await _markRunning(false);
        debugPrint('ride location service start failed: $result');
      }
    } catch(e) {
      _isReporting = false;
      await _markRunning(false);
      debugPrint('ride location service start skipped: $e');
    }
  }

  /// Stops the service, and the notification with it: the ride ended, the app came back on
  /// screen, or the driver went off duty.
  static Future<void> stop() async {
    if(!_isAndroid) return;

    // A driver can go offline while a start is still in flight. Stopping around it would leave the
    // service the start is about to create, reporting the position of someone off duty.
    await _starting;

    try {
      // Asked of the platform rather than of [_isReporting]: the service outlives the isolate that
      // started it, so after the app is relaunched mid-ride the flag is false and the service is
      // still up.
      if(await FlutterForegroundTask.isRunningService && await _wasStartedByUs()) {
        await FlutterForegroundTask.stopService();
      }
    } catch(e) {
      debugPrint('ride location service stop skipped: $e');
    } finally {
      _isReporting = false;
      await _markRunning(false);
    }
  }

  static void _init() {
    FlutterForegroundTask.init(
      androidNotificationOptions: AndroidNotificationOptions(
        channelId: _channelId,
        channelName: 'Ride Location',
        channelDescription: 'Shown while your location is being shared during a ride.',
        // Pinned to the status bar for as long as the service runs: the package builds it
        // `setOngoing(true)`, so it cannot be swiped away, and `LOW` importance keeps it there
        // silently instead of alerting every time it is re-posted. Android 14 lets the driver
        // dismiss it anyway — [RideLocationTaskHandler.onNotificationDismissed] puts it back.
        channelImportance: NotificationChannelImportance.LOW,
        priority: NotificationPriority.LOW,
        visibility: NotificationVisibility.VISIBILITY_PUBLIC,
        enableVibration: false,
        playSound: false,
        onlyAlertOnce: true,
      ),
      iosNotificationOptions: const IOSNotificationOptions(
        showNotification: false,
        playSound: false,
      ),
      foregroundTaskOptions: ForegroundTaskOptions(
        // The same cadence record-location keeps in the foreground.
        eventAction: ForegroundTaskEventAction.repeat(
          AppConstants.backgroundRecordInterval.inMilliseconds,
        ),
        // The service is meant to come back if the system restarts it under us, but not to start
        // itself on boot with no ride to report on.
        autoRunOnBoot: false,
        autoRunOnMyPackageReplaced: false,
        allowWakeLock: true,
        allowWifiLock: true,
      ),
    );
  }

  /// A flag both isolates can read. The push handler that starts the order-notification service
  /// runs in its own isolate and cannot see [_isReporting], so it reads this instead.
  static Future<void> _markRunning(bool isRunning) async {
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      await prefs.setBool(AppConstants.rideLocationServiceRunning, isRunning);
    } catch(e) {
      debugPrint('ride location service flag not written: $e');
    }
  }

  static Future<bool> _wasStartedByUs() async {
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      return prefs.getBool(AppConstants.rideLocationServiceRunning) ?? false;
    } catch(e) {
      return false;
    }
  }

  /// Whether the ride location service is the one holding the foreground-service slot.
  ///
  /// For the push handler, which runs in its own isolate and has no access to anything in this one.
  static Future<bool> isHoldingServiceSlot() async {
    // Null in the push isolate, which has a [_starting] of its own and never starts this service.
    await _starting;

    try {
      return await FlutterForegroundTask.isRunningService && await _wasStartedByUs();
    } catch(e) {
      return false;
    }
  }

  // `GetPlatform` is a GetX helper, and this file is also entered from the service isolate where
  // nothing of GetX is set up. `defaultTargetPlatform` answers the same question with no bindings.
  static bool get _isAndroid => defaultTargetPlatform == TargetPlatform.android;
}

/// The service isolate's entry point. Top level and marked for the VM, because it is looked up by
/// name from native code rather than called from Dart.
@pragma('vm:entry-point')
void rideLocationServiceCallback() {
  FlutterForegroundTask.setTaskHandler(RideLocationTaskHandler());
}

/// Reads a fix every [AppConstants.backgroundRecordInterval], posts it to `record-location`, and
/// keeps the ride's two meters running — for as long as the service lives, which is a ride with the
/// app off screen and not the rest of the shift around it.
///
/// Runs in the service's own isolate, so it shares nothing with the app: no GetX, no `ApiClient`,
/// no in-memory token. The pieces of the request it cannot be handed come out of shared
/// preferences, which the app has already written — the token at login, the zone on the last report
/// the app itself sent, and the ride's legs as [RideBillingSnapshot].
///
/// The meters are idle and delay. They belong to whichever side has the driver's fixes, and
/// [_isHeldByTrack] is the one arbiter: while the app is alive and pinging `track` it is doing the
/// counting and this handler keeps away from both; once the app is gone the marker goes stale and
/// the counting comes here, where it carries on against the same rules — the same
/// [IdleTimeTracker], the same radii, the same endpoints.
@pragma('vm:entry-point')
class RideLocationTaskHandler extends TaskHandler {
  /// The same gate the app reports through, so the rules do not change when the app goes away: a
  /// fix is worth a call once it has moved far enough, and a driver standing still reports a fixed
  /// number of times before going quiet.
  final LocationSendGate _gate = LocationSendGate();

  /// When this isolate last delivered a fix, for the line it prints on the next one. Its own clock:
  /// [RideLocationDispatcher] lives in the app's isolate and this one cannot see it.
  DateTime? _lastSentAt;

  SharedPreferences? _prefs;

  /// This isolate's own, since it cannot reach the one inside `ApiClient`. With reports going out
  /// every few seconds, a handshake for each would be most of the radio time this service costs.
  final ReusableHttpClient _http = ReusableHttpClient();

  /// A read, a reverse geocode and a post take their time, and the next tick does not wait for
  /// them.
  bool _reporting = false;

  AudioPlayer? _orderAlertPlayer;
  bool _orderAlertRinging = false;
  DateTime? _orderAlertStartedAt;

  /// Rings an order push left in [AppConstants.pendingOrderAlert], every tick until the app clears
  /// it, and puts the location notification back once it is gone.
  Future<void> _ringPendingOrderAlert(SharedPreferences prefs) async {
    final String? stored = prefs.getString(AppConstants.pendingOrderAlert);

    if(stored == null) {
      _orderAlertStartedAt = null;
      if(_orderAlertRinging) {
        _orderAlertRinging = false;
        await FlutterForegroundTask.updateService(
          notificationTitle: RideBackgroundLocationService.notificationTitle,
          notificationText: RideBackgroundLocationService.notificationText,
        );
      }
      return;
    }

    // When this ringing episode began, so it stops itself at the cap even though every tick
    // is a fresh read with no memory of the last one. The push isolate writes the start into
    // the alert JSON; an alert saved without it starts counting from its first sight here.
    _orderAlertStartedAt ??= DateTime.now();
    try {
      final dynamic json = jsonDecode(stored);
      if(json is Map && json['ring_started_at'] is int) {
        final DateTime pushedAt = DateTime.fromMillisecondsSinceEpoch(json['ring_started_at'] as int);
        if(pushedAt.isBefore(_orderAlertStartedAt!)) {
          _orderAlertStartedAt = pushedAt;
        }
      }
    } catch(e) {
      // An unreadable alert still rings from its first sight; only the push time is unknown.
    }
    if(DateTime.now().difference(_orderAlertStartedAt!) >= AppConstants.orderRingMaxDuration) {
      await prefs.remove(AppConstants.pendingOrderAlert);
      await _orderAlertPlayer?.stop();
      _orderAlertRinging = false;
      _orderAlertStartedAt = null;
      await FlutterForegroundTask.updateService(
        notificationTitle: RideBackgroundLocationService.notificationTitle,
        notificationText: RideBackgroundLocationService.notificationText,
      );
      return;
    }

    if(!_orderAlertRinging) {
      _orderAlertRinging = true;

      // The same words the order-notification service shows.
      String title = 'Order Notification';
      String text = 'New order request arrived, you can confirm this.';
      try {
        final dynamic json = jsonDecode(stored);
        if(json is Map && json['type'] == 'order') {
          title = 'You have been assigned a new order (${json['order_id']})';
          text = 'Open app and check order details.';
        }
      } catch(e) {
        debugPrint('pending order alert unreadable: $e');
      }
      await FlutterForegroundTask.updateService(notificationTitle: title, notificationText: text);
    }

    try {
      _orderAlertPlayer ??= AudioPlayer();
      await _orderAlertPlayer!.play(AssetSource('notification.mp3'));
    } catch(e) {
      debugPrint('order alert sound skipped: $e');
    }
  }

  /// Every GPS frame between two reports, which is what makes a `points` list possible here.
  ///
  /// The tick reads one fix and posts it; the frames in between used to be thrown away, so off
  /// screen the customer saw one position per interval while every other carrier sent the whole
  /// path. The stream stays open between ticks — [_report] calls `start()` — so subscribing to it
  /// costs nothing more than the GPS this service already runs.
  StreamSubscription<Position>? _frames;

  @override
  Future<void> onStart(DateTime timestamp, TaskStarter starter) async {
    _prefs = await SharedPreferences.getInstance();
    _frames ??= RiderGpsStream.instance.frames.listen(
      LocationPointBuffer.instance.add,
      onError: (Object e) => debugPrint('background gps frame skipped: $e'),
    );
    await _report();
  }

  @override
  void onRepeatEvent(DateTime timestamp) {
    _report();
  }

  /// The buffered points for the call about to go out, or null where there are none to send.
  ///
  /// Taken here rather than where the body is built, so one method owns both the cap and the
  /// `sequence` that identifies the send.
  Map<String, dynamic>? _pointsBody() {
    final List<Map<String, dynamic>> points =
        LocationPointBuffer.instance.take(cap: AppConstants.locationPointsCapHttp);
    if(points.isEmpty) return null;

    return {'points': points, 'sequence': DateTime.now().millisecondsSinceEpoch};
  }

  @override
  Future<void> onDestroy(DateTime timestamp, bool isTimeout) async {
    _frames?.cancel();
    _frames = null;
    LocationPointBuffer.instance.clear();
    RiderGpsStream.instance.stop();
    await _orderAlertPlayer?.dispose();

    // The stop being timed is the customer's money, so it goes before the service does.
    if(_idleTracker.isRunning) {
      _meterLog('Idle: Location service is stopping while the car is idle — sending this last stop first.');
    }
    _pauseBilling();
    await _idleSends.timeout(AppConstants.idleFlushTimeout, onTimeout: () {
      _meterLog('Idle: Last idle stop is still sending after '
          '${AppConstants.idleFlushTimeout.inSeconds} s — stopping anyway.');
    });
    _http.reset();

    // Only the app's own flag to clear. A timeout destroy is the system taking the service away,
    // and the app has to be able to tell that from a service it still holds.
    if(isTimeout) {
      await _prefs?.setBool(AppConstants.rideLocationServiceRunning, false);
    }
  }

  /// Android 14 and up let the driver swipe a foreground-service notification away. The service
  /// carries on reporting either way, and a driver's location being sent with nothing on screen
  /// saying so is exactly what the notification is there to prevent — so it goes straight back.
  /// Going offline in the app is how it is meant to be cleared.
  @override
  void onNotificationDismissed() {
    // Still ringing, so the next tick puts the order's words back instead.
    _orderAlertRinging = false;
    FlutterForegroundTask.updateService(
      notificationTitle: RideBackgroundLocationService.notificationTitle,
      notificationText: RideBackgroundLocationService.notificationText,
    );
  }

  @override
  void onNotificationPressed() {
    if(!_orderAlertRinging) return;

    _prefs?.remove(AppConstants.pendingOrderAlert);
    _orderAlertStartedAt = null;
    _orderAlertPlayer?.stop();
    FlutterForegroundTask.launchApp('/');
  }

  Future<void> _report() async {
    if(_reporting) return;

    final SharedPreferences? prefs = _prefs;
    if(prefs == null) {
      await _standDown();
      return;
    }

    // This isolate's [SharedPreferences] is a snapshot of the file as it was when the service
    // opened it, and the app's writes never reach that copy. Reloaded on every tick so the token,
    // the zone and the track marker below are the app's current ones — without this a driver could
    // log out, or start a tracked ride, and the service would carry on against what it read at
    // start-up.
    try {
      await prefs.reload();
    } catch(e) {
      debugPrint('background prefs reload skipped: $e');
    }

    final String? token = prefs.getString(AppConstants.token);

    // No token means the driver is logged out — on this device there is nothing left to report
    // against, so the service stands down rather than tick on against a dead session.
    if(token == null || token.isEmpty) {
      await _standDown();
      return;
    }

    // Ahead of the hold: the push isolate cannot ring while this service holds the slot.
    await _ringPendingOrderAlert(prefs);

    // The app's own rule, now the service's too: a ride being tracked holds `record-location`,
    // because `track` is the better record of the two while it is running and two pipes reporting
    // one driver is how one overwrites the other's send-gate anchor.
    //
    // Checked ahead of the fix below, so a held tick costs no GPS read either — which is the whole
    // of this service's battery cost while the app is alive and tracking.
    if(_isHeldByTrack(prefs)) {
      // The app has the fixes, so the app is counting. Anything this handler had been timing is
      // closed rather than carried across the handover and counted twice.
      _pauseBilling();
      // The points go with it. Held across a handover they would be posted minutes later, behind
      // the path the app has been sending to `track` all along.
      LocationPointBuffer.instance.clear();
      RiderGpsStream.instance.stop();
      return;
    }

    _reporting = true;
    try {
      RiderGpsStream.instance.start();
      final Position? fix = await RiderGpsStream.instance.currentPosition();
      if(fix == null) return;

      final String language = prefs.getString(AppConstants.languageCode)
          ?? AppConstants.languages[0].languageCode!;

      // Ahead of the send gate, which is exactly what the app does with them: a car standing still
      // is the fix the gate goes quiet on, and standing still is what both meters measure.
      await _trackBilling(fix, prefs, token);

      // Not awaited: it is single-flight on its own, and `record-location` is not held up by it.
      _sendTrack(fix, prefs, token);

      if(!_gate.accept(fix)) return;

      final String zoneId = await _zoneId(fix, token, language, prefs);

      final http.Response response = await _http.client.post(
        Uri.parse(AppConstants.baseUrl + AppConstants.recordLocationUri),
        headers: {
          'Content-Type': 'application/json; charset=UTF-8',
          AppConstants.localizationKey: language,
          'zoneId': zoneId,
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({
          'token': token,
          'latitude': fix.latitude,
          'longitude': fix.longitude,
          'location': await _address(fix),
          'zone_id': zoneId,
          'is_from_bg': '1',
          'driver_heading': fix.hasHeading ? fix.heading : null,
          // Every frame since the last report, oldest first, with the pair above as the newest.
          // Absent while the flag is off, so the request stays the one the server has today.
          ...?_pointsBody(),
        }),
      ).timeout(const Duration(seconds: 30));

      // Committed only on a delivered report, exactly as the app does it: a send that never landed
      // must not cost the driver the next one. Any 2xx counts — `record-location` answers 201, and
      // reading only 200 as delivered left the gate's anchor where it was, so every tick posted
      // again whether the driver had moved or not.
      if(response.statusCode >= 200 && response.statusCode < 300) {
        _gate.commit(fix);

        /// Said out loud, and named as this isolate's.
        ///
        /// The app's sends print `[location] sent on <channel>` from the dispatcher; this one
        /// printed nothing, so the only way to tell the service was carrying the driver was to
        /// notice that line missing. The isolate's carrier is `record-location` over HTTP, never
        /// the socket — `ride/track` goes alongside it from [_sendTrack] and prints its own line.
        final DateTime now = DateTime.now();
        final DateTime? last = _lastSentAt;
        _lastSentAt = now;

        debugPrint('[location] sent on recordLocation (background isolate)'
            ' | every ${AppConstants.backgroundRecordInterval.inSeconds}s'
            '${last == null ? ' | first since the app went away'
                : ' | ${now.difference(last).inMilliseconds} ms since last'}');
      } else if(response.statusCode == 401) {
        // The token this isolate is holding is no longer accepted. Every later tick would be the
        // same rejection, so there is nothing to stay up for.
        debugPrint('background record-location unauthorised, stopping');
        await _standDown();
      } else {
        debugPrint('background record-location failed: ${response.statusCode}');
      }
    } catch(e) {
      _http.resetAfter(e);
      debugPrint('background record-location skipped: $e');
    } finally {
      _reporting = false;
    }
  }

  /// Idle and delay --------------------------------------------------------------------------------
  ///
  /// The same two meters the app runs, against the same rules and the same endpoints: a stop inside
  /// [AppConstants.idleStopRadiusMeters] lasting past [AppConstants.idleMinStop] is idle and is sent
  /// to `idle-time` whole as it ends, and a car standing within
  /// [AppConstants.pickupArrivalRadiusMeters] of a waiting passenger's gate is reported to
  /// `arrival-time`, which is what starts the server's delay clock.
  ///
  /// Fed by this service's own ten-second reads rather than a stream, which is enough for both: the
  /// tracker's own clock is what notices a car standing still, and the fixes only have to say when
  /// it has moved away.

  /// The app's own messages, written where the app's cannot be: this is the only account of what the
  /// meters did between the app being killed and the ride ending.
  void _meterLog(String message) => debugPrint('===============>> Ride #$_meterLogId: $message');

  /// The leg the lines are filed under — the one being carried, or the journey when nobody is.
  String _meterLogId = '-';

  static String _span(Duration length) => '${length.inMinutes} min ${length.inSeconds % 60} s '
      '(${(length.inSeconds / 60).toStringAsFixed(2)} min)';

  static String _clock(DateTime time) => time.toIso8601String().substring(11, 19);

  late final IdleTimeTracker _idleTracker = IdleTimeTracker(
    onIdleStarted: (DateTime since) {
      _publishOpenStop(_billingJourneyId);
      _meterLog('Idle: Car standing still since ${_clock(since)} — '
          '${AppConstants.idleMinStop.inSeconds} s within ${AppConstants.idleStopRadiusMeters.toStringAsFixed(0)} m, '
          'so this stop now counts as idle.');
    },
    onIdleProgress: (Duration soFar) => _meterLog('Idle: Car still idle: ${_span(soFar)} so far.'),
    onIdleEnded: (Duration length, DateTime endedAt) {
      // Closed first, so the app does not come back and continue a stop already billed.
      _publishOpenStop(_billingJourneyId);
      _meterLog('Idle: Idle stop ended at ${_clock(endedAt)}; it lasted ${_span(length)}.');
      _queueIdleMinutes(length);
    },
  );

  /// Each send waits for the one before it, so stops reach the server in order and the service can
  /// wait for all of them on its way out.
  Future<void> _idleSends = Future.value();

  /// The journey being counted, so a stop timed on one ride never lands on the next.
  String? _billingJourneyId;

  final Map<String, DateTime> _arrivalReportedAt = {};
  final Map<String, int> _arrivalAsks = {};

  Future<void> _trackBilling(Position fix, SharedPreferences prefs, String token) async {
    final RideBillingSnapshot? ride = RideBillingSnapshot.read(prefs);
    if(ride == null) {
      _pauseBilling();
      return;
    }

    if(ride.journeyId != _billingJourneyId) {
      _pauseBilling();
      _billingJourneyId = ride.journeyId;
      _meterLogId = ride.ongoingLegId ?? ride.journeyId;
      _meterLog('The app is gone; this service is counting idle and reporting pickup arrivals from here.');
    }

    _meterLogId = ride.ongoingLegId ?? ride.journeyId;

    final DateTime now = DateTime.now();
    final List<RideBillingLeg> pickupWaits = ride.pickupWaitsAt(fix.latitude, fix.longitude);

    if(kDebugMode) {
      for(final RideBillingLeg leg in ride.legs) {
        if(leg.pickupLatitude == null || leg.pickupLongitude == null) continue;
        if(leg.status != AppConstants.accepted && leg.status != AppConstants.outForPickup) continue;

        final double meters = Geolocator.distanceBetween(fix.latitude, fix.longitude, leg.pickupLatitude!, leg.pickupLongitude!);
        _meterLog('[delay-debug] Ride #${leg.id} distance to pickup: ${meters.toStringAsFixed(0)} m | defined distance: '
            '${AppConstants.pickupArrivalRadiusMeters.toStringAsFixed(0)} m | status: ${leg.status} | '
            'accuracy: ${fix.accuracy.toStringAsFixed(0)} m (background service)');
      }
    }

    await _reportArrivals(pickupWaits, prefs, token, now);
    _feedIdleTracker(fix, ride, atPickup: pickupWaits.isNotEmpty, now: now);
  }

  void _feedIdleTracker(Position fix, RideBillingSnapshot ride, {required bool atPickup, required DateTime now}) {
    // Idle is billed only with a passenger aboard, and a wait at a gate is that passenger's delay —
    // counting it as idle would bill it to whoever is already in the car.
    if(ride.ongoingLegId == null || atPickup) {
      if(_idleTracker.isRunning) {
        _meterLog(atPickup
            ? 'Idle: Car is at a pickup point — that wait is that passenger\'s delay fee, so idle counting is paused.'
            : 'Idle: Nobody on board any more — idle counting stopped.');
      }
      _stopIdle(now);
      // A stop saved before the gate — not yet idle, so ending it published nothing — would
      // otherwise be continued once the car drives off, with the whole wait inside it.
      if(atPickup && _prefs != null) OpenIdleStop.clear(_prefs!);
      return;
    }

    if(!_idleTracker.isRunning) {
      /// The stop the app was timing when it went away, continued rather than restarted. This is
      /// the whole of "nothing is missed when the app is killed": idle is elapsed stillness, and
      /// beginning again would hand the driver back a stop that had already been half waited.
      /// Only if the car is still where it was being timed — see [OpenIdleStop.read].
      final OpenIdleStop? handedOver = _openStop(ride.journeyId, fix);

      _idleTracker.start(fix.latitude, fix.longitude, now, since: handedOver?.since);

      _meterLog(handedOver == null
          ? 'Idle: Passenger on board; idle tracking is on — a stop counts once the car stays within '
              '${AppConstants.idleStopRadiusMeters.toStringAsFixed(0)} m for ${AppConstants.idleMinStop.inSeconds} s.'
          : 'Idle: taking over a stop that began at ${_clock(handedOver.since)}, '
              '${(now.difference(handedOver.since).inSeconds / 60).toStringAsFixed(2)} min already stood.');
      return;
    }

    _idleTracker.onFix(fix.latitude, fix.longitude, fix.accuracy, now);
    _publishOpenStop(ride.journeyId);
  }

  OpenIdleStop? _openStop(String journeyId, Position fix) {
    final SharedPreferences? prefs = _prefs;
    return prefs == null ? null : OpenIdleStop.read(prefs, journeyId,
      latitude: fix.latitude, longitude: fix.longitude,
    );
  }

  /// Publishes the stop being timed so the app continues it when it comes back, or clears it once
  /// there is nothing being timed.
  void _publishOpenStop(String? journeyId) {
    final SharedPreferences? prefs = _prefs;
    if(prefs == null) return;

    final ({double latitude, double longitude, DateTime since})? stop = _idleTracker.openStop;

    if(journeyId == null || stop == null) {
      OpenIdleStop.clear(prefs);
      return;
    }
    OpenIdleStop.write(prefs, OpenIdleStop(
      journeyId: journeyId, latitude: stop.latitude, longitude: stop.longitude, since: stop.since,
    ));
  }

  /// How many times each leg's arrival has been asked for here, and when it was first asked.
  ///
  /// Same reasoning as the app's own meter: the server keeps only the first call that passes its
  /// check and answers 200 either way, so the app has to ask more than once — but not for as long
  /// as the driver stands there. Asking on every tick was a call every ten seconds per leg for the
  /// whole wait.
  ///
  /// TODO: these numbers match `RideMeterService._arrivalRetrySchedule` and are a judgement, not a
  /// figure from the backend. Keep the two in step, and drop both once the server reports whether
  /// it stored the arrival.
  /// Kept in step with `RideMeterService`: the cap exists to stop a loop, not to ration the asks,
  /// and the spacing is the floor between them. A fixed budget of six was spent driving through a
  /// 150 m zone and left nothing for the arrival that mattered.
  static const int _arrivalMaxAsks = 20;
  static const Duration _arrivalAskSpacing = Duration(seconds: 10);

  /// Legs whose arrival the server can be taken to have stored — same reasoning as
  /// `RideMeterService._arrivalConfirmed`: a 200 to a call made after a position had landed from
  /// inside the pickup radius is a confirmation, because that position is the one it checked.
  final Set<String> _arrivalConfirmed = {};

  Future<void> _reportArrivals(List<RideBillingLeg> legs, SharedPreferences prefs, String token, DateTime now) async {
    for(final RideBillingLeg leg in legs) {
      final DateTime? last = _arrivalReportedAt[leg.id];
      final int asks = _arrivalAsks[leg.id] ?? 0;

      if(_arrivalConfirmed.contains(leg.id)) continue;
      if(asks >= _arrivalMaxAsks) continue;
      if(last != null && now.difference(last) < _arrivalAskSpacing) continue;


      _arrivalReportedAt[leg.id] = now;
      _arrivalAsks[leg.id] = asks + 1;

      // The server starts the delay clock on the first of these and ignores the repeats, so a call
      // that does not land is only the next tick's to make — and only the first is worth a line.
      final ({int code, String body})? answer = await _put(
        AppConstants.arrivalPickupPoint, {'ride_request_id': leg.id}, prefs, token,
      );
      final int? code = answer?.code;
      final bool stored = _answeredStored(answer);

      // Taken by the server, so this leg stops pinging it.
      if(stored) _arrivalConfirmed.add(leg.id);

      _meterLog('[delay-debug] Ride #${leg.id} ask ${asks + 1}/$_arrivalMaxAsks answered ${code ?? 'nothing'}, stored: $stored (background service)');

      if(last == null) {
        _meterLog('Delay: Rider is at Ride #${leg.id}\'s pickup, within '
            '${AppConstants.pickupArrivalRadiusMeters.toStringAsFixed(0)} m — told the server (arrival-time), '
            'answered ${code ?? 'nothing'}. Its clock runs from this first call.');
      }
    }
  }

  /// Closes the stop being timed — sending it if it had already counted — and stops the clock.
  void _stopIdle(DateTime now) {
    if(!_idleTracker.isRunning) return;

    _idleTracker.endStop(now);
    _idleTracker.stop();
  }

  /// Hands the meters back: the app has taken over, the ride has ended, or there is no ride to count
  /// against. What was already counted is still the customer's, so it goes out first.
  void _pauseBilling() {
    _stopIdle(DateTime.now());
    _arrivalReportedAt.clear();
    _arrivalAsks.clear();
    _arrivalConfirmed.clear();
    _billingJourneyId = null;
  }

  void _queueIdleMinutes(Duration length) {
    final double idleMin = (length.inSeconds / 60 * 100).round() / 100;
    if(idleMin <= 0) return;

    _idleSends = _idleSends.then((_) => _sendIdleMinutes(idleMin));
  }

  Future<void> _sendIdleMinutes(double idleMin) async {
    final SharedPreferences? prefs = _prefs;
    final String? token = prefs?.getString(AppConstants.token);
    if(prefs == null || token == null || token.isEmpty) return;

    for(int attempt = 1; ; attempt++) {
      // Read at the moment of sending rather than when the stop began: the leg being carried can
      // have changed under a stop this long, and one that is no longer ongoing has nothing to add
      // the minutes to.
      final String? legId = RideBillingSnapshot.read(prefs)?.ongoingLegId;
      if(legId == null) {
        _meterLog('Idle: Nobody on board any more — $idleMin min not sent.');
        return;
      }

      _meterLog('Idle: Sending idle stop: PUT ${AppConstants.rideIdleTime} '
          '{ride_request_id: $legId, idle_min: $idleMin}');

      final int? code = (await _put(AppConstants.rideIdleTime, {
        'ride_request_id': legId, 'idle_min': idleMin,
      }, prefs, token))?.code;

      // 409 is the leg no longer being ongoing. The snapshot is the app's to write and the app is
      // gone, so this is the only way the ride ending can reach this isolate — dropped here, and
      // the snapshot with it, rather than counted on against a ride that is over. The app
      // republishes it on its next read if the ride is in fact still being driven.
      if(code == 409) {
        await RideBillingSnapshot.clear(prefs);
        _pauseBilling();
        _meterLog('Idle: Server answered 409 — the ride is no longer ongoing, so $idleMin min are dropped '
            'and counting stops here.');
        return;
      }

      // Only a call that got no answer at all is sent again: every call that reached the server is
      // added to the total, so repeating it bills the customer twice.
      if(code == 200 || code == 201) {
        _meterLog('Idle: Server answered $code — $idleMin min added for every passenger on board.');
        return;
      }

      if(code != null || attempt >= AppConstants.idleSendMaxAttempts) {
        _meterLog('Idle: Server answered ${code ?? 'nothing'} — $idleMin min not counted.');
        return;
      }

      _meterLog('Idle: No response — trying again in ${AppConstants.idleRetryDelay.inSeconds} s '
          '(try $attempt of ${AppConstants.idleSendMaxAttempts}).');
      await Future.delayed(AppConstants.idleRetryDelay);
    }
  }

  /// `ride/track` ---------------------------------------------------------------------------------
  ///
  /// The ride's own record — ETA, route version, the last tracked position `arrival-time` checks —
  /// is kept up by the app's `track` pings, and nothing else. With the app killed it stopped, and
  /// the customer's map froze on a driver who was still being reported to `record-location`. So
  /// this isolate pings it for the leg being driven, once per tick, one call at a time.
  ///
  /// Never alongside the app: [_report] only gets here past [_isHeldByTrack], and the marker that
  /// holds it is refreshed on every fix the app's own ride stream sends.

  /// The app's `track` rules, kept here the way [_gate] keeps `record-location`'s: a fix worth a
  /// ping once it has moved, and a few from a car standing still before going quiet.
  final LocationSendGate _trackGate = LocationSendGate();

  /// A ping still out. The next tick skips rather than stacking a second one behind it.
  bool _trackInFlight = false;

  /// The leg and status `track` answered 403 for — not trackable at that status. The app re-reads
  /// the ride on that; this isolate has no ride to re-read, so it stops pinging that leg and leaves
  /// it to `record-location` until the snapshot names another leg or moves this one to another
  /// status — the way `RideController` remembers its refusals by status.
  String? _trackRefusedKey;

  Future<void> _sendTrack(Position fix, SharedPreferences prefs, String token) async {
    if(_trackInFlight) return;

    final RideBillingSnapshot? snapshot = RideBillingSnapshot.read(prefs);
    final String? legId = snapshot?.drivenLegId;
    if(legId == null) {
      // Between rides, so the next one starts its stationary count fresh.
      _trackGate.reset();
      _trackRefusedKey = null;
      return;
    }
    final String legStatus = snapshot!.legs.firstWhere((RideBillingLeg leg) => leg.id == legId).status;
    final String refusalKey = '$legId|$legStatus';
    if(refusalKey == _trackRefusedKey) return;
    if(!_trackGate.accept(fix)) return;

    _trackInFlight = true;
    try {
      // The body `RideOrderRepository.trackRide` sends, readings the platform has none of left out.
      final ({int code, String body})? answer = await _post(AppConstants.rideTrack, {
        'ride_request_id': legId,
        'latitude': fix.latitude,
        'longitude': fix.longitude,
        'speed_mps': ?_reading(fix.speed),
        'heading': ?_reading(fix.heading),
        'accuracy_m': ?_reading(fix.accuracy),
        'sequence': DateTime.now().millisecondsSinceEpoch,
      }, prefs, token);

      // Nothing answered, so the movement that earned this ping stays on the gate for the next.
      if(answer == null) return;

      // Reached the server, scored or not — as the app counts it.
      _trackGate.commit(fix);

      if(answer.code == 403) {
        _trackRefusedKey = refusalKey;
        debugPrint('background ride/track answered 403 for Ride #$legId at $legStatus — not trackable, no more pings until its status changes');
      } else if(answer.code == 200) {
        debugPrint('[location] sent on track (background isolate) | Ride #$legId');
      } else {
        debugPrint('background ride/track failed: ${answer.code}');
      }
    } finally {
      _trackInFlight = false;
    }
  }

  /// A platform with nothing to report answers with a sentinel, which the backend would weigh as a
  /// real reading — the same filter `RideOrderService.trackRide` applies.
  static double? _reading(double value) => value.isNaN || value < 0 ? null : value;

  /// The two meter calls as this isolate has to make them: plain http, with the `_method: put` and
  /// the headers `ApiClient` would have put on them.
  ///
  /// Null means nothing answered, which is the one case a caller may safely try again.
  Future<({int code, String body})?> _put(String uri, Map<String, dynamic> body, SharedPreferences prefs, String token) {
    return _post(uri, {...body, '_method': 'put'}, prefs, token);
  }

  /// A POST with the headers `ApiClient` would have put on it, and the token in the body the way the
  /// app's repositories send it.
  Future<({int code, String body})?> _post(String uri, Map<String, dynamic> body, SharedPreferences prefs, String token) async {
    try {
      final http.Response response = await _http.client.post(
        Uri.parse(AppConstants.baseUrl + uri),
        headers: {
          'Content-Type': 'application/json; charset=UTF-8',
          AppConstants.localizationKey: prefs.getString(AppConstants.languageCode)
              ?? AppConstants.languages[0].languageCode!,
          'zoneId': prefs.getString(AppConstants.cacheZoneId) ?? '0',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({...body, 'token': token}),
      ).timeout(const Duration(seconds: 30));

      return (code: response.statusCode, body: response.body);
    } catch(e) {
      _http.resetAfter(e);
      debugPrint('background $uri skipped: $e');
      return null;
    }
  }

  /// Whether `arrival-time` stored the arrival: the status code is the server's whole answer, 200 or
  /// 201 for stored and anything else for refused.
  bool _answeredStored(({int code, String body})? answer) => answer?.code == 200 || answer?.code == 201;

  /// Whether the app is sending `track` for a live ride right now, in which case `record-location`
  /// is the app's to hold and not this service's to send.
  ///
  /// Read from a marker the app refreshes as it pings rather than a flag it sets once, so the hold
  /// lapses on its own: an app killed mid-ride stops refreshing, the window passes, and the service
  /// picks `record-location` back up. A flag would have left it silent for the rest of the shift,
  /// which is the one thing this service exists to prevent.
  bool _isHeldByTrack(SharedPreferences prefs) {
    final int? lastPingMs = prefs.getInt(AppConstants.lastTrackPingAt);
    if(lastPingMs == null) return false;

    final Duration since = DateTime.now().difference(
      DateTime.fromMillisecondsSinceEpoch(lastPingMs),
    );

    // A marker dated in the future is a clock that moved under us — a timezone change, or the
    // driver setting the time by hand. Read as no hold rather than as one that cannot lapse.
    if(since.isNegative) return false;

    return since < AppConstants.trackPingHoldWindow;
  }

  Future<String> _zoneId(Position fix, String token, String language, SharedPreferences prefs) async {
    final ZoneBoundary? known = ZoneBoundary.read(prefs);
    if(known != null && known.contains(fix.latitude, fix.longitude)) {
      return known.zoneId;
    }

    try {
      final http.Response response = await _http.client.get(
        Uri.parse('${AppConstants.baseUrl}${AppConstants.getZoneId}'
            '?token=$token&lat=${fix.latitude}&lng=${fix.longitude}'),
        headers: {
          'Content-Type': 'application/json; charset=UTF-8',
          AppConstants.localizationKey: language,
          'Authorization': 'Bearer $token',
        },
      ).timeout(const Duration(seconds: 30));

      if(response.statusCode == 200) {
        final dynamic body = jsonDecode(response.body);
        // Read the way `ApiResponseExtension` reads it: the envelope's `content`, and the `data`
        // inside that when the payload is wrapped again.
        dynamic content = body is Map && body.containsKey('identical_code') ? body['content'] : body;
        if(content is Map && content['data'] is Map) {
          content = content['data'];
        }

        final dynamic id = content is Map ? content['id'] : null;
        if(id != null) {
          final String zoneId = id.toString();
          await prefs.setString(AppConstants.cacheZoneId, zoneId);

          final ZoneBoundary? boundary = ZoneBoundary.fromZonePayload(
            zoneId, content, atLatitude: fix.latitude, atLongitude: fix.longitude,
          );

          if(boundary != null) {
            await boundary.write(prefs);
          } else {
            await ZoneBoundary.clear(prefs);
          }
          return zoneId;
        }
      }

      debugPrint('background zone id unavailable: ${response.statusCode}');
    } catch(e) {
      _http.resetAfter(e);
      // The type only: this request's URL carries the token, and a client exception quotes its URL.
      debugPrint('background zone id skipped: ${e.runtimeType}');
    }

    return '';
  }

  /// Stops the service from inside it, leaving the flag the app reads clear.
  Future<void> _standDown() async {
    await _prefs?.setBool(AppConstants.rideLocationServiceRunning, false);
    await FlutterForegroundTask.stopService();
  }

  /// The address is a nicety on this endpoint and the geocoder is a network call of its own, so a
  /// failure here must not cost the fix.
  Future<String> _address(Position fix) async {
    try {
      // The platform geocoder can hang with no answer, and [_report] holds its lock across this: every
      // tick after was dropped, so nothing reported once the app was gone.
      final List<geo_coding.Placemark> places = await geo_coding.Geocoding().placemarkFromCoordinates(
        fix.latitude, fix.longitude,
      ).timeout(AppConstants.locationFixTimeout);
      final geo_coding.Placemark place = places.first;
      return '${place.name}, ${place.subAdministrativeArea}, ${place.isoCountryCode}';
    } catch(e) {
      return 'Unknown Location Found';
    }
  }
}

// SUMMARY
// The driver's position after the app itself is gone. An Android foreground service with its own
// Flutter isolate, started when a driver with a ride in progress puts the app down and stopped when
// the ride ends, the app returns, or the driver goes off duty — never for a driver who is merely
// online and idle, who reports nothing while the app is away. It reads a fix every recording
// interval and posts it to `record-location` over plain http — token, zone and
// language read from shared preferences, because nothing of the app's own isolate reaches this one,
// and re-read on every tick because that copy of them is a snapshot the app's writes never reach.
// Keeps the app's rule that a tracked ride holds `record-location`, standing down for as long as
// the app keeps refreshing its `track` marker and resuming on its own once the marker goes stale —
// which is what an app killed mid-ride leaves behind.
// Pings `ride/track` for the leg being driven as well, single-flight on the same tick and only past
// that hold, so the ride's own record — ETA, route, arrival basis — keeps moving with the app gone.
// Carries the ride's two meters over with it. Whoever has the fixes does the counting, and the
// `track` marker decides which that is: while the app is alive it counts idle and reports the
// pickup arrivals itself and this isolate keeps away from both; once the app is gone this isolate
// runs the same IdleTimeTracker against the same radii and posts to the same `idle-time` and
// `arrival-time`, reading which legs are at which status from the RideBillingSnapshot the app
// publishes to shared preferences, because the ride payload it would otherwise read them from never
// reaches here.
// Holds the single foreground-service slot the app has, so it stands aside when the
// order-notification service already has it, and publishes whether it is the holder for the push
// isolate to read. Starting is single-flight — there is one slot and the second concurrent start
// throws, so two callers asking at once share one start rather than one of them concluding from the
// failure that nothing is running. Android only: a terminated iOS app runs no code at all.
