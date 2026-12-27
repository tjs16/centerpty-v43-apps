import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:sixam_mart_store/common/widgets/custom_button_widget.dart';
import 'package:sixam_mart_store/features/provider_profile/controllers/provider_profile_controller.dart';
import 'package:sixam_mart_store/helper/route_helper.dart';
import 'package:sixam_mart_store/util/dimensions.dart';
import 'package:sixam_mart_store/util/styles.dart';

/// The vendor's cash-in-hand limit, from the wallet flags of `business/profile`. Drawn only when a
/// flag is on, with the limit reached (stores take no new order) or 90% of it (about to be).
class CashLimitBannerWidget extends StatelessWidget {
  /// The role may not open the wallet: the banner then only informs, without the button.
  final bool canViewWallet;
  const CashLimitBannerWidget({super.key, this.canViewWallet = true});

  @override
  Widget build(BuildContext context) {
    return GetBuilder<ProviderProfileController>(builder: (profileController) {
      final wallet = profileController.providerProfile?.wallet;
      if(wallet == null || !(wallet.overFlowBlockWarning || wallet.overFlowWarning)) {
        return const SizedBox();
      }
      // Reaching the limit wins: both flags can be on together.
      final bool blocked = wallet.overFlowBlockWarning;
      final ThemeData theme = Theme.of(context);

      return Padding(
        padding: const EdgeInsets.only(top: Dimensions.paddingSizeLarge),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(Dimensions.paddingSizeDefault),
          decoration: BoxDecoration(
            color: theme.colorScheme.error.withValues(alpha: blocked ? 0.08 : 0.05),
            borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
          ),
          child: Row(crossAxisAlignment: CrossAxisAlignment.center, children: [

            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(
                (blocked ? 'cash_in_hand_limit_exceed' : 'cash_in_hand_limit_almost_reached').tr,
                style: robotoBold.copyWith(fontSize: Dimensions.fontSizeDefault),
              ),
              const SizedBox(height: Dimensions.paddingSizeExtraSmall),
              Text(
                (blocked ? 'cash_in_hand_limit_exceed_description' : 'cash_in_hand_limit_almost_reached_description').tr,
                style: robotoRegular.copyWith(fontSize: Dimensions.fontSizeSmall, color: theme.hintColor),
              ),
            ])),

            if(canViewWallet) ...[
              const SizedBox(width: Dimensions.paddingSizeDefault),
              // Sized by its label, which is longer in some languages.
              CustomButtonWidget(
                buttonText: 'view_wallet'.tr,
                height: 40,
                takeMinimumWidth: true,
                padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeDefault),
                fontSize: Dimensions.fontSizeSmall,
                onPressed: () => Get.toNamed(RouteHelper.getWalletRoute()),
              ),
            ],

          ]),
        ),
      );
    });
  }
}
