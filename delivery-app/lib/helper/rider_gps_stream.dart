import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sixam_mart_delivery/helper/position_extension.dart';
import 'package:sixam_mart_delivery/helper/ride_background_location_service.dart';
import 'package:sixam_mart_delivery/util/app_constants.dart';

/// The one GPS stream and the last position it delivered.
///
/// One instance per isolate: the app has its own and the background service has its own.
class RiderGpsStream {
  RiderGpsStream._();

  static final RiderGpsStream instance = RiderGpsStream._();

  final StreamController<Position> _frames = StreamController<Position>.broadcast();
  StreamSubscription<Position>? _subscription;

  /// Between [start] and [stop]. Without it, [currentPosition] opens the GPS only for its own answer.
  bool _keepOpen = false;
  int _waiters = 0;

  /// Set by [setRideMode]: a live ride runs under settings that keep it fed in the background.
  bool _rideLive = true;
  bool _withForegroundNotification = false;

  Position? _lastPosition;
  DateTime? _lastPositionAt;

  Stream<Position> get frames => _frames.stream;

  /// The latest frame, however old. Null until the first one.
  Position? get lastPosition => _lastPosition;

  /// The latest frame if it is younger than [maxAge], otherwise null. Lets an accept go out at once
  /// with a recent position instead of waiting up to [AppConstants.locationFixTimeout] for a new one (D-16).
  Position? lastPositionIfFresh({Duration maxAge = const Duration(seconds: 20)}) {
    final Position? position = _lastPosition;
    if(position == null) return null;
    final Duration age = DateTime.now().difference(position.timestamp);
    return !age.isNegative && age <= maxAge ? position : null;
  }

  /// Safe to call repeatedly, and it reopens a stream that an error closed.
  void start() {
    _keepOpen = true;
    _open();
  }

  void stop() {
    _keepOpen = false;
    _closeIfUnused();
  }

  /// Switches between the ride's settings and the resting ones, reopening a running subscription
  /// so the change takes effect — settings are only read when the stream is opened.
  ///
  /// [withForegroundNotification] is Android's: the stream raises its own foreground notification,
  /// for when [RideBackgroundLocationService] is not holding the slot. Without one, Android throttles
  /// a backgrounded app to a few fixes an hour.
  void setRideMode({required bool live, bool withForegroundNotification = false}) {
    final bool withNotification = live && withForegroundNotification && _isAndroid;
    if(live == _rideLive && withNotification == _withForegroundNotification) return;

    _rideLive = live;
    _withForegroundNotification = withNotification;

    if(_subscription == null) return;
    _subscription!.cancel();
    _subscription = null;
    // Reopened only for whoever still holds it; nobody left, it stays closed.
    if(_keepOpen || _waiters > 0) _open();
  }

  /// The next accurate frame stored after this call. Falls back only to a recent, accurate fix.
  Future<Position?> currentPosition() async {
    // A standing car may not get another iOS frame, but a stalled stream must still age out.
    final Position? recent = lastPositionIfFresh(maxAge: AppConstants.gpsMaxFixAge);
    if(_isIOS && _rideLive && _subscription != null && recent != null) return recent;

    final DateTime askedAt = DateTime.now();
    _waiters++;
    try {
      _open();
      return await frames.where((_) => _lastPositionAt!.isAfter(askedAt)).timeout(AppConstants.locationFixTimeout).first;
    } catch(e) {
      debugPrint('new gps frame unavailable, checking for a recent accurate position: $e');
      try {
        final Position? cached = lastPositionIfFresh(maxAge: AppConstants.gpsMaxFixAge);
        if(cached != null) return cached;
        final Position? known = await Geolocator.getLastKnownPosition();
        if(known != null) {
          final Position fix = _normalized(known);
          if(_isUsableFix(fix, DateTime.now())) return fix;
        }

        // A standing iOS rider may get no frame at all, so one direct, bounded read is asked for.
        final Position fresh = _normalized(await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(accuracy: LocationAccuracy.bestForNavigation, timeLimit: Duration(seconds: 5)),
        ));
        if(!_isUsableFix(fresh, DateTime.now())) return null;
        _accept(fresh, DateTime.now());
        return fresh;
      } catch(e) {
        return null;
      }
    } finally {
      _waiters--;
      _closeIfUnused();
    }
  }

  void _open() {
    _subscription ??= Geolocator.getPositionStream(locationSettings: _settings).listen(_onFrame, onError: _onError);
  }

  void _closeIfUnused() {
    if(_keepOpen || _waiters > 0) return;
    _subscription?.cancel();
    _subscription = null;
  }

  LocationSettings get _settings {
    if(_isAndroid) {
      return AndroidSettings(
        accuracy: LocationAccuracy.bestForNavigation,
        distanceFilter: 0,
        intervalDuration: AppConstants.gpsFrameInterval,
        foregroundNotificationConfig: _withForegroundNotification ? const ForegroundNotificationConfig(
          notificationTitle: RideBackgroundLocationService.notificationTitle,
          notificationText: RideBackgroundLocationService.notificationText,
          enableWakeLock: true,
        ) : null,
      );
    }

    // Without these iOS turns `allowsBackgroundLocationUpdates` off, and the stream stops the moment
    // the phone is locked, even with the background location mode declared in `Info.plist`.
    if(_isIOS) {
      return AppleSettings(
        accuracy: LocationAccuracy.bestForNavigation,
        distanceFilter: 0,
        activityType: ActivityType.automotiveNavigation,
        allowBackgroundLocationUpdates: _rideLive,
        pauseLocationUpdatesAutomatically: false,
        showBackgroundLocationIndicator: _rideLive,
      );
    }

    return const LocationSettings(accuracy: LocationAccuracy.bestForNavigation, distanceFilter: 0);
  }

  bool get _isAndroid => defaultTargetPlatform == TargetPlatform.android;

  bool get _isIOS => defaultTargetPlatform == TargetPlatform.iOS;

  void gpsLog(Position position){
    debugPrint('---------------> gps fram drop due to less accuracy ${position.toJson()}');
  }

  List tempPositionsList = [];
  /// iOS reports -1 for an unknown heading or heading accuracy; consumers expect 0..360 and >= 0.
  /// The same instance comes back when nothing needs correcting.
  Position _normalized(Position position) {
    final bool headingOk = position.heading.isFinite && position.heading >= 0 && position.heading <= 360;
    final bool headingAccuracyOk = position.headingAccuracy.isFinite && position.headingAccuracy >= 0;
    if(headingOk && headingAccuracyOk) return position;
    return position.copyWith(
      heading: position.heading.isFinite ? position.heading.clamp(0.0, 360.0).toDouble() : 0.0,
      headingAccuracy: headingAccuracyOk ? position.headingAccuracy : 0.0,
    );
  }

  void _onFrame(Position rawPosition) {
    final Position position = _normalized(rawPosition);
    final DateTime now = DateTime.now();
    debugPrint('gps ::-----------------> ${position.toJson()}');

    // Validate before any consumer sees the fix: ride paths and billing also use this stream.
    if(!_isUsableFix(position, now)) {
      gpsLog(position);
      return;
    }
    
    if(kDebugMode){
      tempPositionsList.add('${position.latitude} ${position.longitude}');
      debugPrint(tempPositionsList.toString());
    }

    _accept(position, now);
  }

  void _accept(Position position, DateTime now) {
    if(_lastPosition != null && !position.timestamp.isAfter(_lastPosition!.timestamp)) return;

    _lastPosition = position;
    _lastPositionAt = now;
    _frames.add(position);
  }

  bool _isUsableFix(Position position, DateTime now) {
    if(!position.latitude.isFinite || position.latitude < -90 || position.latitude > 90
        || !position.longitude.isFinite || position.longitude < -180 || position.longitude > 180) {
      return false;
    }
    if(!position.accuracy.isFinite || position.accuracy <= 0
        || position.accuracy > AppConstants.locationMaxFixAccuracyMeters) {
      return false;
    }

    final Duration age = now.difference(position.timestamp);
    return !age.isNegative && age <= AppConstants.gpsMaxFixAge;
  }

  // A stream refused for permission never recovers, so it is dropped for the next start to reopen.
  void _onError(Object error) {
    debugPrint('gps stream error: $error');
    _subscription?.cancel();
    _subscription = null;
    _frames.addError(error);
  }
}
