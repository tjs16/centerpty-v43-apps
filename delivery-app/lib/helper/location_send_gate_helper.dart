import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:sixam_mart_delivery/util/app_constants.dart';

class LocationSendGate {
  Position? _anchor;
  int _stationarySends = 0;
  bool _quietLogged = false;

  /// When a fix last reached the server, or when this gate was last reset — what the accuracy
  /// standard's grace period is measured from, so a run that starts under cover is not held to it
  /// forever before anything has been sent at all.
  DateTime _quietSince = DateTime.now();

  /// Whether [position] is worth a call.
  ///
  /// Read-only on purpose. The anchor is what "how far has the driver moved since we last told the
  /// server" is measured from, so moving it here would mean a report that was dropped or failed
  /// still consumed the movement that earned it — the driver moves, nothing arrives, and the next
  /// fix is measured against a position the server never saw. Call [commit] once the fix has
  /// actually been delivered.
  bool accept(Position position) {
    if(!_accurateEnough(position)) {
      return false;
    }
    if(_movedFrom(position)) {
      return true;
    }
    final bool allowed = _stationarySends < AppConstants.locationRecordStationarySends;
    if(kDebugMode && !allowed && !_quietLogged) {
      _quietLogged = true;
      debugPrint('[delay-debug] [location] gate QUIET | $_stationarySends/${AppConstants.locationRecordStationarySends} '
          'stationary sends used, nothing goes out on this carrier until the car moves '
          '${AppConstants.locationRecordMinDistance.toStringAsFixed(0)} m');
    }
    return allowed;
  }

  /// Whether the device is sure enough of [position] for it to stand as the driver's position.
  ///
  /// The one standard, applied before the distance rule rather than per carrier: a coarse fix that
  /// lands 300 m away is read by the server as the driver having moved 300 m, which is where
  /// `impossible_speed` rejections, a marker that teleports and a mispriced trip all come from.
  ///
  /// A non-positive accuracy is let through: it means the platform reported none, which is not the
  /// same as a bad fix, and dropping those would silence every device that leaves the field empty.
  ///
  /// Poor accuracy can also last minutes — a covered rank, a basement pickup — and a frozen
  /// customer map reads as a driver gone offline. So after
  /// [AppConstants.locationAccuracyGraceInterval] of silence the standard widens by
  /// [AppConstants.locationAccuracyGraceSlackMeters]. It widens rather than lifts, deliberately:
  /// past that ceiling the gate stays quiet however long the silence runs, because a position
  /// hundreds of metres out is not a worse picture of the driver, it is a different driver — a
  /// false arrival, an idle stop that never happened, a trip priced off a street they never drove.
  bool _accurateEnough(Position position) {
    final double accuracy = position.accuracy;
    if(accuracy <= 0 || accuracy <= AppConstants.locationMaxFixAccuracyMeters) return true;

    final double graceCeiling = AppConstants.locationMaxFixAccuracyMeters
        + AppConstants.locationAccuracyGraceSlackMeters;
    final bool beyondGrace = accuracy > graceCeiling;

    final Duration quiet = DateTime.now().difference(_quietSince);
    final bool graced = !beyondGrace && quiet >= AppConstants.locationAccuracyGraceInterval;

    if(kDebugMode) {
      debugPrint('[location] ${graced ? 'PASSED a poor fix' : 'DROPPED'}'
          ' | acc ${accuracy.toStringAsFixed(0)} m'
          ' vs ${AppConstants.locationMaxFixAccuracyMeters.toStringAsFixed(0)} m standard'
          ' | ${quiet.inSeconds}s of silence'
          '${graced ? ' — better than none'
              : beyondGrace
                  ? ' — past the ${graceCeiling.toStringAsFixed(0)} m ceiling, staying quiet'
                  : ' — grace not due yet'}');
    }
    return graced;
  }

  /// Records that [position] reached the server.
  ///
  /// A fix that moved becomes the new anchor and re-arms the stationary allowance in full, so every
  /// time the driver moves they get another [AppConstants.locationRecordStationarySends] reports
  /// from wherever they came to rest.
  void commit(Position position) {
    final bool moved = _movedFrom(position);
    _quietSince = DateTime.now();

    if(kDebugMode){
      debugPrint('[location] ${moved ? 'MOVED' : 'STILL'}'
          ' | ${_metresFromAnchor(position)?.toStringAsFixed(1) ?? '-'} m from anchor'
          ' | acc ${position.accuracy.toStringAsFixed(0)} m'
          ' | stationary sends ${moved ? 0 : _stationarySends + 1}'
          '/${AppConstants.locationRecordStationarySends}');
    }

    if(moved) {
      _anchor = position;
      _stationarySends = 0;
      _quietLogged = false;
      return;
    }
    _stationarySends++;
  }

  // The anchor only follows a fix that moved, so a driver creeping forward a metre at a time still
  // reports once their drift adds up past the distance.
  bool _movedFrom(Position position) {
    final double? metres = _metresFromAnchor(position);
    return metres == null || metres >= AppConstants.locationRecordMinDistance;
  }

  /// Null until there is an anchor to measure from — the first fix of a run has nothing behind it.
  double? _metresFromAnchor(Position position) {
    final Position? anchor = _anchor;
    if(anchor == null) return null;

    return Geolocator.distanceBetween(
      anchor.latitude, anchor.longitude, position.latitude, position.longitude,
    );
  }

  void reset() {
    _anchor = null;
    _stationarySends = 0;
    _quietLogged = false;
    _quietSince = DateTime.now();
  }
}

// SUMMARY
// Decides whether a position is worth sending to the server. Holds every fix to one accuracy
// standard first, then passes anything that moved at least the recording distance from the last
// *delivered* fix, and while the driver stays put passes a fixed number of reports before going
// quiet until they move again. Deciding and recording are two calls, so a send that never lands
// does not count against the next one.
