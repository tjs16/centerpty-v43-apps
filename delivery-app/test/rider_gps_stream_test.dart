import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:sixam_mart_delivery/helper/rider_gps_stream.dart';
import 'package:sixam_mart_delivery/util/app_constants.dart';

class _FakeGps extends GeolocatorPlatform {
  StreamController<Position>? current;
  int opens = 0;
  int closes = 0;
  LocationSettings? settings;
  Position? lastKnown;
  bool failOnOpen = false;

  @override
  Stream<Position> getPositionStream({LocationSettings? locationSettings}) {
    opens++;
    settings = locationSettings;
    if(failOnOpen) throw StateError('unavailable');
    current = StreamController<Position>(onCancel: () => closes++);
    return current!.stream;
  }

  @override
  Future<Position?> getLastKnownPosition({bool forceLocationManager = false}) async => lastKnown;
}

Position _frame(double latitude, {double longitude = 0, double accuracy = 5, DateTime? timestamp}) => Position(
  latitude: latitude, longitude: longitude, timestamp: timestamp ?? DateTime.now(), accuracy: accuracy, altitude: 0,
  altitudeAccuracy: 0, heading: 0, headingAccuracy: 0, speed: 0, speedAccuracy: 0,
);

Future<void> _settle() => Future<void>.delayed(const Duration(milliseconds: 2));

void main() {
  final RiderGpsStream gps = RiderGpsStream.instance;
  late _FakeGps fake;

  setUp(() {
    fake = _FakeGps();
    GeolocatorPlatform.instance = fake;
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
  });

  tearDown(() {
    gps.stop();
    gps.setRideMode(live: false);
    debugDefaultTargetPlatformOverride = null;
  });

  test('an iOS ride cache ages from measurement time and expires while the stream is open', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    gps.setRideMode(live: true);
    gps.start();
    final Position old = _frame(0.1, timestamp: DateTime.now().subtract(
      AppConstants.gpsMaxFixAge - const Duration(milliseconds: 200),
    ));
    fake.current!.add(old);
    await _settle();

    expect(gps.lastPositionIfFresh(maxAge: const Duration(seconds: 1)), isNull);
    expect(gps.lastPositionIfFresh(maxAge: AppConstants.gpsMaxFixAge), same(old));
    expect(await gps.currentPosition(), same(old));

    await Future<void>.delayed(const Duration(milliseconds: 300));
    bool answered = false;
    final Future<Position?> asked = gps.currentPosition()..then((_) => answered = true);
    await _settle();
    expect(answered, isFalse);
    fake.lastKnown = old;
    fake.current!.addError(StateError('unavailable'));
    expect(await asked, isNull);
  });

  test('a coarse last-known fix cannot replace an expired cache', () async {
    fake.lastKnown = _frame(0.2, accuracy: 60);
    final Future<Position?> asked = gps.currentPosition();
    await _settle();
    fake.current!.addError(StateError('unavailable'));
    expect(await asked, isNull);
    expect(fake.closes, 1);
  });

  test('a recent accurate last-known fix is a valid fallback', () async {
    fake.lastKnown = _frame(0.3);
    final Future<Position?> asked = gps.currentPosition();
    await _settle();
    fake.current!.addError(StateError('unavailable'));
    expect(await asked, same(fake.lastKnown));
    expect(fake.closes, 1);
  });

  test('currentPosition waits for a frame newer than the call', () async {
    gps.start();
    fake.current!.add(_frame(1));
    await _settle();
    expect(gps.lastPosition!.latitude, 1);

    bool answered = false;
    final Future<Position?> asked = gps.currentPosition()..then((_) => answered = true);
    await _settle();
    expect(answered, isFalse);

    fake.current!.add(_frame(2));
    expect((await asked)!.latitude, 2);
    expect(gps.lastPosition!.latitude, 2);
  });

  test('a one-off read closes the stream, a started stream stays open', () async {
    final Future<Position?> asked = gps.currentPosition();
    await _settle();
    fake.current!.add(_frame(3));
    await asked;
    await _settle();
    expect(fake.closes, 1);

    gps.start();
    final Future<Position?> again = gps.currentPosition();
    await _settle();
    fake.current!.add(_frame(4));
    await again;
    await _settle();
    expect(fake.closes, 1);
  });

  test('a stream error answers with the last position and start reopens it', () async {
    gps.start();
    fake.current!.add(_frame(5));
    await _settle();

    final Future<Position?> asked = gps.currentPosition();
    await _settle();
    fake.current!.addError(StateError('denied'));
    expect((await asked)!.latitude, 5);

    gps.start();
    expect(fake.opens, 2);
  });

  test('invalid and imprecise fixes stay out of the stream while a read waits for accuracy', () async {
    final Position? previous = gps.lastPosition;
    final List<Position> delivered = [];
    final StreamSubscription<Position> subscription = gps.frames.listen(delivered.add);
    addTearDown(subscription.cancel);
    bool answered = false;
    final Future<Position?> asked = gps.currentPosition()..then((_) => answered = true);
    final DateTime now = DateTime.now();

    for(final Position position in [
      _frame(6, accuracy: 50), _frame(6, accuracy: 60), _frame(6, accuracy: 31),
      _frame(6, accuracy: 0), _frame(6, accuracy: -1), _frame(6, accuracy: double.nan),
      _frame(6, accuracy: double.infinity), _frame(double.nan), _frame(double.infinity),
      _frame(91), _frame(-91), _frame(6, longitude: double.nan),
      _frame(6, longitude: double.infinity), _frame(6, longitude: 181), _frame(6, longitude: -181),
      _frame(6, timestamp: now.subtract(AppConstants.gpsMaxFixAge + const Duration(seconds: 1))),
      _frame(6, timestamp: now.add(const Duration(seconds: 1))),
    ]) {
      fake.current!.add(position);
    }
    await _settle();

    expect(answered, isFalse);
    expect(delivered, isEmpty);
    expect(gps.lastPosition, same(previous));

    final Position accurate = _frame(6, accuracy: 20);
    fake.current!.add(accurate);
    expect(await asked, same(accurate));
    expect(delivered, [accurate]);
    expect(fake.closes, 1);
  });

  test('duplicate and out-of-order timestamps cannot move the cached position backwards', () async {
    gps.start();
    final Position latest = _frame(7);
    fake.current!.add(latest);
    await _settle();

    fake.current!.add(_frame(8, timestamp: latest.timestamp));
    fake.current!.add(_frame(8, timestamp: latest.timestamp.subtract(const Duration(milliseconds: 1))));
    await _settle();
    expect(gps.lastPosition, same(latest));

    final Position stationary = _frame(7);
    fake.current!.add(stationary);
    await _settle();
    expect(gps.lastPosition, same(stationary));
  });

  test('an accurate iOS correction is delivered without waiting for the frame interval', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    final List<Position> delivered = [];
    final StreamSubscription<Position> subscription = gps.frames.listen(delivered.add);
    addTearDown(subscription.cancel);
    gps.start();

    final Position first = _frame(8, accuracy: 20);
    fake.current!.add(first);
    await _settle();
    final Position correction = _frame(8.00001);
    fake.current!.add(correction);
    await _settle();

    expect(delivered, [first, correction]);
    expect(gps.lastPosition, same(correction));
  });

  test('Android requests navigation fixes without historical startup locations', () async {
    gps.start();
    final AndroidSettings settings = fake.settings! as AndroidSettings;
    expect(settings.accuracy, LocationAccuracy.bestForNavigation);
    expect(settings.distanceFilter, 0);
    expect(settings.intervalDuration, AppConstants.gpsFrameInterval);
    expect(settings.foregroundNotificationConfig, isNull);

    gps.setRideMode(live: true, withForegroundNotification: true);
    expect((fake.settings! as AndroidSettings).foregroundNotificationConfig, isNotNull);
    expect(fake.opens, 2);
    expect(fake.closes, 1);
  });

  test('iOS requests navigation accuracy and keeps background updates scoped to a live ride', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    gps.start();
    final AppleSettings resting = fake.settings! as AppleSettings;
    expect(resting.accuracy, LocationAccuracy.bestForNavigation);
    expect(resting.distanceFilter, 0);
    expect(resting.allowBackgroundLocationUpdates, isFalse);

    gps.setRideMode(live: true);
    final AppleSettings live = fake.settings! as AppleSettings;
    expect(live.activityType, ActivityType.automotiveNavigation);
    expect(live.allowBackgroundLocationUpdates, isTrue);
    expect(live.pauseLocationUpdatesAutomatically, isFalse);
    expect(live.showBackgroundLocationIndicator, isTrue);
  });

  test('a synchronous stream failure does not leave a waiter holding GPS open', () async {
    fake.failOnOpen = true;
    await gps.currentPosition();
    fake.failOnOpen = false;
    gps.start();
    gps.stop();
    await _settle();

    expect(fake.opens, 2);
    expect(fake.closes, 1);
  });

  test('concurrent one-off reads share one subscription and close it after both finish', () async {
    final Future<Position?> first = gps.currentPosition();
    final Future<Position?> second = gps.currentPosition();
    await _settle();
    final Position position = _frame(9);
    fake.current!.add(position);

    expect(await first, same(position));
    expect(await second, same(position));
    await _settle();
    expect(fake.opens, 1);
    expect(fake.closes, 1);
  });
}
