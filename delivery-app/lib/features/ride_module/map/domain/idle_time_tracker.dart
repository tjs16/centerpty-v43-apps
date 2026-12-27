// TODO Implement this library.

import 'dart:async';

class IdleTimeTracker {
  /// The stop that has just crossed [AppConstants.idleMinStop], with the moment it began.
  final void Function(DateTime since) onIdleStarted;

  /// A counted stop, still running, every minute.
  final void Function(Duration soFar) onIdleProgress;

  /// A counted stop that has ended, with its whole length.
  final void Function(Duration length, DateTime endedAt) onIdleEnded;

  IdleTimeTracker({required this.onIdleStarted, required this.onIdleProgress, required this.onIdleEnded});

  Timer? _timer;
  double? _latitude;
  double? _longitude;
  DateTime? _since;
  bool _isIdle = false;
  DateTime? _lastProgressAt;

  bool get isRunning => _timer != null;
  bool get isIdle => _isIdle;

  ({double latitude, double longitude, DateTime since})? get openStop => null;

  void stop() {}

  void onFix(double latitude, double longitude, double accuracy, DateTime now) {}

  void start(double latitude, double longitude, DateTime now, {DateTime? since}) {}

  void endStop(DateTime now) {}


}