import 'package:geolocator/geolocator.dart';
import 'package:sixam_mart_delivery/util/app_constants.dart';

/// Every fix taken since the last send, so one call carries the path the driver actually drove.
///
/// The app reads the GPS far faster than it reports — a fix every second and a half, a send every
/// four to ten seconds — and until now the fixes in between were simply dropped. The customer's map
/// then had one position per interval to work with and the vehicle jumped between them. Buffered,
/// the same number of calls carries every point, and the customer's app animates along them.
///
/// One buffer, not one per carrier: [RideLocationDispatcher] puts each fix on exactly one channel,
/// so there is never a second carrier holding points of its own to go stale.
///
/// TODO: the shape here is the one agreed in `driver-gps-list-backend-reply-2.md` and the user app
/// has been seen reading real `points` off `get-routes`, but nothing has confirmed the server
/// accepting a list on the way *in*. Check a `ride/track` and a `record-location-data` call against
/// the server before relying on it.
class LocationPointBuffer {
  LocationPointBuffer._();

  static final LocationPointBuffer instance = LocationPointBuffer._();

  final List<Map<String, dynamic>> _points = [];

  /// Adds a fix that has passed the send gate, whether or not it is the one that gets sent.
  void add(Position fix) {
    final int timeMs = fix.timestamp.millisecondsSinceEpoch;
    /// One fix can reach here twice: off screen with `track` as the carrier, [_onRideFix] reports
    /// the same position to `record-location` as well, and a status `track` has refused sends it
    /// on from there too. Same point, same collection time — so it is the same point.
    if(_points.isNotEmpty && _points.last['device_time_ms'] == timeMs) return;

    _points.add(<String, dynamic>{
      'latitude': fix.latitude,
      'longitude': fix.longitude,
      'speed_mps': _reading(fix.speed),
      'heading': fix.hasHeading ? _reading(fix.heading) : null,
      'accuracy_m': _reading(fix.accuracy),
      // When the device collected it, not when it arrives: a buffered list would otherwise read to
      // the server as having travelled its whole distance in no time at all.
      'device_time_ms': timeMs,
    });

    // Trimmed on the way in rather than on the way out, so a long socket outage cannot grow this
    // without limit while nothing is draining it.
    final int cap = AppConstants.locationPointsCapHttp;
    if(_points.length > cap) {
      _points.removeRange(0, _points.length - cap);
    }
  }

  /// Takes the buffered points, oldest first, for the call about to go out.
  ///
  /// Empties the buffer: a point sent once is the server's business, and a call that fails costs the
  /// points it was carrying. The alternative — holding them until a send is confirmed — means a
  /// driver with no signal accumulates a list that is minutes stale by the time it lands.
  List<Map<String, dynamic>> take({required int cap}) {
    if(_points.isEmpty) return const [];

    if(_points.length > cap) {
      _points.removeRange(0, _points.length - cap);
    }
    final List<Map<String, dynamic>> taken = List.of(_points);
    _points.clear();
    return taken;
  }

  /// Drops what is held, for the start and the end of a ride: points from the last journey are not
  /// part of this one's path.
  void clear() => _points.clear();

  /// `0.0` from a platform with nothing to report is not a reading, and the backend weighs it as
  /// one. Same rule the `track` endpoint's own fields already use.
  static double? _reading(double value) => value <= 0 ? null : value;
}

// SUMMARY
// Holds the fixes taken between two sends so one call can carry them all as `points`, oldest first,
// each with the time the device collected it. Capped on the way in, emptied by the send that
// carries it.
