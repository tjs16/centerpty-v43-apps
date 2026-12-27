import 'package:sixam_mart_store/api/api_client.dart';
import 'package:sixam_mart_store/features/provider_profile/controllers/provider_profile_controller.dart';
import 'package:flutter/foundation.dart';
import 'package:sixam_mart_store/common/models/response_model.dart';
import 'package:sixam_mart_store/features/auth/controllers/auth_controller.dart';
import 'package:sixam_mart_store/features/auth/domain/models/module_permission_model.dart';
import 'package:sixam_mart_store/features/splash/controllers/splash_controller.dart';
import 'package:sixam_mart_store/features/profile/domain/models/profile_model.dart';
import 'package:sixam_mart_store/helper/date_converter_helper.dart';
import 'package:sixam_mart_store/helper/pusher_helper.dart';
import 'package:sixam_mart_store/helper/route_helper.dart';
import 'package:sixam_mart_store/common/widgets/custom_snackbar_widget.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:sixam_mart_store/features/profile/domain/services/profile_service_interface.dart';

class ProfileController extends GetxController implements GetxService {
  final ProfileServiceInterface profileServiceInterface;
  ProfileController({required this.profileServiceInterface});

  ProfileModel? _profileModel;
  ProfileModel? get profileModel => _profileModel;

  /// Drops what was loaded for the other level, so the next screen shows its shimmer instead of
  /// another store's (or the business's) numbers. No notify: the route is being replaced anyway.
  void clearProfileData() {
    _profileModel = null;
    initPermission();
    _storeOpenOverride = null;
  }

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  XFile? _pickedFile;
  XFile? get pickedFile => _pickedFile;

  ModulePermissionModel? _modulePermissionBody;
  ModulePermissionModel? get modulePermission => _modulePermissionBody;

  bool _trialWidgetNotShow = false;
  bool get trialWidgetNotShow => _trialWidgetNotShow;

  bool _showLowStockWarning = true;
  bool get showLowStockWarning => _showLowStockWarning;

  bool _backgroundNotification = true;
  bool get backgroundNotification => _backgroundNotification;

  /// Whether the open store takes orders: the store's own `active`, the same flag Store
  /// Management's Status switch shows. A local value covers the moment between a toggle
  /// and the profile reloading with the server's answer.
  bool? _storeOpenOverride;
  bool get isStoreOpen => _storeOpenOverride ?? (_profileModel?.stores?.active ?? false);

  void setStoreOpen(bool value) {
    _storeOpenOverride = value;
    update();
  }

  void hideLowStockWarning(){
    _showLowStockWarning = !_showLowStockWarning;
  }

  Future<void> getProfile() async {
    if(Get.find<ApiClient>().storeId == null) {
      await Get.find<ProviderProfileController>().getProviderProfile();
      return;
    }
    ProfileModel? profileModel = await profileServiceInterface.getProfileInfo();
    if (profileModel != null) {
      _profileModel = profileModel;
      _storeOpenOverride = null;
      Module? module = profileModel.stores?.module;
      if (module != null && Get.find<ApiClient>().storeId != null) {
        Get.find<SplashController>().setModule(module.id, module.moduleType);
        profileServiceInterface.updateHeader(module.id);
      }
      _allowModulePermission(_profileModel?.roles);
      PusherHelper.connectNotificationSocket();
      // The cash limit (`over_flow_block_warning`) lives in the business profile's wallet; keep it fresh
      // while a store is open, so accepting a new order, trip or booking is checked against it.
      if(Get.isRegistered<ProviderProfileController>()) {
        Get.find<ProviderProfileController>().getProviderProfile();
      }
    }
    update();
  }

  Future<bool> updateUserInfo(ProfileModel updateUserModel, String token) async {
    _isLoading = true;
    update();
    bool isSuccess = await profileServiceInterface.updateProfile(updateUserModel, _pickedFile, token);
    _isLoading = false;
    if (isSuccess) {
      await getProfile();
      // The provider profile screen keeps its own copy (`business/profile`); refresh it too.
      if(Get.isRegistered<ProviderProfileController>()) {
        Get.find<ProviderProfileController>().getProviderProfile();
      }
      Get.back();
      showCustomSnackBar('profile_updated_successfully'.tr, isError: false);
    }
    update();
    return isSuccess;
  }

  void pickImage() async {
    XFile? picked = await ImagePicker().pickImage(source: ImageSource.gallery);
    if(picked != null) {
      _pickedFile = picked;
    }
    update();
  }

  Future deleteVendor() async {
    _isLoading = true;
    update();
    ResponseModel responseModel = await profileServiceInterface.deleteVendor();
    _isLoading = false;
    if (responseModel.isSuccess) {
      showCustomSnackBar(responseModel.message, isError: false);
      Get.find<AuthController>().clearSharedData();
      Get.offAllNamed(RouteHelper.getSignInRoute());
    }else{
      Get.back();
      showCustomSnackBar(responseModel.message, isError: true);
    }
  }

  void initPermission() {
    final AuthController authController = Get.find<AuthController>();
    final bool isOwner = authController.getUserType() == 'owner';
    if (isOwner) {
      _modulePermissionBody = ModulePermissionModel.all(true);
    } else {
      final List<String> cachedRoles = authController.getUserRoles();
      _modulePermissionBody = cachedRoles.isNotEmpty
          ? ModulePermissionModel.fromRoles(cachedRoles)
          : ModulePermissionModel.all(false);
    }
    update();
  }

  void _allowModulePermission(List<String>? roles) {
    debugPrint('---permission--->> $roles');
    final AuthController authController = Get.find<AuthController>();
    final bool isOwner = authController.getUserType() == 'owner';
    if (isOwner) {
      _modulePermissionBody = ModulePermissionModel.all(true);
    } else if (roles != null && roles.isNotEmpty) {
      authController.saveUserRoles(roles);
      _modulePermissionBody = ModulePermissionModel.fromRoles(roles);
    } else {
      final List<String> cachedRoles = authController.getUserRoles();
      if (cachedRoles.isNotEmpty && roles == null) {
        _modulePermissionBody = ModulePermissionModel.fromRoles(cachedRoles);
      } else {
        _modulePermissionBody = ModulePermissionModel.all(false);
      }
    }
  }

  Future<bool> trialWidgetShow({required String route}) async {
    const Set<String> routesToHideWidget = {
      RouteHelper.mySubscription, 'show-dialog', RouteHelper.success, RouteHelper.payment, RouteHelper.signIn,
    };
    _trialWidgetNotShow = routesToHideWidget.contains(route);
    Future.delayed(const Duration(milliseconds: 500), () {
      update();
    });
    return _trialWidgetNotShow;
  }

  void initTrialWidgetNotShow(){
    _trialWidgetNotShow = false;
  }

  void setBackgroundNotificationActive(bool isActive) {
    _backgroundNotification = isActive;
    update();
  }

  bool get isTrialActive {
    if (profileModel?.subscription == null) return false;

    final sub = profileModel!.subscription!;
    if (sub.isTrial != true || sub.status != 1 || sub.expiryDate == null) {
      return false;
    }

    final expiry = DateTime.tryParse(sub.expiryDate!);
    if (expiry == null) return false;
    return DateConverterHelper.differenceInDaysIgnoringTime(expiry, null) > 0;
  }

}
