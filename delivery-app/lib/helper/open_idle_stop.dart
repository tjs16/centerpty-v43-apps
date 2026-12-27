import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sixam_mart_delivery/util/app_constants.dart';

/// The idle stop being timed, where both meters can see it.
///
/// Idle is measured as elapsed stillness, so the one thing that must not be lost at a handover is
/// *when* the car stopped. The app meters while it is alive; the background service's isolate takes
/// over once the app is gone. Each writes this as the stop moves and reads it when it takes the
/// ride on, so one stop stays one stop across backgrounding, a handover and a kill.
@immutable
class OpenIdleStop {
  /// The journey the stop belongs to, so another ride's stop is never continued as this one's.
  final String journeyId;

  final double latitude;
  final double longitude;

  /// When the car came to rest. The whole of idle is measured from here.
  final DateTime since;

  const OpenIdleStop({
    required this.journeyId,
    required this.latitude,
    required this.longitude,
    required this.since,
  });

  /// The stop to continue from a fix at [latitude], [longitude], or null when there is none.
  ///
  /// Continued only from where it was being timed. Whoever reads this starts its tracker at the
  /// current fix with the saved `since`, so a stop that began elsewhere — a wait at a pickup, a
  /// stop before the app was killed — would otherwise be carried to wherever the car is now and
  /// billed whole as idle.
  static OpenIdleStop? read(SharedPreferences prefs, String journeyId, {required double latitude, required double longitude}) {
    final String? stored = prefs.getString(AppConstants.rideOpenIdleStop);
    if(stored == null || stored.isEmpty) return null;

    try {
      final dynamic json = jsonDecode(stored);
      if(json is! Map || json['journey_id'] != journeyId) return null;

      final DateTime? since = DateTime.tryParse('${json['since']}');
      final double? stopLatitude = (json['latitude'] as num?)?.toDouble();
      final double? stopLongitude = (json['longitude'] as num?)?.toDouble();
      if(since == null || stopLatitude == null || stopLongitude == null) return null;

      /// A stop older than this is not a stop, it is a handover that never happened — the process
      /// died without clearing it and the car has been somewhere else since. Continuing it would
      /// bill the time the app was not running.
      if(DateTime.now().difference(since) > AppConstants.openIdleStopMaxAge) return null;

      // The same radius the tracker holds a stop to: farther than this, the car has moved and the
      // saved stop is over, not one to continue.
      final double moved = Geolocator.distanceBetween(stopLatitude, stopLongitude, latitude, longitude);
      if(moved > AppConstants.idleStopRadiusMeters) {
        debugPrint('open idle stop not continued: ${moved.toStringAsFixed(0)} m from where it began');
        return null;
      }

      return OpenIdleStop(
        journeyId: journeyId, latitude: stopLatitude, longitude: stopLongitude, since: since,
      );
    } catch(e) {
      debugPrint('open idle stop unreadable: $e');
      return null;
    }
  }

  static Future<void> write(SharedPreferences prefs, OpenIdleStop stop) {
    return prefs.setString(AppConstants.rideOpenIdleStop, jsonEncode({
      'journey_id': stop.journeyId,
      'latitude': stop.latitude,
      'longitude': stop.longitude,
      'since': stop.since.toIso8601String(),
    }));
  }

  /// Checked first because both meters clear on every fix at a pickup, and a remove is a disk write
  /// even when there is nothing to remove.
  static Future<void> clear(SharedPreferences prefs) async {
    if(!prefs.containsKey(AppConstants.rideOpenIdleStop)) return;
    await prefs.remove(AppConstants.rideOpenIdleStop);
  }
}

// SUMMARY
// The idle stop in progress — journey, where the car stopped and when — in shared preferences, so
// the app meter and the background service's meter hand one stop between them instead of each
// starting a new one. Refuses a stop older than `openIdleStopMaxAge`, which is a stop nobody
// closed rather than one to continue, and one farther than `idleStopRadiusMeters` from the current
// fix, which is a stop the car has already left.
