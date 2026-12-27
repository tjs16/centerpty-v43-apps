import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:sixam_mart_store/common/widgets/custom_button_widget.dart';
import 'package:sixam_mart_store/helper/route_helper.dart';
import 'package:sixam_mart_store/util/dimensions.dart';
import 'package:sixam_mart_store/util/images.dart';
import 'package:sixam_mart_store/util/styles.dart';

/// Shown instead of entering a store that the admin has not approved yet.
class StoreUnderReviewBottomSheetWidget extends StatelessWidget {
  /// The store under review; its request opens from the button.
  final int storeId;

  /// False for an employee who cannot read `business/stores/details`: the sheet then only explains.
  final bool showRequest;
  const StoreUnderReviewBottomSheetWidget({super.key, required this.storeId, this.showRequest = true});

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    return SafeArea(top: false, child: Padding(
      padding: const EdgeInsets.fromLTRB(Dimensions.paddingSizeExtraLarge, Dimensions.paddingSizeSmall, Dimensions.paddingSizeExtraLarge, Dimensions.paddingSizeExtraLarge),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Align(
          alignment: Alignment.centerRight,
          child: IconButton(onPressed: () => Get.back(), icon: Icon(Icons.close, color: theme.disabledColor)),
        ),

        Image.asset(Images.reviewStoreIcon, height: 70, width: 70),
        const SizedBox(height: Dimensions.paddingSizeExtraLarge),

        Text('your_store_is_under_review'.tr, textAlign: TextAlign.center, style: robotoBold.copyWith(fontSize: Dimensions.fontSizeExtraLarge)),
        const SizedBox(height: Dimensions.paddingSizeSmall),

        Text(
          'this_store_is_under_review_for_approval_contact_admin'.tr, textAlign: TextAlign.center,
          style: robotoRegular.copyWith(fontSize: Dimensions.fontSizeDefault, color: theme.hintColor),
        ),
        const SizedBox(height: Dimensions.paddingSizeExtraLarge),

        // The request is `business/stores/details`; without access to it the sheet only explains.
        if(showRequest)
          CustomButtonWidget(
            buttonText: 'view_store_request'.tr,
            onPressed: () {
              Get.back();
              Get.toNamed(RouteHelper.getProviderStoreDetailsRoute(storeId));
            },
          ),
      ]),
    ));
  }
}
