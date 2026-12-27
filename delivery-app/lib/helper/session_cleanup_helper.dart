import 'package:get/get.dart';
import 'package:sixam_mart_delivery/features/address/controllers/address_controller.dart';
import 'package:sixam_mart_delivery/features/auth/controllers/auth_controller.dart';
import 'package:sixam_mart_delivery/features/chat/controllers/chat_controller.dart';
import 'package:sixam_mart_delivery/features/delivery_module/order/controllers/order_controller.dart';
import 'package:sixam_mart_delivery/features/disbursement/controllers/disbursement_controller.dart';
import 'package:sixam_mart_delivery/features/earning_reports/controllers/earning_report_controller.dart';
import 'package:sixam_mart_delivery/features/forgot_password/controllers/forgot_password_controller.dart';
import 'package:sixam_mart_delivery/features/my_account/controllers/my_account_controller.dart';
import 'package:sixam_mart_delivery/features/notification/controllers/notification_controller.dart';
import 'package:sixam_mart_delivery/features/profile/controllers/profile_controller.dart';
import 'package:sixam_mart_delivery/features/refer_and_earn/controllers/refer_and_earn_controller.dart';
import 'package:sixam_mart_delivery/features/ride_module/add_vehicle/controllers/add_vehicle_controller.dart';
import 'package:sixam_mart_delivery/features/ride_module/leaderboard/controllers/leader_board_controller.dart';
import 'package:sixam_mart_delivery/features/ride_module/map/controllers/otp_time_count_controller.dart';
import 'package:sixam_mart_delivery/features/ride_module/map/controllers/ride_map_controller.dart';
import 'package:sixam_mart_delivery/features/ride_module/review/controllers/review_controller.dart';
import 'package:sixam_mart_delivery/features/ride_module/ride_order/controllers/ride_controller.dart';
import 'package:sixam_mart_delivery/features/ride_module/safety/controllers/safety_alert_controller.dart';
import 'package:sixam_mart_delivery/features/ride_module/trip/controllers/trip_controller.dart';
import 'package:sixam_mart_delivery/helper/active_ride_registry.dart';
import 'package:sixam_mart_delivery/helper/location_point_buffer.dart';
import 'package:sixam_mart_delivery/helper/pusher_helper.dart';
import 'package:sixam_mart_delivery/helper/request_alert_helper.dart';
import 'package:sixam_mart_delivery/helper/ride_background_location_service.dart';
import 'package:sixam_mart_delivery/helper/ride_location_dispatcher.dart';
import 'package:sixam_mart_delivery/helper/ride_meter_service.dart';
import 'package:sixam_mart_delivery/helper/rider_gps_stream.dart';
import 'package:sixam_mart_delivery/helper/rider_location_sender.dart';

/// Everything that outlives a screen and belongs to the signed-in rider, in one place.
///
/// Logout, a blocked account, a 401 and account deletion all end the session, and each used to stop
/// a different handful of these. A background service left running reports the position of someone
/// who has signed out; a controller left alive shows the last rider's trips to the next one.
class SessionCleanupHelper {
  SessionCleanupHelper._();

  /// Stops the background work first, then drops the controllers.
  ///
  /// Controllers registered with `fenix: true` are rebuilt empty on the next `Get.find`, so a screen
  /// still on its way out does not throw. Theme, language and splash are not the rider's and stay.
  static Future<void> end() async {
    await stopBackgroundWork();
    _deleteControllers();
  }

  static Future<void> stopBackgroundWork() async {
    PusherHelper().pusherDisconnectPusher();
    PusherHelper.endSocketSession();
    RequestAlertHelper.stopAlarm();

    RiderLocationSender.instance.stop();
    RiderLocationSender.instance.forgetLastSent();
    RiderGpsStream.instance.stop();
    RideMeterService.instance.stop();
    RideMeterService.instance.resetForNewRide();
    RideLocationDispatcher.instance.reset();
    LocationPointBuffer.instance.clear();

    // Last: they await the platform, and nothing above depends on them.
    await RideBackgroundLocationService.stop();
    await ActiveRideRegistry.instance.clearPublished();
  }

  static void _deleteControllers() {
    // Delete is by type, so every entry is spelled out; a controller added later has to be added here.
    Get.delete<RiderMapController>(force: true);
    Get.delete<RideController>(force: true);
    Get.delete<TripController>(force: true);
    Get.delete<SafetyAlertController>(force: true);
    Get.delete<OtpTimeCountController>(force: true);
    Get.delete<ReviewController>(force: true);
    Get.delete<LeaderBoardController>(force: true);
    Get.delete<AddVehicleController>(force: true);
    Get.delete<OrderController>(force: true);
    Get.delete<ChatController>(force: true);
    Get.delete<NotificationController>(force: true);
    Get.delete<MyAccountController>(force: true);
    Get.delete<EarningReportController>(force: true);
    Get.delete<DisbursementController>(force: true);
    Get.delete<ReferAndEarnController>(force: true);
    Get.delete<AddressController>(force: true);
    Get.delete<ForgotPasswordController>(force: true);
    Get.delete<ProfileController>(force: true);
    Get.delete<AuthController>(force: true);
  }
}
