import 'package:sixam_mart_store/common/widgets/custom_bottom_sheet_widget.dart';
import 'package:get/get.dart';
import 'package:sixam_mart_store/common/widgets/custom_snackbar_widget.dart';
import 'package:sixam_mart_store/features/provider_profile/controllers/provider_profile_controller.dart';

/// The vendor's cash-in-hand limit. `over_flow_block_warning` of the wallet means the limit is reached:
/// the vendor takes no NEW order, trip or booking until the due is paid, while ongoing ones still go on.
class CashLimitHelper {
  CashLimitHelper._();

  /// True when accepting a new order, trip or booking is blocked. It tells the vendor with a snackbar
  /// and closes the confirmation dialog the tap came from. Call it before the accept request, never
  /// for later steps (processing, handover, start, complete): those are ongoing work and stay open.
  static Future<bool> blocksNewWork() async {
    if(!Get.isRegistered<ProviderProfileController>()) return false;
    final ProviderProfileController profileController = Get.find<ProviderProfileController>();
    // The wallet is read from `business/profile`, which is dropped when the level changes.
    if(profileController.providerProfile == null) {
      await profileController.getProviderProfile();
    }
    final bool blocked = profileController.providerProfile?.wallet.overFlowBlockWarning ?? false;
    if(blocked) {
      closeOpenConfirmation();
      showCustomSnackBar('cash_limit_reached_cannot_accept_new'.tr);
    }
    return blocked;
  }
}
