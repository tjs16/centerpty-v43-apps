import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import 'package:geolocator/geolocator.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sixam_mart_delivery/features/ride_module/map/domain/idle_time_tracker.dart';
import 'package:sixam_mart_delivery/features/ride_module/ride_order/domain/services/ride_order_service_interface.dart';
import 'package:sixam_mart_delivery/features/splash/controllers/splash_controller.dart';
import 'package:sixam_mart_delivery/helper/active_ride_registry.dart';
import 'package:sixam_mart_delivery/helper/ride_billing_snapshot.dart';
import 'package:sixam_mart_delivery/helper/ride_location_dispatcher.dart';
import 'package:sixam_mart_delivery/helper/open_idle_stop.dart';
import 'package:sixam_mart_delivery/helper/rider_location_sender.dart';
import 'package:sixam_mart_delivery/util/app_constants.dart';
import 'package:sixam_mart_delivery/helper/custom_print_helper.dart';

/// The two meters a ride is billed by: the delay a passenger kept the driver waiting, and the idle
/// time the car stood still with someone aboard.
///
/// One service, because they are one decision made twice a second from the same fix — a car
/// standing at a gate is the next passenger's delay and must not also be idle for the passenger
/// already in it, and only something that knows both can say so.
///
/// Reads the ride from [ActiveRideRegistry] and nothing else. These are money, and the ride payload
/// the screens draw from is replaced by every details read: when the meters followed it, opening a
/// finished ride from history mid-journey billed the wrong trip.
///
/// Lifted out of `RideController`, which had grown to hold the ride, the screens, the route, the
/// polling and both meters. Moved as it stood — same thresholds, same calls, same log wording —
/// so this change cannot alter a fare.
class RideMeterService {
  RideMeterService._();

  static final RideMeterService instance = RideMeterService._();

  RideOrderServiceInterface get _rides => Get.find<RideOrderServiceInterface>();

  StreamSubscription<Position>? _fixes;

  /// Starts both meters on the ride stream's fixes.
  ///
  /// Subscribes to [RiderLocationSender.fixes] rather than being called from the ride's `track`
  /// ping, which is where this used to hang. Two things came of that coupling: the meters stopped
  /// wherever the ping was gated — a status the endpoint would not take, a throttled fix — and they
  /// could not run at all once the position was carried by a channel other than `track`.
  ///
  /// Idempotent. Called when a ride id is set and again on every lifecycle change behind it.
  void start() {
    if(_fixes != null) return;

    _fixes = RiderLocationSender.instance.fixes.listen(_onFix, onError: (Object e) {
      // A throw here would cancel the subscription and both meters would stop for the rest of the
      // ride with nothing saying so.
      _idleLog(_idleLogId, 'meter stream error: $e');
    });
    if(kDebugMode) _fixSilenceTimer ??= Timer.periodic(const Duration(seconds: 30), (_) => _logFixSilence());
  }

  /// No ride, so nothing to meter. Closes the stop in progress rather than leaving it on a clock no
  /// fix will ever end.
  void stop() {
    _fixes?.cancel();
    _fixes = null;
    _fixSilenceTimer?.cancel();
    _fixSilenceTimer = null;
    pauseIdleTracking();
  }

  void _onFix(Position position) {
    _lastFixAt = DateTime.now();
    reportPickupArrival(position);
    feedIdleTracker(position, _meteredStatus);
  }

  /// The ride's status as the meters need it, from the registry rather than the ride payload.
  ///
  /// Only one distinction matters to them: somebody aboard, or not. A leg being carried says the
  /// first; anything else is a car on its way to a pickup, and that wait is delay, not idle.
  String get _meteredStatus => ActiveRideRegistry.instance.ongoingLegId != null
      ? AppConstants.ongoing
      : AppConstants.accepted;

  bool get _isShared => ActiveRideRegistry.instance.ride?.isShared ?? false;

  /// Delay ----------------------------------------------------------------------------------------
  ///
  /// The fee runs from the arrival the server stores to the trip starting. The device's part is to
  /// tell the server the driver is at the pickup; the minutes are the server's own.

  /// When each leg last asked for its arrival to be stored.
  ///
  /// With none stored the customer is charged nothing, so the app keeps asking while the driver is
  /// near until the server answers 200 or 201. This only spaces those asks out.
  final Map<String, DateTime> _arrivalReportedAt = {};

  /// How many times each leg's arrival has been asked for.
  final Map<String, int> _arrivalAttempts = {};

  /// Legs whose arrival the server answered 200 or 201 for. Nothing more is asked for them.
  final Set<String> _arrivalConfirmed = {};

  /// What paces the arrival asks.
  ///
  /// The status code says whether the server took the arrival: 200 or 201 stored it, anything else
  /// refused it. So the app asks again until one of those and stops there.
  ///
  /// The floor keeps a fast carrier from turning every fix into a call, and the cap only stops a
  /// pathological loop; neither rations the asks any more.
  static const Duration _arrivalAskFloor = Duration(seconds: 5);
  static const int _arrivalMaxAsks = 60;

  /// Debug only: when this device first saw the driver inside the pickup radius, per leg, and
  /// whether the last fix was inside — so the log can say when the driver reached each pickup and
  /// how long they waited there before the trip started.
  final Map<String, DateTime> _arrivalEnteredAt = {};
  final Map<String, bool> _arrivalInside = {};

  /// Debug only: how long the rider waited at each pickup, kept from the trip start so the
  /// completion log can set it against the delay minutes the server billed.
  final Map<String, Duration> _pickupWait = {};

  /// Debug only: when the wait at each pickup was last written to the log, and which legs have had
  /// their first `arrival-time` call logged. Both exist to keep one wait to a handful of lines.
  final Map<String, DateTime> _arrivalProgressLoggedAt = {};
  final Set<String> _arrivalCallLogged = {};

  /// Debug only: what `[delay-debug]` lines compare a refused arrival against.
  Timer? _fixSilenceTimer;
  DateTime? _lastFixAt;
  String? _legsLogged;
  final Map<String, DateTime> _distanceLoggedAt = {};

  /// Both meters log to the console, for whoever is watching a debug build.
  static void _delayLog(String rideId, String message) => customPrint('===============>> Ride #$rideId: $message');

  static void _idleLog(String rideId, String message) => customPrint('===============>> Ride #$rideId: Idle: $message');

  static String _clock(DateTime time) => time.toIso8601String().substring(11, 19);

  static String _span(Duration wait) => '${wait.inMinutes} min ${wait.inSeconds % 60} s (${(wait.inSeconds / 60).toStringAsFixed(2)} min)';

  static String _amount(double value) => value.toStringAsFixed(2);

  /// Debug only: the free waiting time before delay counts, from `/config`'s
  /// `ride_safety_delay_time_in_seconds`. Null when config has not loaded.
  Duration? get _freeWait {
    final int? seconds = Get.find<SplashController>().configModel?.rideSafetyDelayTimeInSeconds;
    return seconds == null ? null : Duration(seconds: seconds);
  }

  String get _freeWaitSource {
    final config = Get.find<SplashController>().configModel;
    return 'config ride_safety_delay_time: ${config?.safetyFeatureMinimumTripDelayTime} ${config?.safetyFeatureMinimumTripDelayTimeType}'
        ', ride_safety_delay_time_in_seconds: ${config?.rideSafetyDelayTimeInSeconds}';
  }

  /// A leg still on its way to its passenger. `out_for_pickup` is the same wait as `accepted`, as
  /// `RideHelper.isLiveStatus` already has it; skipping it meant no arrival was ever stamped for it.
  bool _isHeadingToPickup(String? status) => status == AppConstants.accepted || status == AppConstants.outForPickup;

  /// Each leg with its status and pickup point (GeoJSON, longitude first). Each passenger of a
  /// shared ride has their own pickup; an ordinary ride is just the trip.
  List<(String?, String?, List<double>?)> get _pickupLegs {
    return ActiveRideRegistry.instance.legs.map((RideBillingLeg leg) => (
      leg.id,
      leg.status,
      leg.pickupLatitude == null || leg.pickupLongitude == null
          ? null
          : <double>[leg.pickupLongitude!, leg.pickupLatitude!],
    )).toList();
  }

  /// Debug only: when a position last went out, on whichever carrier took it.
  String get _lastSentNote {
    final DateTime? sentAt = RideLocationDispatcher.instance.lastPositionSentAt;
    return sentAt == null ? 'no position sent yet' : 'last position sent ${DateTime.now().difference(sentAt).inSeconds} s ago';
  }

  /// Debug only: fired by a timer because a silent GPS stream leaves no fix to log from.
  void _logFixSilence() {
    final DateTime? lastFixAt = _lastFixAt;
    if(lastFixAt == null) return;

    final int silent = DateTime.now().difference(lastFixAt).inSeconds;
    if(silent < 15) return;

    for(final (String? legId, String? status, List<double>? point) in _pickupLegs) {
      if(legId == null || !_isHeadingToPickup(status) || point == null || point.length < 2) continue;
      if(_arrivalInside[legId] != true || _arrivalConfirmed.contains(legId)) continue;
      _delayLog(legId, '[delay-debug] no GPS fix for $silent s at this pickup and arrival not stored, so no ask or '
          'position can go out until the car moves; $_lastSentNote');
    }
  }

  void reportPickupArrival(Position position) {
    _loadArrivalStamps();

    if(kDebugMode) {
      final String legs = ActiveRideRegistry.instance.legs.map((RideBillingLeg leg) =>
          '${leg.id}=${leg.status}${leg.pickupLatitude == null || leg.pickupLongitude == null ? ' (no pickup point)' : ''}').join(', ');
      if(legs != _legsLogged) {
        _legsLogged = legs;
        _delayLog(ActiveRideRegistry.instance.journeyId ?? '-', '[delay-debug] legs the meter sees: $legs');
      }
    }

    // Each passenger is stamped at their own pickup with their own leg's id — measured from the
    // other passenger's gate, the server rejects it.
    final DateTime now = DateTime.now();
    for(final (String? legId, String? status, List<double>? point) in _pickupLegs) {
      // The server takes the call only while the leg is on its way to the pickup; once it is ongoing
      // the wait is over.
      if(legId == null || !_isHeadingToPickup(status) || point == null || point.length < 2) continue;

      // GeoJSON order, longitude first.
      final double meters = Geolocator.distanceBetween(position.latitude, position.longitude, point[1], point[0]);
      final bool inside = meters <= AppConstants.pickupArrivalRadiusMeters;

      final DateTime? distanceLoggedAt = _distanceLoggedAt[legId];
      if(distanceLoggedAt == null || now.difference(distanceLoggedAt) >= const Duration(seconds: 5)) {
        _distanceLoggedAt[legId] = now;
        _delayLog(legId, '[delay-debug] distance to pickup: ${meters.toStringAsFixed(0)} m | defined distance: '
            '${AppConstants.pickupArrivalRadiusMeters.toStringAsFixed(0)} m | inside: $inside | status: $status | '
            'accuracy: ${position.accuracy.toStringAsFixed(0)} m');
      }

      if(inside != (_arrivalInside[legId] ?? false)) {
        _arrivalInside[legId] = inside;
        if(inside && !_arrivalEnteredAt.containsKey(legId)) {
          _arrivalEnteredAt[legId] = now;
          _saveArrivalStamps();
          final Duration? free = _freeWait;
          _delayLog(legId, 'Rider arrived in the pickup zone at ${_clock(now)}, ${meters.toStringAsFixed(0)} m from the '
              'pickup point (zone ${AppConstants.pickupArrivalRadiusMeters.toStringAsFixed(0)} m). Waiting starts now.');
          _delayLog(legId, free == null
              ? 'Free time unknown (config not loaded); every minute after it is delay.'
              : 'The passenger has ${_span(free)} free; every minute after that is delay.');
        } else if(inside) {
          _delayLog(legId, 'Rider is back in the pickup zone, ${meters.toStringAsFixed(0)} m from the pickup point.');
        } else {
          /// The ask budget goes back with them.
          ///
          /// The zone is 150 m across, which a car drives through in seconds on the way to the
          /// actual gate. Spending the budget on that pass — every ask refused, because the server
          /// had no position of a driver who was still moving — left nothing for the arrival that
          /// mattered, and the delay clock then never started at all.
          _arrivalAttempts.remove(legId);
          _delayLog(legId, 'Rider left the pickup zone, now ${meters.toStringAsFixed(0)} m from the pickup point. '
              'Arrival asks reset; they start again if the rider comes back.');
        }
      }
      if(!inside) continue;

      if(!_arrivalAskIsDue(legId, now)) continue;

      final DateTime arrivedAt = _arrivalEnteredAt[legId] ?? now;
      final Duration waited = now.difference(arrivedAt);
      final Duration? free = _freeWait;

      // The call goes every few seconds while the driver waits. The log follows the minute instead,
      // in one line, or a ten-minute wait is forty lines of the same thing.
      final DateTime? loggedAt = _arrivalProgressLoggedAt[legId];
      if(loggedAt == null || now.difference(loggedAt) >= const Duration(minutes: 1)) {
        _arrivalProgressLoggedAt[legId] = now;
        _delayLog(legId, free == null
            ? 'Still waiting at the pickup: ${_span(waited)} so far.'
            : waited < free
                ? 'Still waiting at the pickup: ${_span(waited)} so far, ${_span(free - waited)} of free time left.'
                : 'Still waiting at the pickup: ${_span(waited)} so far; delay is counting: ${_span(waited - free)}.');
      }

      // Only the first call is logged: the repeats are the same ask with the same answer, and it is
      // the first one the server starts its clock on.
      final bool isFirstCall = _arrivalCallLogged.add(legId);

      _arrivalAttempts[legId] = (_arrivalAttempts[legId] ?? 0) + 1;
      _saveArrivalStamps();

      final int ask = _arrivalAttempts[legId]!;

      _rides.arrivalPickupPoint(legId).then((dynamic result) {
        final Response response = result as Response;
        // The status code is the server's whole answer: 200 or 201 stored the arrival, anything else refused it.
        final bool stored = response.statusCode == 200 || response.statusCode == 201;
        if(stored) _arrivalConfirmed.add(legId);

        _delayLog(legId, '[delay-debug] ask $ask/$_arrivalMaxAsks answered ${response.statusCode}, stored: $stored | '
            'rider ${meters.toStringAsFixed(0)} m from pickup | app ${WidgetsBinding.instance.lifecycleState?.name} | '
            '$_lastSentNote');

        if(isFirstCall || stored) {
          _delayLog(legId, stored
              ? 'The server has taken the arrival (stored: true) — its delay clock runs from here.'
              : 'Told the server the rider is at the pickup (PUT arrival-time) — answered '
                  '${response.statusCode}, so not stored. Asked again as newer fixes land.');
        }
      }).catchError((Object e) {
        // Fire-and-forget, so anything thrown in there is an unhandled exception that takes the
        // confirmation with it and leaves the leg pinging a server that has already said yes.
        _delayLog(legId, 'Arrival ping $ask could not be read — $e');
      });
    }
  }

  /// Reads back the arrival stamps a previous run left behind.
  ///
  /// Only the two things that must not restart with the process: when each leg's pickup was first
  /// reached, which the recorded delay figure is measured from, and how many asks that leg has had,
  /// so a relaunch does not buy the driver another six.
  ///
  /// Called before the stamps are read, not at construction: the service is a singleton and may
  /// exist before shared preferences is registered.
  void _loadArrivalStamps() {
    if(_arrivalStampsLoaded) return;
    _arrivalStampsLoaded = true;

    try {
      final String? stored = Get.find<SharedPreferences>().getString(AppConstants.rideArrivalStamps);
      if(stored == null || stored.isEmpty) return;

      final dynamic json = jsonDecode(stored);
      if(json is! Map) return;

      // A journey change clears them, so stamps from a different ride are not this ride's.
      if(json['journey_id'] != ActiveRideRegistry.instance.journeyId) return;

      for(final dynamic entry in (json['legs'] as List? ?? [])) {
        if(entry is! Map || entry['id'] is! String) continue;

        final DateTime? at = DateTime.tryParse('${entry['at']}');
        if(at != null) _arrivalEnteredAt[entry['id']] = at;
        _arrivalAttempts[entry['id']] = (entry['asks'] as num?)?.toInt() ?? 0;
      }
    } catch(e) {
      _delayLog('-', 'arrival stamps unreadable, starting fresh: $e');
    }
  }

  bool _arrivalStampsLoaded = false;

  /// Writes the stamps where the next launch can find them. Failure costs the recorded figure its
  /// accuracy across a kill and nothing else, so it is logged rather than thrown.
  void _saveArrivalStamps() {
    try {
      Get.find<SharedPreferences>().setString(AppConstants.rideArrivalStamps, jsonEncode({
        'journey_id': ActiveRideRegistry.instance.journeyId,
        'legs': [
          for(final String legId in _arrivalEnteredAt.keys)
            {
              'id': legId,
              'at': _arrivalEnteredAt[legId]!.toIso8601String(),
              'asks': _arrivalAttempts[legId] ?? 0,
            },
        ],
      }));
    } catch(e) {
      _delayLog('-', 'arrival stamps not saved: $e');
    }
  }

  /// Whether this leg's arrival is worth asking for again.
  ///
  /// Three gates, each of which alone would make an ask pointless: the schedule, the cap, and
  /// whether a newer position has reached the server since the last ask — the server decides from
  /// that position, so without a new one the answer cannot change.
  bool _arrivalAskIsDue(String legId, DateTime now) {
    if(_arrivalConfirmed.contains(legId)) return false;
    if((_arrivalAttempts[legId] ?? 0) >= _arrivalMaxAsks) return false;

    final DateTime? lastAsk = _arrivalReportedAt[legId];
    if(lastAsk != null && now.difference(lastAsk) < _arrivalAskFloor) return false;

    _arrivalReportedAt[legId] = now;
    return true;
  }

  /// A passenger has boarded, so their delay clock stops here.
  ///
  /// Writes the two recorded figures this leg is settled from — when the pickup happened and the
  /// device's own estimate of the delay — and keeps the wait for the completion log to set against
  /// what the server bills.
  void onPassengerBoarded(String legId) {
    _loadArrivalStamps();
    _restartIdleAtBoarding(legId);

    final DateTime startedAt = DateTime.now();
    final DateTime? arrivedAt = _arrivalEnteredAt[legId];

    _delayLog(legId, 'Passenger arrived and the trip started at ${_clock(startedAt)} (OTP matched).');

    if(arrivedAt == null) {
      _delayLog(legId, 'Rider never reached the pickup zone on this device, so no arrival was sent.');
      _delayLog(legId, 'No arrival means no delay fee for this ride.');
      return;
    }

    final Duration wait = startedAt.difference(arrivedAt);
    _pickupWait[legId] = wait;
    final Duration? free = _freeWait;
    _delayLog(legId, 'Delay clock stopped. Rider arrived at ${_clock(arrivedAt)} and waited ${_span(wait)}.');

    if(free != null) {
      final Duration delay = wait > free ? wait - free : Duration.zero;
      _delayLog(legId, 'Delay min = waiting − free = ${_amount(wait.inSeconds / 60)} − '
          '${_amount(free.inSeconds / 60)} = ${_span(delay)} (device estimate). '
          'The server bills its own; the result comes with the completed ride.');
    }
  }

  /// Debug only: where the two delay settings live. Neither is in `/api/v1/config` or the ride
  /// details, so the app cannot print their values — only that they are missing and who sets them.
  void logDelaySettings(String rideId) {
    final Duration? free = _freeWait;
    _delayLog(rideId, 'Settings: free min ${free == null ? 'unknown, config not loaded' : '${_span(free)} ($_freeWaitSource)'}. '
        'Delay amount per min is NOT sent by the server — admin sets it in Fare setup → "Trip Delay Fee (Per min)" '
        '(${_isShared ? 'shared ride' : 'regular ride'}).');
  }

  /// Idle -----------------------------------------------------------------------------------------
  ///
  /// The car standing still with a passenger aboard. The app decides what counts as idle (see
  /// [IdleTimeTracker]) and sends each counted stop to `idle-time` as it ends; the server keeps the
  /// running total, adds it to every passenger aboard, and takes the free minutes off once at
  /// settlement.

  late final IdleTimeTracker _idleTracker = IdleTimeTracker(
    onIdleStarted: (since) {
      _publishOpenStop();
      _idleLog(_idleLogId, 'Car standing still since ${_clock(since)} — '
          '${AppConstants.idleMinStop.inSeconds} s within ${AppConstants.idleStopRadiusMeters.toStringAsFixed(0)} m, '
          'so this stop now counts as idle.');
    },
    onIdleProgress: (soFar) => _idleLog(_idleLogId, 'Car still idle: ${_span(soFar)} so far.'),
    onIdleEnded: (length, endedAt) {
      // Closed here, so neither meter continues a stop that has already been billed.
      _publishOpenStop();
      _idleLog(_idleLogId, 'Idle stop ended at ${_clock(endedAt)}; it lasted ${_span(length)}.');
      _queueIdleMinutes(length);
    },
  );

  /// Each send waits for the one before it, so stops reach the server in order and ending the ride
  /// can wait for all of them.
  Future<void> _idleSends = Future.value();

  /// Debug only: the minutes the server has taken for this journey.
  double _idleSentMinutes = 0;
  String? _idleJourneyId;
  bool _idlePausedAtPickup = false;

  String get _idleLogId => _idleLegId() ?? ActiveRideRegistry.instance.journeyId ?? '-';

  /// The leg the minutes are sent with. Any passenger aboard identifies a shared ride — the server
  /// adds the minutes to everyone aboard — so this is just one whose leg is ongoing.
  String? _idleLegId() => ActiveRideRegistry.instance.ongoingLegId;

  /// The leg whose pickup the car is waiting at, if any. On a shared ride the car stands at the next
  /// passenger's gate with the first one aboard; that wait is the next passenger's delay fee, and
  /// counting it as idle would bill it to the passenger already in the car.
  String? _waitingAtPickupLeg(Position position) {
    for(final (String? legId, String? status, List<double>? point) in _pickupLegs) {
      if(legId == null || !_isHeadingToPickup(status) || point == null || point.length < 2) continue;

      final double meters = Geolocator.distanceBetween(position.latitude, position.longitude, point[1], point[0]);
      if(meters <= AppConstants.pickupArrivalRadiusMeters) return legId;
    }
    return null;
  }

  void feedIdleTracker(Position position, String rideStatus) {
    final DateTime now = DateTime.now();

    /// The registry's journey, so a details read cannot look like a change of ride and reset the
    /// stop being timed under the driver.
    final String? meteredJourneyId = ActiveRideRegistry.instance.journeyId;
    if(meteredJourneyId != _idleJourneyId) {
      _idleJourneyId = meteredJourneyId;
      _idleSentMinutes = 0;
      _idlePausedAtPickup = false;
      _idleTracker.stop();
    }

    // Idle is billed only with a passenger aboard; before that the wait is the delay fee.
    if(rideStatus != AppConstants.ongoing) {
      _idleTracker.stop();
      return;
    }

    final String? pickupLeg = _waitingAtPickupLeg(position);
    if(pickupLeg != null) {
      if(!_idlePausedAtPickup) {
        _idlePausedAtPickup = true;
        _idleLog(_idleLogId, 'Car is at Ride #$pickupLeg\'s pickup waiting for that passenger — that wait is their '
            'delay fee, not idle, so idle counting is paused.');
        _idleTracker.endStop(now);
        _idleTracker.stop();
      }
      // Cleared on every fix here, not only on the way in: a stop saved before the pickup — not yet
      // idle, so ending it published nothing — would otherwise be continued once the car drives off,
      // with the whole wait at the gate inside it.
      _clearOpenStop();
      return;
    }

    if(_idlePausedAtPickup) {
      _idlePausedAtPickup = false;
      _idleLog(_idleLogId, 'No longer waiting at a pickup point — idle counting starts again from here.');
    }

    if(!_idleTracker.isRunning) {
      /// A stop the background service was timing before the app came back, continued rather than
      /// restarted: idle is elapsed stillness, so the moment the car stopped is the one thing a
      /// handover must not lose.
      final OpenIdleStop? handedOver = _openStop(position);

      _idleTracker.start(position.latitude, position.longitude, now, since: handedOver?.since);

      _idleLog(_idleLogId, handedOver == null
          ? 'Passenger on board; idle tracking is on — a stop counts once the car stays within '
              '${AppConstants.idleStopRadiusMeters.toStringAsFixed(0)} m for ${AppConstants.idleMinStop.inSeconds} s.'
          : 'Taking over a stop that began at ${_clock(handedOver.since)} — '
              '${_span(now.difference(handedOver.since))} of it already counted elsewhere.');
      return;
    }

    _idleTracker.onFix(position.latitude, position.longitude, position.accuracy, now);
    _publishOpenStop();
  }

  /// The stop handed over by whoever was metering before this app was, if the car is still where
  /// it was being timed.
  OpenIdleStop? _openStop(Position position) {
    final String? journeyId = ActiveRideRegistry.instance.journeyId;
    if(journeyId == null) return null;

    try {
      return OpenIdleStop.read(Get.find<SharedPreferences>(), journeyId,
        latitude: position.latitude, longitude: position.longitude,
      );
    } catch(e) {
      return null;
    }
  }

  /// Drops the saved stop, so nobody continues it. For a pickup and a boarding, where the car's
  /// stillness is a passenger's wait and not idle.
  void _clearOpenStop() {
    try {
      OpenIdleStop.clear(Get.find<SharedPreferences>());
    } catch(e) {
      debugPrint('open idle stop not cleared: $e');
    }
  }

  /// Publishes the stop being timed, or clears it when there is none.
  ///
  /// Failure costs a handover its continuity and nothing else, so it is swallowed: the meter in
  /// this process goes on counting either way.
  void _publishOpenStop() {
    final String? journeyId = ActiveRideRegistry.instance.journeyId;

    try {
      final SharedPreferences prefs = Get.find<SharedPreferences>();
      final ({double latitude, double longitude, DateTime since})? stop = _idleTracker.openStop;

      if(journeyId == null || stop == null) {
        OpenIdleStop.clear(prefs);
        return;
      }
      OpenIdleStop.write(prefs, OpenIdleStop(
        journeyId: journeyId, latitude: stop.latitude, longitude: stop.longitude, since: stop.since,
      ));
    } catch(e) {
      debugPrint('open idle stop not published: $e');
    }
  }

  void _queueIdleMinutes(Duration length) {
    final double idleMin = (length.inSeconds / 60 * 100).round() / 100;
    if(idleMin <= 0) return;

    _idleSends = _idleSends.then((_) => _sendIdleMinutes(idleMin));
  }

  Future<void> _sendIdleMinutes(double idleMin) async {
    for(int attempt = 1; ; attempt++) {
      final String? legId = _idleLegId();
      if(legId == null) {
        _idleLog(ActiveRideRegistry.instance.journeyId ?? '-', 'No passenger on board any more — ${_amount(idleMin)} min not sent.');
        return;
      }

      final Response response = await _rides.sendIdleTime(legId, idleMin);
      final int? code = response.statusCode;

      if(code == 200 || code == 201) {
        _idleSentMinutes += idleMin;
        _idleLog(legId, 'Sent ${_amount(idleMin)} min to idle-time — answered $code, added for every passenger on board. '
            'Sent this ride so far: ${_amount(_idleSentMinutes)}.');
        return;
      }

      // Only a call that got no answer at all is sent again: every call that reached the server is
      // added to the total, so repeating it bills the customer twice.
      if(code == null || code == 1) {
        if(attempt >= AppConstants.idleSendMaxAttempts) {
          _idleLog(legId, 'No response after $attempt tries — ${_amount(idleMin)} min not sent.');
          return;
        }
        _idleLog(legId, 'No response — trying again in ${AppConstants.idleRetryDelay.inSeconds} s (try $attempt of ${AppConstants.idleSendMaxAttempts}).');
        await Future.delayed(AppConstants.idleRetryDelay);
        continue;
      }

      _idleLog(legId, code == 409
          ? 'Server answered 409 — the ride is no longer ongoing, so ${_amount(idleMin)} min are dropped.'
          : 'Server answered $code ${response.body ?? ''} — ${_amount(idleMin)} min dropped, not retried.');
      return;
    }
  }

  /// Sends the stop in progress, and waits for every stop still being sent, before the ride's status
  /// changes. Once the leg leaves `ongoing` the server answers 409 and those minutes are lost.
  Future<void> flushIdleTime(String rideId) async {
    if(_idleTracker.isIdle) {
      _idleLog(rideId, 'Ride is ending while the car is idle — sending this last stop first.');
      _idleTracker.endStop(DateTime.now());
    }

    await _idleSends.timeout(AppConstants.idleFlushTimeout, onTimeout: () {
      _idleLog(rideId, 'Last idle stop is still sending after ${AppConstants.idleFlushTimeout.inSeconds} s — ending the ride anyway.');
    });
  }

  /// The ride stream is closing, so a stop in progress is closed now rather than left running on a
  /// clock that no fix will ever end.
  void pauseIdleTracking() {
    if(!_idleTracker.isRunning) return;

    _idleLog(_idleLogId, 'Ride stream closed — idle tracking paused until it opens again.');
    _idleTracker.endStop(DateTime.now());
    _idleTracker.stop();
  }

  /// A passenger has just boarded. The car is usually still at their gate while they get in, and
  /// that stop is neither their delay (the clock stopped at OTP) nor idle for anyone aboard.
  void _restartIdleAtBoarding(String rideId) {
    // Whether or not this meter was timing it: a stop saved by the service is the same gate wait.
    _clearOpenStop();
    if(!_idleTracker.isRunning) return;

    _idleLog(rideId, 'Passenger boarded — idle counting starts fresh from here; the boarding stop is not billed.');
    _idleTracker.stop();
  }

  /// Results --------------------------------------------------------------------------------------
  ///
  /// What the server actually billed, once a leg has ended. The figures come off the re-read ride
  /// payload, which is the caller's to supply — this service holds no ride.

  /// Debug only: what the server billed for idle once the leg has ended.
  void logIdleResult(String rideId, String status, {String? serverIdleMinutes, double serverIdleFee = 0}) {
    _idleLog(rideId, 'Ride $status. Sent ${_amount(_idleSentMinutes)} min; server reports idle_time '
        '${serverIdleMinutes ?? '-'} min and idle_fee ${_amount(serverIdleFee)}.');
    _idleLog(rideId, 'Idle fee = (idle min − free min) × amount per min. Neither the free min (Business Setup → Fare & '
        'Penalty → "Start count idle fee after") nor the amount (Fare setup → "Idle Fee (Per min)", '
        '${_isShared ? 'shared ride' : 'regular ride'}) is sent by the server.');
    if(_isShared) {
      _idleLog(rideId, 'Shared ride: every passenger on board during a stop is charged for it; these figures are the journey\'s.');
    }
  }

  /// Debug only: the delay the server billed once the ride has ended, read off the re-read details.
  void logDelayResult(String rideId, String status, {double delayMinutes = 0, double delayFee = 0}) {
    final Duration? wait = _pickupWait[rideId];

    _delayLog(rideId, 'Ride $status. Server billed delay ${_amount(delayMinutes)} min, fee ${_amount(delayFee)}'
        '${wait == null ? '' : '; rider waited ${_span(wait)}'}.');

    if(delayMinutes <= 0 || delayFee <= 0) {
      _delayLog(rideId, 'No delay fee — either the passenger came within the free minutes, or the server has no '
          'arrival for this ride.');
    } else {
      final Duration? free = _freeWait;
      _delayLog(rideId, 'Delay fee = ${_amount(delayMinutes)} min × ${_amount(delayFee / delayMinutes)} per min = ${_amount(delayFee)}.');
      // The free minutes the server took off, worked back out of its own figures: the two disagreeing
      // is what a wrongly billed delay looks like.
      if(wait != null) {
        _delayLog(rideId, 'Free min the server used ≈ ${_amount(wait.inSeconds / 60 - delayMinutes)}'
            '${free == null ? '' : ', config says ${_amount(free.inSeconds / 60)}'}.');
      }
    }

    logDelaySettings(rideId);

    if(_isShared) {
      _delayLog(rideId, 'Shared ride: these figures are from the journey, not this passenger alone.');
    }
  }

  /// Forgets everything kept per ride. Called where the ride's own ordering state is reset.
  void resetForNewRide() {
    _arrivalReportedAt.clear();
    _arrivalAttempts.clear();
    _arrivalConfirmed.clear();
    _arrivalStampsLoaded = true;
    _arrivalEnteredAt.clear();
    _arrivalInside.clear();
    _pickupWait.clear();
    _arrivalProgressLoggedAt.clear();
    _arrivalCallLogged.clear();
    _lastFixAt = null;
    _legsLogged = null;
    _distanceLoggedAt.clear();
  }
}

// SUMMARY
// The delay meter and the idle meter as one service, fed one GPS fix at a time. Tells the server
// the driver has reached each pickup (`arrival-time`, once per leg per interval, per leg id so a
// shared ride's passengers are never confused), counts stops with a passenger aboard and sends
// each one to `idle-time` as it ends, pauses idle while the car waits at another passenger's gate
// so one wait is not billed twice, and records the six figures a ride is settled from. Reads the
// ride only from `ActiveRideRegistry`, so no screen can move a meter.
