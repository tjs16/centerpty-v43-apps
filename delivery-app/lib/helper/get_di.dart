import 'dart:convert';
import 'package:sixam_mart_delivery/common/controllers/theme_controller.dart';
import 'package:sixam_mart_delivery/api/api_client.dart';
import 'package:sixam_mart_delivery/features/address/controllers/address_controller.dart';
import 'package:sixam_mart_delivery/features/address/domain/repositories/address_repository.dart';
import 'package:sixam_mart_delivery/features/address/domain/repositories/address_repository_interface.dart';
import 'package:sixam_mart_delivery/features/address/domain/services/address_service.dart';
import 'package:sixam_mart_delivery/features/address/domain/services/address_service_interface.dart';
import 'package:sixam_mart_delivery/features/auth/controllers/auth_controller.dart';
import 'package:sixam_mart_delivery/features/auth/domain/repositories/auth_repository.dart';
import 'package:sixam_mart_delivery/features/auth/domain/repositories/auth_repository_interface.dart';
import 'package:sixam_mart_delivery/features/auth/domain/services/auth_service.dart';
import 'package:sixam_mart_delivery/features/auth/domain/services/auth_service_interface.dart';
import 'package:sixam_mart_delivery/features/my_account/controllers/my_account_controller.dart';
import 'package:sixam_mart_delivery/features/my_account/domain/repositories/my_account_repository.dart';
import 'package:sixam_mart_delivery/features/my_account/domain/repositories/my_account_repository_interface.dart';
import 'package:sixam_mart_delivery/features/my_account/domain/services/my_account_service.dart';
import 'package:sixam_mart_delivery/features/my_account/domain/services/my_account_service_interface.dart';
import 'package:sixam_mart_delivery/features/chat/controllers/chat_controller.dart';
import 'package:sixam_mart_delivery/features/chat/domain/repositories/chat_repository.dart';
import 'package:sixam_mart_delivery/features/chat/domain/repositories/chat_repository_interface.dart';
import 'package:sixam_mart_delivery/features/chat/domain/services/chat_service.dart';
import 'package:sixam_mart_delivery/features/chat/domain/services/chat_service_interface.dart';
import 'package:sixam_mart_delivery/features/disbursement/controllers/disbursement_controller.dart';
import 'package:sixam_mart_delivery/features/disbursement/domain/repositories/disbursement_repository.dart';
import 'package:sixam_mart_delivery/features/disbursement/domain/repositories/disbursement_repository_interface.dart';
import 'package:sixam_mart_delivery/features/disbursement/domain/services/disbursement_service.dart';
import 'package:sixam_mart_delivery/features/disbursement/domain/services/disbursement_service_interface.dart';
import 'package:sixam_mart_delivery/features/earning_reports/controllers/earning_report_controller.dart';
import 'package:sixam_mart_delivery/features/earning_reports/domain/repositories/report_repository.dart';
import 'package:sixam_mart_delivery/features/earning_reports/domain/repositories/report_repository_interface.dart';
import 'package:sixam_mart_delivery/features/earning_reports/domain/services/report_service.dart';
import 'package:sixam_mart_delivery/features/earning_reports/domain/services/report_service_interface.dart';
import 'package:sixam_mart_delivery/features/forgot_password/controllers/forgot_password_controller.dart';
import 'package:sixam_mart_delivery/features/forgot_password/domain/repositories/forgot_password_repository.dart';
import 'package:sixam_mart_delivery/features/forgot_password/domain/repositories/forgot_password_repository_interface.dart';
import 'package:sixam_mart_delivery/features/forgot_password/domain/services/forgot_password_service.dart';
import 'package:sixam_mart_delivery/features/forgot_password/domain/services/forgot_password_service_interface.dart';
import 'package:sixam_mart_delivery/features/html/controllers/html_controller.dart';
import 'package:sixam_mart_delivery/features/html/domain/repositories/html_repository.dart';
import 'package:sixam_mart_delivery/features/html/domain/repositories/html_repository_interface.dart';
import 'package:sixam_mart_delivery/features/html/domain/services/html_service.dart';
import 'package:sixam_mart_delivery/features/html/domain/services/html_service_interface.dart';
import 'package:sixam_mart_delivery/features/language/controllers/language_controller.dart';
import 'package:sixam_mart_delivery/features/language/domain/repositories/language_repository.dart';
import 'package:sixam_mart_delivery/features/language/domain/repositories/language_repository_interface.dart';
import 'package:sixam_mart_delivery/features/language/domain/services/language_service.dart';
import 'package:sixam_mart_delivery/features/language/domain/services/language_service_interface.dart';
import 'package:sixam_mart_delivery/features/notification/controllers/notification_controller.dart';
import 'package:sixam_mart_delivery/features/notification/domain/repositories/notification_repository.dart';
import 'package:sixam_mart_delivery/features/notification/domain/repositories/notification_repository_interface.dart';
import 'package:sixam_mart_delivery/features/notification/domain/services/notification_service.dart';
import 'package:sixam_mart_delivery/features/notification/domain/services/notification_service_interface.dart';
import 'package:sixam_mart_delivery/features/delivery_module/order/controllers/order_controller.dart';
import 'package:sixam_mart_delivery/features/delivery_module/order/domain/repositories/order_repository.dart';
import 'package:sixam_mart_delivery/features/delivery_module/order/domain/repositories/order_repository_interface.dart';
import 'package:sixam_mart_delivery/features/delivery_module/order/domain/services/order_service.dart';
import 'package:sixam_mart_delivery/features/delivery_module/order/domain/services/order_service_interface.dart';
import 'package:sixam_mart_delivery/features/profile/controllers/profile_controller.dart';
import 'package:sixam_mart_delivery/features/profile/domain/repositories/profile_repository.dart';
import 'package:sixam_mart_delivery/features/profile/domain/repositories/profile_repository_interface.dart';
import 'package:sixam_mart_delivery/features/profile/domain/services/profile_service.dart';
import 'package:sixam_mart_delivery/features/profile/domain/services/profile_service_interface.dart';
import 'package:sixam_mart_delivery/features/refer_and_earn/controllers/refer_and_earn_controller.dart';
import 'package:sixam_mart_delivery/features/refer_and_earn/domain/repositories/refer_and_earn_repository.dart';
import 'package:sixam_mart_delivery/features/refer_and_earn/domain/repositories/refer_and_earn_repository_interface.dart';
import 'package:sixam_mart_delivery/features/refer_and_earn/domain/services/refer_and_earn_service.dart';
import 'package:sixam_mart_delivery/features/refer_and_earn/domain/services/refer_and_earn_service_interface.dart';
import 'package:sixam_mart_delivery/features/ride_module/add_vehicle/controllers/add_vehicle_controller.dart';
import 'package:sixam_mart_delivery/features/ride_module/add_vehicle/domain/repositories/add_vehicle_repository.dart';
import 'package:sixam_mart_delivery/features/ride_module/add_vehicle/domain/repositories/add_vehicle_repository_interface.dart';
import 'package:sixam_mart_delivery/features/ride_module/add_vehicle/domain/services/add_vehicle_service.dart';
import 'package:sixam_mart_delivery/features/ride_module/add_vehicle/domain/services/add_vehicle_service_interface.dart';
import 'package:sixam_mart_delivery/features/ride_module/leaderboard/controllers/leader_board_controller.dart';
import 'package:sixam_mart_delivery/features/ride_module/leaderboard/domain/repositories/leader_board_repository.dart';
import 'package:sixam_mart_delivery/features/ride_module/leaderboard/domain/repositories/leader_board_repository_interface.dart';
import 'package:sixam_mart_delivery/features/ride_module/leaderboard/domain/services/leader_board_service.dart';
import 'package:sixam_mart_delivery/features/ride_module/leaderboard/domain/services/leader_board_service_interface.dart';
import 'package:sixam_mart_delivery/features/ride_module/map/controllers/otp_time_count_controller.dart';
import 'package:sixam_mart_delivery/features/ride_module/map/controllers/ride_map_controller.dart';
import 'package:sixam_mart_delivery/features/ride_module/review/controllers/review_controller.dart';
import 'package:sixam_mart_delivery/features/ride_module/review/domain/repositories/review_repository.dart';
import 'package:sixam_mart_delivery/features/ride_module/review/domain/repositories/review_repository_interface.dart';
import 'package:sixam_mart_delivery/features/ride_module/review/domain/services/review_service.dart';
import 'package:sixam_mart_delivery/features/ride_module/review/domain/services/review_service_interface.dart';
import 'package:sixam_mart_delivery/features/ride_module/ride_order/controllers/ride_controller.dart';
import 'package:sixam_mart_delivery/features/ride_module/ride_order/domain/repositories/ride_order_repository.dart';
import 'package:sixam_mart_delivery/features/ride_module/ride_order/domain/repositories/ride_order_repository_interface.dart';
import 'package:sixam_mart_delivery/features/ride_module/ride_order/domain/services/ride_order_service.dart';
import 'package:sixam_mart_delivery/features/ride_module/ride_order/domain/services/ride_order_service_interface.dart';
import 'package:sixam_mart_delivery/features/ride_module/safety/controllers/safety_alert_controller.dart';
import 'package:sixam_mart_delivery/features/ride_module/safety/domain/repositories/safety_alert_repository.dart';
import 'package:sixam_mart_delivery/features/ride_module/safety/domain/repositories/safety_alert_repository_interface.dart';
import 'package:sixam_mart_delivery/features/ride_module/safety/domain/services/safety_alert_service.dart';
import 'package:sixam_mart_delivery/features/ride_module/safety/domain/services/safety_alert_service_interface.dart';
import 'package:sixam_mart_delivery/features/ride_module/trip/controllers/trip_controller.dart';
import 'package:sixam_mart_delivery/features/ride_module/trip/domain/repositories/trip_repository.dart';
import 'package:sixam_mart_delivery/features/ride_module/trip/domain/repositories/trip_repository_interface.dart';
import 'package:sixam_mart_delivery/features/ride_module/trip/domain/services/trip_service.dart';
import 'package:sixam_mart_delivery/features/ride_module/trip/domain/services/trip_service_interface.dart';
import 'package:sixam_mart_delivery/features/splash/controllers/splash_controller.dart';
import 'package:sixam_mart_delivery/features/splash/domain/repositories/splash_repository.dart';
import 'package:sixam_mart_delivery/features/splash/domain/repositories/splash_repository_interface.dart';
import 'package:sixam_mart_delivery/features/splash/domain/services/splash_service.dart';
import 'package:sixam_mart_delivery/features/splash/domain/services/splash_service_interface.dart';
import 'package:sixam_mart_delivery/util/app_constants.dart';
import 'package:sixam_mart_delivery/features/language/domain/models/language_model.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:get/get.dart';

Future<Map<String, Map<String, String>>> init() async {

  /// Core
  final sharedPreferences = await SharedPreferences.getInstance();
  Get.lazyPut(() => sharedPreferences, fenix: true);
  Get.lazyPut(() => ApiClient(appBaseUrl: AppConstants.baseUrl, sharedPreferences: Get.find()), fenix: true);

  /// Repository Interface
  HtmlRepositoryInterface htmlRepositoryInterface = HtmlRepository(apiClient: Get.find());
  Get.lazyPut(() => htmlRepositoryInterface, fenix: true);

  DisbursementRepositoryInterface disbursementRepositoryInterface = DisbursementRepository(apiClient: Get.find(), sharedPreferences: Get.find());
  Get.lazyPut(() => disbursementRepositoryInterface, fenix: true);

  MyAccountRepositoryInterface myAccountRepositoryInterface = MyAccountRepository(apiClient: Get.find(), sharedPreferences: Get.find());
  Get.lazyPut(() => myAccountRepositoryInterface, fenix: true);

  EarningReportRepositoryInterface earningReportRepositoryInterface = EarningReportRepository(apiClient: Get.find(), sharedPreferences: Get.find());
  Get.lazyPut(() => earningReportRepositoryInterface, fenix: true);

  ForgotPasswordRepositoryInterface forgotPasswordRepositoryInterface = ForgotPasswordRepository(apiClient: Get.find(), sharedPreferences: Get.find());
  Get.lazyPut(() => forgotPasswordRepositoryInterface, fenix: true);

  ChatRepositoryInterface chatRepositoryInterface = ChatRepository(apiClient: Get.find(), sharedPreferences: Get.find());
  Get.lazyPut(() => chatRepositoryInterface, fenix: true);

  LanguageRepositoryInterface languageRepositoryInterface = LanguageRepository(apiClient: Get.find(), sharedPreferences: Get.find());
  Get.lazyPut(() => languageRepositoryInterface, fenix: true);

  SplashRepositoryInterface splashRepositoryInterface = SplashRepository(apiClient: Get.find(), sharedPreferences: Get.find());
  Get.lazyPut(() => splashRepositoryInterface, fenix: true);

  NotificationRepositoryInterface notificationRepositoryInterface = NotificationRepository(apiClient: Get.find(), sharedPreferences: Get.find());
  Get.lazyPut(() => notificationRepositoryInterface, fenix: true);

  ProfileRepositoryInterface profileRepositoryInterface = ProfileRepository(apiClient: Get.find(), sharedPreferences: Get.find());
  Get.lazyPut(() => profileRepositoryInterface, fenix: true);

  AddressRepositoryInterface addressRepositoryInterface = AddressRepository(apiClient: Get.find(), sharedPreferences: Get.find());
  Get.lazyPut(() => addressRepositoryInterface, fenix: true);

  AuthRepositoryInterface authRepositoryInterface = AuthRepository(apiClient: Get.find(), sharedPreferences: Get.find());
  Get.lazyPut(() => authRepositoryInterface, fenix: true);

  OrderRepositoryInterface orderRepositoryInterface = OrderRepository(apiClient: Get.find(), sharedPreferences: Get.find());
  Get.lazyPut(() => orderRepositoryInterface, fenix: true);

  ReferEarnRepositoryInterface referEarnRepositoryInterface = ReferEarnRepository(apiClient: Get.find(), sharedPreferences: Get.find());
  Get.lazyPut(() => referEarnRepositoryInterface, fenix: true);

  AddVehicleRepositoryInterface addVehicleRepositoryInterface = AddVehicleRepository(apiClient: Get.find(), sharedPreferences: Get.find());
  Get.lazyPut(() => addVehicleRepositoryInterface, fenix: true);

  RideOrderRepositoryInterface rideOrderRepositoryInterface = RideOrderRepository(apiClient: Get.find(), sharedPreferences: Get.find());
  Get.lazyPut(() => rideOrderRepositoryInterface, fenix: true);

  TripRepositoryInterface tripRepositoryInterface = TripRepository(apiClient: Get.find(), sharedPreferences : Get.find());
  Get.lazyPut(() => tripRepositoryInterface, fenix: true);

  SafetyAlertRepositoryInterface safetyAlertRepositoryInterface = SafetyAlertRepository(apiClient: Get.find(), sharedPreferences: Get.find());
  Get.lazyPut(() => safetyAlertRepositoryInterface, fenix: true);


  ReviewRepositoryInterface reviewRepositoryInterface = ReviewRepository(apiClient: Get.find(), sharedPreferences: Get.find());
  Get.lazyPut(() => reviewRepositoryInterface, fenix: true);

  LeaderBoardRepositoryInterface leaderBoardRepositoryInterface = LeaderBoardRepository(apiClient: Get.find(), sharedPreferences: Get.find());
  Get.lazyPut(() => leaderBoardRepositoryInterface, fenix: true);

  /// Service Interface
  HtmlServiceInterface htmlServiceInterface = HtmlService(htmlRepositoryInterface: Get.find());
  Get.lazyPut(() => htmlServiceInterface, fenix: true);

  DisbursementServiceInterface disbursementServiceInterface = DisbursementService(disbursementRepositoryInterface: Get.find());
  Get.lazyPut(() => disbursementServiceInterface, fenix: true);

  MyAccountServiceInterface myAccountServiceInterface = MyAccountService(myAccountRepositoryInterface: Get.find());
  Get.lazyPut(() => myAccountServiceInterface, fenix: true);

  EarningReportServiceInterface earningReportServiceInterface = EarningReportService(earningReportRepositoryInterface: Get.find());
  Get.lazyPut(() => earningReportServiceInterface, fenix: true);

  ForgotPasswordServiceInterface forgotPasswordServiceInterface = ForgotPasswordService(forgotPasswordRepositoryInterface: Get.find());
  Get.lazyPut(() => forgotPasswordServiceInterface, fenix: true);

  ChatServiceInterface chatServiceInterface = ChatService(chatRepositoryInterface: Get.find());
  Get.lazyPut(() => chatServiceInterface, fenix: true);

  LanguageServiceInterface languageServiceInterface = LanguageService(languageRepositoryInterface: Get.find());
  Get.lazyPut(() => languageServiceInterface, fenix: true);

  SplashServiceInterface splashServiceInterface = SplashService(splashRepositoryInterface: Get.find());
  Get.lazyPut(() => splashServiceInterface, fenix: true);

  NotificationServiceInterface notificationServiceInterface = NotificationService(notificationRepositoryInterface: Get.find());
  Get.lazyPut(() => notificationServiceInterface, fenix: true);

  ProfileServiceInterface profileServiceInterface = ProfileService(profileRepositoryInterface: Get.find());
  Get.lazyPut(() => profileServiceInterface, fenix: true);

  AddressServiceInterface addressServiceInterface = AddressService(addressRepositoryInterface: Get.find());
  Get.lazyPut(() => addressServiceInterface, fenix: true);

  AuthServiceInterface authServiceInterface = AuthService(authRepositoryInterface: Get.find());
  Get.lazyPut(() => authServiceInterface, fenix: true);

  OrderServiceInterface orderServiceInterface = OrderService(orderRepositoryInterface: Get.find());
  Get.lazyPut(() => orderServiceInterface, fenix: true);

  ReferEarnServiceInterface referEarnServiceInterface = ReferEarnService(referEarnRepositoryInterface: Get.find());
  Get.lazyPut(() => referEarnServiceInterface, fenix: true);

  AddVehicleServiceInterface addVehicleServiceInterface = AddVehicleService(addVehicleRepositoryInterface: Get.find());
  Get.lazyPut(() => addVehicleServiceInterface, fenix: true);

  RideOrderServiceInterface rideOrderServiceInterface = RideOrderService(rideOrderRepositoryInterface: Get.find());
  Get.lazyPut(() => rideOrderServiceInterface, fenix: true);

  TripServiceInterface tripServiceInterface = TripService(tripRepositoryInterface: Get.find());
  Get.lazyPut(() => tripServiceInterface, fenix: true);

  SafetyAlertServiceInterface safetyAlertServiceInterface = SafetyAlertService(safetyAlertRepositoryInterface: Get.find());
  Get.lazyPut(() => safetyAlertServiceInterface, fenix: true);


  ReviewServiceInterface reviewServiceInterface = ReviewService(reviewRepositoryInterface: Get.find());
  Get.lazyPut(() => reviewServiceInterface, fenix: true);

  LeaderBoardServiceInterface leaderBoardServiceInterface = LeaderBoardService(leaderBoardRepositoryInterface: Get.find());
  Get.lazyPut(() => leaderBoardServiceInterface, fenix: true);

  /// Service
  Get.lazyPut(() => HtmlService(htmlRepositoryInterface: Get.find()), fenix: true);
  Get.lazyPut(() => DisbursementService(disbursementRepositoryInterface: Get.find()), fenix: true);
  Get.lazyPut(() => MyAccountService(myAccountRepositoryInterface: Get.find()), fenix: true);
  Get.lazyPut(() => ForgotPasswordService(forgotPasswordRepositoryInterface: Get.find()), fenix: true);
  Get.lazyPut(() => ChatService(chatRepositoryInterface: Get.find()), fenix: true);
  Get.lazyPut(() => LanguageService(languageRepositoryInterface: Get.find()), fenix: true);
  Get.lazyPut(() => SplashService(splashRepositoryInterface: Get.find()), fenix: true);
  Get.lazyPut(() => NotificationService(notificationRepositoryInterface: Get.find()), fenix: true);
  Get.lazyPut(() => ProfileService(profileRepositoryInterface: Get.find()), fenix: true);
  Get.lazyPut(() => AddressService(addressRepositoryInterface: Get.find()), fenix: true);
  Get.lazyPut(() => AuthService(authRepositoryInterface: Get.find()), fenix: true);
  Get.lazyPut(() => OrderService(orderRepositoryInterface: Get.find()), fenix: true);
  Get.lazyPut(() => EarningReportService(earningReportRepositoryInterface: Get.find()), fenix: true);

  Get.lazyPut(() => TripService(tripRepositoryInterface: Get.find()), fenix: true);
  Get.lazyPut(() => SafetyAlertService(safetyAlertRepositoryInterface: Get.find()), fenix: true);
  Get.lazyPut(() => ReviewRepository(apiClient: Get.find(), sharedPreferences: Get.find()), fenix: true);

  /// Controller
  Get.lazyPut(() => HtmlController(htmlServiceInterface: Get.find()), fenix: true);
  Get.lazyPut(() => DisbursementController(disbursementServiceInterface: Get.find()), fenix: true);
  Get.lazyPut(() => MyAccountController(myAccountServiceInterface: Get.find()), fenix: true);
  Get.lazyPut(() => EarningReportController(earningReportServiceInterface: Get.find()), fenix: true);
  Get.lazyPut(() => ThemeController(sharedPreferences: Get.find()), fenix: true);
  Get.lazyPut(() => ForgotPasswordController(forgotPasswordServiceInterface: Get.find()), fenix: true);
  Get.lazyPut(() => ChatController(chatServiceInterface: Get.find()), fenix: true);
  Get.lazyPut(() => LocalizationController(languageServiceInterface: Get.find()), fenix: true);
  Get.lazyPut(() => SplashController(splashServiceInterface: Get.find()), fenix: true);
  Get.lazyPut(() => NotificationController(notificationServiceInterface: Get.find()), fenix: true);
  Get.lazyPut(() => ProfileController(profileServiceInterface: Get.find()), fenix: true);
  Get.lazyPut(() => AddressController(addressServiceInterface: Get.find()), fenix: true);
  Get.lazyPut(() => AuthController(authServiceInterface: Get.find()), fenix: true);

  OrderServiceInterface orderServiceInterface0 = OrderService(orderRepositoryInterface: Get.find());
  Get.lazyPut(() => OrderController(orderServiceInterface: orderServiceInterface0), fenix: true);
  Get.lazyPut(() => ReferAndEarnController(referEarnServiceInterface: Get.find()), fenix: true);

  Get.lazyPut(() => RiderMapController(), fenix: true);
  Get.lazyPut(() => AddVehicleController(addVehicleServiceInterface: Get.find()), fenix: true);
  Get.lazyPut(() => RideController(rideOrderServiceInterface: Get.find()), fenix: true);
  Get.lazyPut(() => TripController(tripServiceInterface: Get.find()), fenix: true);
  Get.lazyPut(() => SafetyAlertController(safetyAlertServiceInterface: Get.find()), fenix: true);
  Get.lazyPut(() => OtpTimeCountController(), fenix: true);
  Get.lazyPut(() => ReviewController(reviewServiceInterface: Get.find()), fenix: true);
  Get.lazyPut(() => LeaderBoardController(leaderBoardServiceInterface: Get.find()), fenix: true);

  /// Retrieving localized data
  Map<String, Map<String, String>> languages = {};
  for(LanguageModel languageModel in AppConstants.languages) {
    String jsonStringValues =  await rootBundle.loadString('assets/language/${languageModel.languageCode}.json');
    Map<String, dynamic> mappedJson = jsonDecode(jsonStringValues);
    Map<String, String> json = {};
    mappedJson.forEach((key, value) {
      json[key] = value.toString();
    });
    languages['${languageModel.languageCode}_${languageModel.countryCode}'] = json;
  }
  return languages;
}
