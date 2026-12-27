import 'package:sixam_mart_store/features/auth/controllers/auth_controller.dart';
import 'package:sixam_mart_store/features/profile/controllers/profile_controller.dart';
import 'package:sixam_mart_store/helper/pusher_helper.dart';
import 'package:get/get.dart';
import 'package:sixam_mart_store/features/provider_profile/domain/models/provider_profile_model.dart';
import 'package:sixam_mart_store/features/provider_profile/domain/services/provider_profile_service_interface.dart';

class ProviderProfileController extends GetxController implements GetxService {
  final ProviderProfileServiceInterface providerProfileServiceInterface;
  ProviderProfileController({required this.providerProfileServiceInterface});

  ProviderProfileModel? _providerProfile;
  ProviderProfileModel? get providerProfile => _providerProfile;

  /// Drops what was loaded for the other level, so the next screen shows its shimmer instead of
  /// another store's (or the business's) numbers. No notify: the route is being replaced anyway.
  void clearProviderProfile() {
    _providerProfile = null;
  }

  Future<void> getProviderProfile() async {
    ProviderProfileModel? providerProfile = await providerProfileServiceInterface.getProviderProfile();
    if(providerProfile != null) {
      _providerProfile = providerProfile;
      if(providerProfile.roles != null && providerProfile.roles!.isNotEmpty) {
        Get.find<AuthController>().saveUserRoles(providerProfile.roles!);
        if(Get.isRegistered<ProfileController>()) {
          Get.find<ProfileController>().initPermission();
        }
      }
      PusherHelper.connectNotificationSocket();
    }
    update();
  }

}
