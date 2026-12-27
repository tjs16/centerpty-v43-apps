import 'package:flutter/foundation.dart';
import 'package:sixam_mart_delivery/helper/ride_billing_snapshot.dart';
import 'package:sixam_mart_delivery/util/app_constants.dart';

/// The ride the driver is on, as everything that reports a position needs to know it.
///
/// Deliberately not the ride payload. `RideController.tripDetail` is what the screens draw, so it
/// is rewritten by every details read — open a finished ride from history and the live one is gone
/// from it. Tracking that followed that field stopped with it, and the customer's map froze. This
/// type is written only by the ride's own lifecycle, so a screen cannot take the ride away from the
/// trackers.
///
/// Immutable: a change is a new value, which is what lets a listener tell one ride from the next.
@immutable
class ActiveRide {
  /// The journey. On a shared ride this is the pairing the legs hang off; on a regular ride it is
  /// the ride itself.
  final String journeyId;

  /// Every leg this journey is still carrying or still driving to, with its status and pickup.
  /// [RideBillingLeg] is reused rather than copied — the background isolate already reads legs in
  /// that shape, and two shapes for one thing is how the two sides drift apart.
  final List<RideBillingLeg> legs;

  final bool isShared;

  const ActiveRide({required this.journeyId, required this.legs, this.isShared = false});

  /// The leg the idle minutes are sent with: any leg being carried identifies the journey, and on
  /// a shared ride the server adds the minutes to everyone aboard.
  String? get ongoingLegId {
    for(final RideBillingLeg leg in legs) {
      if(leg.status == AppConstants.ongoing) return leg.id;
    }
    return null;
  }

  /// Whether this journey is still being driven at all. A journey whose every leg has ended is not
  /// an active ride, whatever is still on screen.
  bool get isLive => legs.any((RideBillingLeg leg) =>
      leg.status == AppConstants.accepted
      || leg.status == AppConstants.outForPickup
      || leg.status == AppConstants.ongoing);

  /// The same ride in the shape the background isolate reads. `isShared` is left behind because
  /// neither meter branches on it — the legs say everything the isolate decides from.
  RideBillingSnapshot toSnapshot() => RideBillingSnapshot(journeyId: journeyId, legs: legs);

  @override
  bool operator ==(Object other) {
    if(other is! ActiveRide) return false;

    return other.journeyId == journeyId
        && other.isShared == isShared
        && other.legs.length == legs.length
        && _legsMatch(other.legs);
  }

  bool _legsMatch(List<RideBillingLeg> others) {
    for(int index = 0; index < legs.length; index++) {
      final RideBillingLeg mine = legs[index];
      final RideBillingLeg theirs = others[index];
      if(mine.id != theirs.id || mine.status != theirs.status
          || mine.pickupLatitude != theirs.pickupLatitude
          || mine.pickupLongitude != theirs.pickupLongitude) {
        return false;
      }
    }
    return true;
  }

  @override
  int get hashCode => Object.hash(journeyId, isShared, Object.hashAll(
    legs.map((RideBillingLeg leg) => '${leg.id}:${leg.status}'),
  ));

  @override
  String toString() => 'ActiveRide($journeyId, shared: $isShared, '
      'legs: ${legs.map((RideBillingLeg leg) => '${leg.id}=${leg.status}').join(', ')})';
}

// SUMMARY
// The ride being driven — journey id, its live legs with status and pickup, and whether it is
// shared — as an immutable value written only by the ride's lifecycle. Answers which leg `track`
// should name, whether the journey is live at all, and converts to the snapshot shape the
// background isolate reads. Exists so that reporting a position never depends on
// `RideController.tripDetail`, which any screen can replace.
