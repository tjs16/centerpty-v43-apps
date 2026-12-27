import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:sixam_mart_delivery/helper/location_point_buffer.dart';

Position fixAt(double lat, int ms, {double accuracy = 5, double speed = 8}) => Position(
  latitude: lat, longitude: 90.0, timestamp: DateTime.fromMillisecondsSinceEpoch(ms),
  accuracy: accuracy, altitude: 0, altitudeAccuracy: 0, heading: 0, headingAccuracy: 0,
  speed: speed, speedAccuracy: 0,
);

void main() {
  setUp(() => LocationPointBuffer.instance.clear());

  test('keeps every fix, oldest first, with the device time', () {
    LocationPointBuffer.instance.add(fixAt(23.1, 1000));
    LocationPointBuffer.instance.add(fixAt(23.2, 2500));

    final taken = LocationPointBuffer.instance.take(cap: 100);

    expect(taken.map((p) => p['latitude']), [23.1, 23.2]);
    expect(taken.map((p) => p['device_time_ms']), [1000, 2500]);
    expect(taken.first['accuracy_m'], 5);
  });

  test('the same fix reaching it twice is held once', () {
    final fix = fixAt(23.1, 1000);
    LocationPointBuffer.instance.add(fix);
    LocationPointBuffer.instance.add(fix);

    expect(LocationPointBuffer.instance.take(cap: 100), hasLength(1));
  });

  test('take empties the buffer', () {
    LocationPointBuffer.instance.add(fixAt(23.1, 1000));

    expect(LocationPointBuffer.instance.take(cap: 100), hasLength(1));
    expect(LocationPointBuffer.instance.take(cap: 100), isEmpty);
  });

  test('drops the oldest beyond the cap, never the newest', () {
    for(int i = 0; i < 5; i++) {
      LocationPointBuffer.instance.add(fixAt(23.0 + i, 1000 + i));
    }

    final taken = LocationPointBuffer.instance.take(cap: 2);

    expect(taken.map((p) => p['latitude']), [23.0 + 3, 23.0 + 4]);
  });

  test('a sentinel reading is sent as null rather than as zero', () {
    LocationPointBuffer.instance.add(fixAt(23.1, 1000, accuracy: 0, speed: 0));

    final point = LocationPointBuffer.instance.take(cap: 100).single;

    expect(point['accuracy_m'], isNull);
    expect(point['speed_mps'], isNull);
  });

}
