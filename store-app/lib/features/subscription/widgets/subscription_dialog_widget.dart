import 'package:sixam_mart_store/common/widgets/confirmation_bottom_sheet_widget.dart';
import 'package:sixam_mart_store/common/widgets/custom_button_widget.dart';
import 'package:sixam_mart_store/features/subscription/controllers/subscription_controller.dart';
import 'package:sixam_mart_store/util/dimensions.dart';
import 'package:sixam_mart_store/util/styles.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class SubscriptionDialogWidget extends StatelessWidget {
  final String icon;
  final String? title;
  final String description;
  final Function onYesPressed;
  const SubscriptionDialogWidget({super.key,
    required this.icon, this.title, required this.description, required this.onYesPressed,
  });

  @override
  Widget build(BuildContext context) {
    return ConfirmationSheetFrame(
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        title != null ? Padding(
          padding: const EdgeInsets.only(bottom: Dimensions.paddingSizeSmall),
          child: Text(
            title!, textAlign: TextAlign.center,
            style: robotoMedium.copyWith(fontSize: Dimensions.fontSizeExtraLarge, color: Theme.of(context).colorScheme.error),
          ),
        ) : const SizedBox(),

        Text(description, style: robotoMedium.copyWith(fontSize: Dimensions.fontSizeLarge), textAlign: TextAlign.center),
      ]),
      header: Image.asset(icon, width: 60, height: 60),
      footer: GetBuilder<SubscriptionController>(builder: (subscriptionController) {
        return subscriptionController.isLoading ? const Center(child: CircularProgressIndicator()) : Row(children: [

          Expanded(child: TextButton(
            onPressed: () => Get.back(),
            style: TextButton.styleFrom(
              backgroundColor: Theme.of(context).disabledColor.withValues(alpha: 0.3), minimumSize: const Size(1170, 45), padding: EdgeInsets.zero,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Dimensions.radiusDefault)),
            ),
            child: Text(
              'no'.tr, textAlign: TextAlign.center,
              style: robotoBold.copyWith(color: Theme.of(context).textTheme.bodyLarge!.color),
            ),
          )),
          const SizedBox(width: Dimensions.paddingSizeLarge),

          Expanded(child: CustomButtonWidget(
            buttonText: 'yes'.tr,
            onPressed: () => onYesPressed(),
            height: 45,
          )),

        ]);
      }),
    );
  }
}
