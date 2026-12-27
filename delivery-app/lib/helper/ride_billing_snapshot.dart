import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sixam_mart_delivery/util/app_constants.dart';

/// The shape of the ride being driven, written where both isolates can read it.
///
/// Idle and delay are decided from two things: the driver's position, and which leg of the ride is
/// at which status with its pickup where. The app has the second from the ride payload; the
/// background service's isolate has no payload, no `RideController` and no GetX to ask, so the app
/// publishes this much of it to shared preferences and the service reads it back.
///
/// Only what the two trackers need is in here. It is not a cache of the ride.
@immutable
class RideBillingSnapshot {
  /// The journey the legs belong to. A journey change resets whatever stop was being timed, so the
  /// minutes of one ride never land on the next.
  final String journeyId;

  final List<RideBillingLeg> legs;

  const RideBillingSnapshot({required this.journeyId, required this.legs});

  /// The leg the idle minutes are sent with: any leg being carried identifies the journey, and on a
  /// shared ride the server adds the minutes to everyone aboard.
  String? get ongoingLegId {
    for(final RideBillingLeg leg in legs) {
      if(leg.status == AppConstants.ongoing) return leg.id;
    }
    return null;
  }

  /// The leg being driven: the passenger aboard, else the next one to be collected. What the
  /// background service pings `track` with.
  String? get drivenLegId {
    final String? ongoing = ongoingLegId;
    if(ongoing != null) return ongoing;

    for(final RideBillingLeg leg in legs) {
      if(leg.status == AppConstants.accepted || leg.status == AppConstants.outForPickup) return leg.id;
    }
    return null;
  }

  /// The legs whose pickup the car is standing at — those still waiting for their passenger and
  /// within the arrival radius.
  ///
  /// Two answers at once: the legs whose arrival is worth reporting, and the reason idle counting
  /// pauses, since a wait at a gate is that passenger's delay and not idle for anyone aboard.
  List<RideBillingLeg> pickupWaitsAt(double latitude, double longitude) {
    return legs.where((RideBillingLeg leg) {
      // `out_for_pickup` is the same wait as `accepted` (D-08).
      final bool headingToPickup = leg.status == AppConstants.accepted || leg.status == AppConstants.outForPickup;
      if(!headingToPickup || leg.pickupLatitude == null || leg.pickupLongitude == null) {
        return false;
      }
      final double meters = Geolocator.distanceBetween(
        latitude, longitude, leg.pickupLatitude!, leg.pickupLongitude!,
      );
      return meters <= AppConstants.pickupArrivalRadiusMeters;
    }).toList();
  }

  String encode() => jsonEncode({
    'journey_id': journeyId,
    'legs': legs.map((RideBillingLeg leg) => leg.toJson()).toList(),
  });

  static RideBillingSnapshot? decode(String? stored) {
    if(stored == null || stored.isEmpty) return null;

    try {
      final dynamic json = jsonDecode(stored);
      if(json is! Map || json['journey_id'] is! String) return null;

      return RideBillingSnapshot(
        journeyId: json['journey_id'],
        legs: (json['legs'] as List? ?? [])
            .map((dynamic leg) => RideBillingLeg.fromJson(leg))
            .whereType<RideBillingLeg>().toList(),
      );
    } catch(e) {
      debugPrint('ride billing snapshot unreadable: $e');
      return null;
    }
  }

  /// What is published right now, or null when no ride is being driven.
  static RideBillingSnapshot? read(SharedPreferences prefs) {
    return decode(prefs.getString(AppConstants.rideBillingSnapshot));
  }

  static Future<void> clear(SharedPreferences prefs) async {
    await prefs.remove(AppConstants.rideBillingSnapshot);
  }

  Future<void> publish(SharedPreferences prefs) async {
    await prefs.setString(AppConstants.rideBillingSnapshot, encode());
  }
}

@immutable
class RideBillingLeg {
  final String id;
  final String status;

  /// Null on a leg whose pickup the payload did not carry. Such a leg is skipped rather than
  /// measured against a point of 0, 0.
  final double? pickupLatitude;
  final double? pickupLongitude;

  const RideBillingLeg({required this.id, required this.status, this.pickupLatitude, this.pickupLongitude});

  Map<String, dynamic> toJson() => {
    'id': id,
    'status': status,
    'pickup_latitude': pickupLatitude,
    'pickup_longitude': pickupLongitude,
  };

  static RideBillingLeg? fromJson(dynamic json) {
    if(json is! Map || json['id'] is! String) return null;

    return RideBillingLeg(
      id: json['id'],
      status: json['status'] is String ? json['status'] : '',
      pickupLatitude: (json['pickup_latitude'] as num?)?.toDouble(),
      pickupLongitude: (json['pickup_longitude'] as num?)?.toDouble(),
    );
  }
}

// SUMMARY
// The ride's legs — id, status and pickup point — in shared preferences, so the background
// service's isolate can decide idle and delay, and which leg to ping `track` for, without the ride
// payload the app reads them from.
// Written by `RideController` whenever the ride in memory changes, read by
// `RideLocationTaskHandler` on every tick, and cleared when no ride is being driven.
