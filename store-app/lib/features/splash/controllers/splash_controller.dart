import 'package:get/get.dart';
import 'package:sixam_mart_store/api/api_response.dart';
import 'package:sixam_mart_store/common/models/config_model.dart';
import 'package:sixam_mart_store/features/auth/controllers/auth_controller.dart';
import 'package:sixam_mart_store/features/order/controllers/order_controller.dart';
import 'package:sixam_mart_store/features/profile/controllers/profile_controller.dart';
import 'package:sixam_mart_store/features/splash/domain/services/splash_service_interface.dart';
import 'package:sixam_mart_store/helper/pusher_helper.dart';
import 'package:sixam_mart_store/helper/route_helper.dart';

class SplashController extends GetxController implements GetxService {
  final SplashServiceInterface splashServiceInterface;
  SplashController({required this.splashServiceInterface});

  ConfigModel? _configModel;
  ConfigModel? get configModel => _configModel;

  final DateTime _currentTime = DateTime.now();
  DateTime get currentTime => _currentTime;


  int? _moduleID;
  int? get moduleID => _moduleID;

  String? _moduleType;
  String? get moduleType => _moduleType;

  // Translated distance unit coming from config (`distance_unit`: km/mi).
  // Falls back to km when the backend does not send the field.
  String get distanceUnit =>
      _configModel?.distanceUnit?.trim().toLowerCase() == 'mi' ? 'mi'.tr : 'km'.tr;

  Map<String, dynamic>? _data = {};

  Future<bool> getConfigData({bool handleMaintenanceMode = false, bool closeRoute = false}) async {
    Response response = await splashServiceInterface.getConfigData();
    bool isSuccess = false;
    if(response.statusCode == 200) {
      _data = response.contentMap;
      _configModel = ConfigModel.fromJson(_data!);
      PusherHelper.connectNotificationSocket();

      splashServiceInterface.handleInitialTopicSubscription();
      if (closeRoute) return true;
      bool isMaintenanceMode = _configModel!.maintenanceMode!;
      String platform = 'vendor_app';
      bool isInMaintenance = isMaintenanceMode && _configModel!.maintenanceModeData!.maintenanceSystemSetup!.contains(platform);

      if(isInMaintenance) {
        Get.offNamed(RouteHelper.getUpdateRoute(false));
      } else if((!isInMaintenance && Get.find<AuthController>().isLoggedIn())){
        Get.offAllNamed(RouteHelper.getInitialRoute());
      } else {
        Get.offAllNamed(RouteHelper.getSignInRoute());
      }

      isSuccess = true;
    }else {
      isSuccess = false;
    }
    update();
    return isSuccess;
  }

  Future<bool> initSharedData() {
    return splashServiceInterface.initSharedData();
  }

  Future<bool> removeSharedData() {
    return splashServiceInterface.removeSharedData();
  }

  bool showIntro() {
    return splashServiceInterface.showIntro();
  }

  void setIntro(bool intro) {
    splashServiceInterface.setIntro(intro);
  }

  Future<void> setModule(int? moduleID, String? moduleType) async {
    _moduleID = moduleID;
    _moduleType = moduleType;
    if(moduleType != null) {
      _configModel!.moduleConfig!.module = Module.fromJson(_data!['module_config'][moduleType]);
    }
    update();
  }

  Module getModuleConfig(String? moduleType) {
    Module module = Module.fromJson(_data!['module_config'][moduleType]);
    moduleType == 'food' ? module.newVariation = true : module.newVariation = false;
    return module;
  }

  /// The store profile can still be loading when a store's items arrive, so the module saved on opening
  /// the store comes next. With no store open (provider level), an order opened there supplies it.
  String? get storeModuleType {
    final String? profileType = Get.find<ProfileController>().profileModel?.stores?.module?.moduleType;
    if(profileType != null) {
      return profileType;
    }
    final AuthController authController = Get.find<AuthController>();
    final String savedType = authController.selectedStoreId != null ? authController.getModuleType() : '';
    return savedType.isNotEmpty ? savedType : Get.find<OrderController>().orderModel?.moduleType;
  }

  Module getStoreModuleConfig() {
    final String? moduleType = storeModuleType;
    Module module = Module.fromJson(_data!['module_config'][moduleType]);
    moduleType == 'food' ? module.newVariation = true : module.newVariation = false;
    return module;
  }

}