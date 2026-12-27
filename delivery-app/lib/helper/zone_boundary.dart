import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sixam_mart_delivery/util/app_constants.dart';

@immutable
class ZoneBoundary {
  final String zoneId;

  final List<double> latitudes;
  final List<double> longitudes;

  const ZoneBoundary({required this.zoneId, required this.latitudes, required this.longitudes});

  bool contains(double latitude, double longitude) {
    return _castRay(latitude, longitude)
        || _castRay(latitude, longitude - 360)
        || _castRay(latitude, longitude + 360);
  }

  bool _castRay(double latitude, double longitude) {
    bool inside = false;

    for(int i = 0, j = latitudes.length - 1; i < latitudes.length; j = i++) {
      final double lati = latitudes[i], lngi = longitudes[i];
      final double latj = latitudes[j], lngj = longitudes[j];

      if((lngi > longitude) != (lngj > longitude)
          && latitude < (latj - lati) * (longitude - lngi) / (lngj - lngi) + lati) {
        inside = !inside;
      }
    }
    return inside;
  }

  static ZoneBoundary? read(SharedPreferences prefs) {
    try {
      final String? stored = prefs.getString(AppConstants.cacheZoneBoundary);
      if(stored == null || stored.isEmpty) return null;

      final dynamic json = jsonDecode(stored);
      if(json is! Map || json['zone_id'] is! String) return null;

      if(json['zone_id'] != prefs.getString(AppConstants.cacheZoneId)) return null;

      final List<double>? latitudes = _doublesOf(json['lat']);
      final List<double>? longitudes = _doublesOf(json['lng']);
      if(latitudes == null || longitudes == null
          || latitudes.length != longitudes.length || latitudes.length < 3) {
        return null;
      }

      return ZoneBoundary(
        zoneId: json['zone_id'] as String, latitudes: latitudes, longitudes: longitudes,
      );
    } catch(e) {
      debugPrint('zone boundary not read: $e');
      return null;
    }
  }

  Future<void> write(SharedPreferences prefs) async {
    try {
      await prefs.setString(AppConstants.cacheZoneBoundary, jsonEncode({
        'zone_id': zoneId, 'lat': latitudes, 'lng': longitudes,
      }));
    } catch(e) {
      debugPrint('zone boundary not written: $e');
    }
  }

  static Future<void> clear(SharedPreferences prefs) async {
    try {
      await prefs.remove(AppConstants.cacheZoneBoundary);
    } catch(e) {
      debugPrint('zone boundary not cleared: $e');
    }
  }

  static ZoneBoundary? fromZonePayload(
    String zoneId,
    dynamic content, {
    required double atLatitude,
    required double atLongitude,
  }) {
    if(content is! Map) return null;

    final List<List<double>>? ring = _ringOf(content['coordinates'])
        ?? _namedRingOf(content['formated_coordinates']);
    if(ring == null) {
      // Without a polygon every report asks get-zone-id again. The backend has to send one.
      debugPrint('[zone] no readable polygon in the get-zone-id answer for zone $zoneId'
          ' — not cached, so the next report asks again');
      return null;
    }

    final List<double> latitudes = <double>[];
    final List<double> longitudes = <double>[];
    for(final List<double> point in ring) {
      latitudes.add(point[0]);
      longitudes.add(point[1]);
    }
    _unwrap(longitudes);

    final ZoneBoundary boundary = ZoneBoundary(
      zoneId: zoneId, latitudes: latitudes, longitudes: longitudes,
    );

    if(!boundary.contains(atLatitude, atLongitude)) {
      debugPrint('[zone] boundary for zone $zoneId does not contain the position it was answered'
          ' for — read as the wrong shape, so it is not kept');
      return null;
    }

    debugPrint('[zone] boundary cached for zone $zoneId (${ring.length} points)'
        ' — get-zone-id is now asked only on leaving it');
    return boundary;
  }

  static void _unwrap(List<double> longitudes) {
    for(int i = 1; i < longitudes.length; i++) {
      final double previous = longitudes[i - 1];
      while(longitudes[i] - previous > 180) {
        longitudes[i] -= 360;
      }
      while(longitudes[i] - previous < -180) {
        longitudes[i] += 360;
      }
    }
  }

  static List<List<double>>? _ringOf(dynamic raw) {
    dynamic value = raw;

    if(value is Map) {
      final String? type = value['type']?.toString();
      if(type != null && type.toLowerCase() != 'polygon') {
        debugPrint('[zone] geometry is a $type, which this cannot read exactly — not cached');
        return null;
      }
      value = value['coordinates'];
    }
    if(value is! List || value.isEmpty) return null;

    if(value.first is List && (value.first as List).isNotEmpty && (value.first as List).first is List) {
      if(value.length > 1) {
        debugPrint('[zone] polygon has ${value.length} rings, so it has holes — not cached');
        return null;
      }
      value = value.first;
    }
    if(value is! List) return null;

    final List<List<double>> ring = <List<double>>[];
    for(final dynamic point in value) {
      if(point is! List || point.length < 2) return null;

      final double? longitude = _asDouble(point[0]);
      final double? latitude = _asDouble(point[1]);
      if(latitude == null || longitude == null || latitude.abs() > 90) return null;

      ring.add(<double>[latitude, longitude]);
    }
    return ring.length < 3 ? null : ring;
  }

  static List<List<double>>? _namedRingOf(dynamic raw) {
    if(raw is! List || raw.isEmpty) return null;

    final List<List<double>> ring = <List<double>>[];
    for(final dynamic point in raw) {
      if(point is! Map) return null;

      final double? latitude = _asDouble(point['lat'] ?? point['latitude']);
      final double? longitude = _asDouble(point['lng'] ?? point['lon'] ?? point['longitude']);
      if(latitude == null || longitude == null || latitude.abs() > 90) return null;

      ring.add(<double>[latitude, longitude]);
    }
    return ring.length < 3 ? null : ring;
  }

  static List<double>? _doublesOf(dynamic raw) {
    if(raw is! List) return null;

    final List<double> values = <double>[];
    for(final dynamic value in raw) {
      final double? parsed = _asDouble(value);
      if(parsed == null) return null;
      values.add(parsed);
    }
    return values;
  }

  static double? _asDouble(dynamic value) =>
      value == null ? null : double.tryParse(value.toString());
}

