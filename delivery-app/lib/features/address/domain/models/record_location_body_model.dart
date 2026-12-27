import 'package:geolocator/geolocator.dart';

class RecordLocationBodyModel {
  String? token;
  double? longitude;
  double? latitude;
  String? location;
  String? zoneId;

  /// The direction the driver is facing, so the marker on the customer's map can be turned to match
  /// instead of always pointing north. Null where the device did not report it — an unreported
  /// heading arrives as `0.0`, which is also a valid reading, so `hasHeading` is what tells the two
  /// apart.
  double? driverHeading;

  /// Every fix taken since the last send, oldest first, with [latitude]/[longitude] above as the
  /// newest of them. Left out of the payload when empty, so the request stays the one the server
  /// has always had.
  ///
  /// TODO: the field names match the backend's documented format, but no `record-location-data` or
  /// socket call has been checked against the live server. Verify one of each before relying on it.
  List<Map<String, dynamic>>? points;

  /// Identifies this send, so the server can order calls and compare one against what the last one
  /// stored. Per call, not per point — the point's own time is `device_time_ms`.
  int? sequence;

  RecordLocationBodyModel({this.token, this.longitude, this.latitude, this.location, this.zoneId,
    this.driverHeading, this.points, this.sequence});

  RecordLocationBodyModel.fromPosition(Position position, {this.location, this.zoneId, this.token}) {
    latitude = position.latitude;
    longitude = position.longitude;
    driverHeading = position.hasHeading ? position.heading : null;
  }

  RecordLocationBodyModel.fromJson(Map<String, dynamic> json) {
    token = json['token'];
    longitude = json['longitude']?.toDouble();
    latitude = json['latitude']?.toDouble();
    location = json['location'];
    zoneId = json['zone_id'];
    driverHeading = json['driver_heading']?.toDouble();
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['token'] = token;
    data['longitude'] = longitude;
    data['latitude'] = latitude;
    data['location'] = location;
    data['zone_id'] = zoneId;
    data['driver_heading'] = driverHeading;
    if(points != null && points!.isNotEmpty) {
      data['points'] = points;
      data['sequence'] = sequence;
    }
    return data;
  }

  /// The websocket form, which is what `client-location-update` carries.
  ///
  /// `latitude` and `longitude` stay strings because that is what the listener has always been sent
  /// and is parsing. `driver_heading` is left out: the socket handler does not read it, and the
  /// heading the customer's map turns by comes from the route on the `track` side.
  ///
  /// `zone_id` goes on every event. The dispatch query filters on it, so a row written without one
  /// can never match whatever its coordinates.
  Map<String, dynamic> toWebSocketJson() {
    return <String, dynamic>{
      'token': token,
      'latitude': (latitude ?? 0.0).toString(),
      'longitude': (longitude ?? 0.0).toString(),
      'location': location ?? '',
      'zone_id': zoneId,
      if(points != null && points!.isNotEmpty) 'points': points,
      if(points != null && points!.isNotEmpty) 'sequence': sequence,
    };
  }
}
