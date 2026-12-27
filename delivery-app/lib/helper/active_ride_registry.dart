import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sixam_mart_delivery/helper/active_ride.dart';
import 'package:sixam_mart_delivery/helper/ride_billing_snapshot.dart';

/// The one answer to "is a ride being driven, and which".
///
/// Everything that reports a position or bills a minute reads it from here, and only the ride's own
/// lifecycle writes it — accepting, a status change, a socket ride event, the cold-start resume,
/// completing, cancelling. A details read is not a lifecycle event, which is the whole point: the
/// screens can show whatever ride they like without the trackers losing the one being driven.
///
/// Publishes to shared preferences on every write, through [RideBillingSnapshot] — the shape the
/// background isolate already reads. One contract, written in one place, so the isolate and the app
/// cannot hold different ideas of the same ride.
class ActiveRideRegistry {
  ActiveRideRegistry._();

  static final ActiveRideRegistry instance = ActiveRideRegistry._();

  ActiveRide? _ride;

  /// The ride being driven, or null between rides.
  ActiveRide? get ride => _ride;

  String? get journeyId => _ride?.journeyId;

  bool get hasLiveRide => _ride?.isLive ?? false;

  /// The legs of the ride being driven, each with its status and pickup point. Empty between rides.
  List<RideBillingLeg> get legs => _ride?.legs ?? const [];

  /// The leg a passenger is being carried on, if any.
  String? get ongoingLegId => _ride?.ongoingLegId;

  /// Records the ride being driven.
  ///
  /// A ride whose every leg has ended is not one, so it clears instead — a caller handing over the
  /// ride it has just completed does not have to remember which of the two methods to call.
  void set(ActiveRide ride) {
    if(!ride.isLive) {
      clear();
      return;
    }

    if(_ride == ride) return;

    _ride = ride;
    _publish();
  }

  void clear() {
    if(_ride == null) return;

    _ride = null;
    _publish();
  }

  /// Mirrors the current value where the background isolate can read it.
  ///
  /// Failure is logged rather than thrown: the write that matters is the one in memory, and a ride
  /// the isolate cannot read is a ride it declines to bill — not a ride the app stops driving.
  Future<void> _publish() async {
    try {
      final SharedPreferences prefs = Get.find<SharedPreferences>();
      final ActiveRide? ride = _ride;

      if(ride == null) {
        await RideBillingSnapshot.clear(prefs);
        return;
      }
      await ride.toSnapshot().publish(prefs);
    } catch(e) {
      debugPrint('active ride not published: $e');
    }
  }

  /// Drops whatever is in memory and whatever a previous process left published.
  ///
  /// [clear] is about a ride that has ended under an app that was holding it. This is about a
  /// launch finding a snapshot it has no ride for at all — nothing in memory to compare it with,
  /// so the early return in [clear] would leave it where it is.
  Future<void> clearPublished() async {
    _ride = null;
    await _publish();
  }
}

// SUMMARY
// Singleton holding the ride being driven as an `ActiveRide`, written only by the ride's lifecycle
// and read by everything that reports a position or bills a minute. Mirrors each write to shared preferences in the `RideBillingSnapshot` shape the background
// isolate reads. Replaces `RideController.tripDetail` as the trackers' source of truth, which any
// screen could previously overwrite.
