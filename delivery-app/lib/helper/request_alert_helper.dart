import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:sixam_mart_delivery/common/widgets/custom_bottom_sheet_widget.dart';
import 'package:sixam_mart_delivery/features/dashboard/widgets/new_request_dialog_widget.dart';

/// The app's one new-request alert: one dialog, one alarm and one audio player (D-32).
///
/// Each dialog used to own its alarm and its player, so three requests in a minute stacked three
/// dialogs ringing every 3 s, none of them ever stopping on their own, and every ping left a native
/// player behind.
class RequestAlertHelper {
  RequestAlertHelper._();

  /// Shared by every in-app alert sound. `ReleaseMode.stop` keeps the one native player ready
  /// between plays instead of a new one being made, and leaked, per sound.
  static final AudioPlayer _player = AudioPlayer()..setReleaseMode(ReleaseMode.stop);

  static const Duration _alarmInterval = Duration(seconds: 3);

  /// The alarm stops on its own after this, even with the dialog still open.
  static const Duration _alarmLimit = Duration(seconds: 30);

  static Timer? _alarmTimer;
  static Timer? _alarmStopTimer;

  /// What the open dialog shows. Null while no dialog is open.
  static ValueNotifier<NewRequestDialogData>? _openDialog;

  /// One play of the alert sound.
  static void playOnce() {
    _player.play(AssetSource('notification.mp3'));
  }

  /// Shows a new request. With the dialog already open its content is replaced by this request and
  /// the alarm starts over, so there is never more than one dialog and one alarm.
  static void showNewRequest({required bool isRequest, required int orderId, required bool hideItemCount, required Function onTap}) {
    final NewRequestDialogData data = NewRequestDialogData(isRequest: isRequest, orderId: orderId, hideItemCount: hideItemCount, onTap: onTap);

    _startAlarm();

    if(_openDialog != null) {
      _openDialog!.value = data;
      return;
    }

    final ValueNotifier<NewRequestDialogData> request = ValueNotifier<NewRequestDialogData>(data);
    final Future<dynamic> shown;
    try {
      shown = showCustomBottomSheet(child: NewRequestBottomSheetWidget(request: request, onClosed: () => _onDialogClosed(request)));
    } catch(e) {
      // No overlay to put it on, such as mid route change. Recorded as open, every later request only
      // fed a dialog nobody could see, so nothing is recorded and nothing rings for it.
      debugPrint('new request dialog not shown: $e');
      stopAlarm();
      request.dispose();
      return;
    }
    // Recorded only once it is actually up.
    _openDialog = request;
    shown.whenComplete(() => _onDialogClosed(request));
  }

  static void stopAlarm() {
    _alarmTimer?.cancel();
    _alarmTimer = null;
    _alarmStopTimer?.cancel();
    _alarmStopTimer = null;
    _player.stop();
  }

  static void _startAlarm() {
    stopAlarm();
    playOnce();
    _alarmTimer = Timer.periodic(_alarmInterval, (_) => playOnce());
    _alarmStopTimer = Timer(_alarmLimit, stopAlarm);
  }

  // Reached from both the route's completion and the widget's dispose; only the first counts.
  static void _onDialogClosed(ValueNotifier<NewRequestDialogData> request) {
    if(_openDialog != request) return;
    _openDialog = null;
    stopAlarm();
  }
}
