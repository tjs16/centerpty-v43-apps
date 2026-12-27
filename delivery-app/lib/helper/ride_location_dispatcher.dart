import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:sixam_mart_delivery/features/splash/controllers/splash_controller.dart';
import 'package:sixam_mart_delivery/helper/active_ride_registry.dart';
import 'package:sixam_mart_delivery/util/app_constants.dart';
import 'package:sixam_mart_delivery/util/enums.dart';

/// Where one fix of the driver's position goes.
enum RideLocationChannel {
  /// `client-location-update` on `private-user-location`.
  pusher,

  /// `POST rideshare/rider/ride/track`, the ride's own record.
  track,

  /// `POST delivery-man/record-location-data`.
  recordLocation,
}

/// Decides where the driver's position goes, and how often.
///
/// One function, asked rather than answered: before this, the channel was chosen in
/// `ProfileRepository` while the ride's own pings were throttled in `RideController`, so no single
/// place knew what the app was sending or at what rate — and the two could be quiet at once.
///
/// The rule it applies, as specified:
///
/// | pusher | ride | channel | no sooner than |
/// |---|---|---|---|
/// | on | any | pusher | 4 s |
/// | off | live | track | 5 s |
/// | off | none | record-location | 10 s |
///
/// `record-location` is held to 5 s instead while a ride is live (the app off screen, or `track`
/// refused).
///
/// Note what the second row's absence means: with pusher on, `ride/track` is not called, so the
/// customer's live map, the ETA, the route and the server's own distance and idle scoring have
/// nothing feeding them. That is the specified behaviour and the decision is the product's, not
/// this class's — it is written down here because the next person to read this file will wonder.
class RideLocationDispatcher {
  RideLocationDispatcher._();

  static final RideLocationDispatcher instance = RideLocationDispatcher._();

  /// Whether the server wants positions over the socket. Read per fix rather than cached: the
  /// config arrives after the first launch screens, and a driver whose shift started before it did
  /// should not be reporting the old way all day.
  bool get pusherEnabled {
    if(!Get.isRegistered<SplashController>()) return false;

    final SplashController splash = Get.find<SplashController>();
    if(!(splash.configModel?.webSocketStatus ?? false)) return false;

    /// Enabled is not the same as connected, and only one of the two can carry a position.
    ///
    /// A socket that fails its upgrade — Reverb restarting, a proxy that does not pass websockets
    /// — leaves `trigger` silently doing nothing, and with pusher named as the carrier `track` and
    /// `record-location` are not called either. The driver then reports nothing at all while every
    /// log line says a fix went out. Picked from the live connection state instead, so a dead
    /// socket falls back to HTTP rather than swallowing the shift.
    return splash.pusherConnectionStatus == 'Connected';
  }

  /// The channel this fix belongs on.
  ///
  /// The ride comes from [ActiveRideRegistry], never from `RideController.tripDetail`: a details
  /// read replaces that field, and a driver's reporting must not change because a screen opened.
  RideLocationChannel channelNow() {
    // A delivery build reports on record-location only, foreground and background alike.
    if(AppConstants.appMode == AppMode.delivery) return RideLocationChannel.recordLocation;
    if(pusherEnabled) return RideLocationChannel.pusher;
    if(ActiveRideRegistry.instance.hasLiveRide) return RideLocationChannel.track;
    return RideLocationChannel.recordLocation;
  }

  /// Which of the two `record-location` carriers takes this fix.
  ///
  /// `track` is not one of them. It is the ride's own record, sent by the ride against the leg
  /// being driven, and this path — the resting clock, and the ride stream while the app is off
  /// screen — carries the position everything else in the app reads.
  RideLocationChannel recordChannelNow() =>
      AppConstants.appMode != AppMode.delivery && pusherEnabled
          ? RideLocationChannel.pusher : RideLocationChannel.recordLocation;

  /// When each channel last carried a fix. Per channel, not one clock for all three: a ride that
  /// ends mid-interval should not owe the next channel the remainder of the last one's wait.
  final Map<RideLocationChannel, DateTime> _lastSentAt = {};

  /// Whether [channel] may carry a fix now.
  ///
  /// Read-only; [commit] is what charges the interval, at the moment the call is made.
  bool allows(RideLocationChannel channel, DateTime now) {
    final DateTime? last = _lastSentAt[channel];
    return last == null || now.difference(last) >= intervalOf(channel);
  }

  /// Records that [channel] has carried a fix, and says so.
  ///
  /// Called where the call is made, not where it answers. Charging only a send that landed meant a
  /// carrier that was refusing — a non-200 from `ride/track`, a socket that took the trigger and
  /// did nothing — was retried on the next GPS frame instead of on its interval, so a channel held
  /// to ten seconds was called every second and a half for as long as it kept failing. The
  /// interval exists to limit how often the driver's phone asks, which a failed ask costs just as
  /// much as a successful one.
  ///
  /// The distance gate is the other half of this and still waits for an answer: what the server
  /// knows of where the driver is must not move because of a call it never received.
  ///
  /// One line per send, naming the carrier, the interval it is held to and the gap actually
  /// achieved. "Is it even sending?" has cost several afternoons on this feature, and the answer
  /// was never in the log: the channel was chosen in one file and the rate limited in another.
  void commit(RideLocationChannel channel, DateTime now) {
    final DateTime? last = _lastSentAt[channel];
    _lastSentAt[channel] = now;

    debugPrint('[location] sent on ${channel.name}'
        ' | every ${intervalOf(channel).inSeconds}s'
        '${last == null ? ' | first of this ride' : ' | ${now.difference(last).inMilliseconds} ms since last'}');
  }

  /// Forgets every interval, so the next fix goes out whichever channel it is on. For the start and
  /// the end of a ride: the first report of a new ride is the one nobody should have to wait for.
  void reset() => _lastSentAt.clear();

  /// When a fix last reached the server on any carrier.
  ///
  /// Asked by the delay meter: the server validates an arrival against the driver's own last
  /// tracked position, so a second attempt can only answer differently once a newer position has
  /// landed. Without this the meter has no way to tell a retry worth making from a wasted one.
  DateTime? get lastPositionSentAt {
    DateTime? latest;
    for(final DateTime sentAt in _lastSentAt.values) {
      if(latest == null || sentAt.isAfter(latest)) latest = sentAt;
    }
    return latest;
  }

  /// The shortest gap between two sends on [channel].
  Duration intervalOf(RideLocationChannel channel) {
    switch(channel) {
      case RideLocationChannel.pusher:
        return AppConstants.pusherLocationInterval;
      case RideLocationChannel.track:
        return AppConstants.ridePingInterval;
      case RideLocationChannel.recordLocation:
        return ActiveRideRegistry.instance.hasLiveRide
            ? AppConstants.locationRecordRideInterval : AppConstants.locationRecordInterval;
    }
  }
}

// SUMMARY
// The one place that decides where a fix of the driver's position goes — pusher, the ride's `track`
// endpoint, or `record-location` — and the shortest gap allowed on each. Reads the pusher flag from
// the config on every fix and the ride from `ActiveRideRegistry`, so neither a late config nor an
// open screen can change what the app reports.
