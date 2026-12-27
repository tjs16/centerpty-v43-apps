import 'package:sixam_mart_store/common/widgets/custom_button_widget.dart';
import 'package:sixam_mart_store/features/auth/controllers/auth_controller.dart';
import 'package:sixam_mart_store/features/banner/controllers/banner_controller.dart';
import 'package:sixam_mart_store/features/campaign/controllers/campaign_controller.dart';
import 'package:sixam_mart_store/features/deliveryman/controllers/deliveryman_controller.dart';
import 'package:sixam_mart_store/features/order/controllers/order_controller.dart';
import 'package:sixam_mart_store/features/service_module/order/controllers/booking_controller.dart';
import 'package:sixam_mart_store/features/store/controllers/store_controller.dart';
import 'package:sixam_mart_store/util/dimensions.dart';
import 'package:sixam_mart_store/util/styles.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// The app's yes/no confirmation, shown with `showCustomBottomSheet(child: ConfirmationBottomSheetWidget(...))`.
class ConfirmationBottomSheetWidget extends StatelessWidget {
  final String icon;
  final String? title;
  final String description;
  final String? adminText;
  final Function onYesPressed;
  final Function? onNoPressed;
  final bool isLogOut;
  final bool isOnNoPressedShow;
  final String? onYesButtonText;
  final String? onNoButtonText;
  const ConfirmationBottomSheetWidget({super.key,
    required this.icon, this.title, required this.description, this.adminText, required this.onYesPressed,
    this.onNoPressed, this.isLogOut = false, this.isOnNoPressedShow = true, this.onYesButtonText, this.onNoButtonText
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

          adminText != null && adminText!.isNotEmpty ? Padding(
            padding: const EdgeInsets.only(top: Dimensions.paddingSizeSmall),
            child: Text('[$adminText]', style: robotoMedium.copyWith(fontSize: Dimensions.fontSizeLarge), textAlign: TextAlign.center),
          ) : const SizedBox(),
        ]),
      header: Image.asset(icon, width: 60, height: 60),
      footer: GetBuilder<DeliveryManController>(builder: (dmController) {
            return GetBuilder<StoreController>(builder: (storeController) {
              return GetBuilder<CampaignController>(builder: (campaignController) {
                return GetBuilder<OrderController>(builder: (orderController) {
                  return GetBuilder<BannerController>(builder: (bannerController) {
                    return GetBuilder<AuthController>(builder: (authController) {
                      return GetBuilder<BookingController>(builder: (bookingController) {
                      return (orderController.isLoading || campaignController.isLoading || storeController.isLoading
                      || dmController.isLoading || authController.isLoading || bannerController.isLoading
                      || bookingController.isLoading) ? const Center(child: CircularProgressIndicator()) : Row(children: [

                        isOnNoPressedShow ? Expanded(child: TextButton(
                          onPressed: () => isLogOut ? onYesPressed() : onNoPressed != null ? onNoPressed!() : Get.back(),
                          style: TextButton.styleFrom(
                            backgroundColor: Theme.of(context).disabledColor.withValues(alpha: 0.3), minimumSize: const Size(1170, 45), padding: EdgeInsets.zero,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Dimensions.radiusDefault)),
                          ),
                          child: Text(
                            onNoButtonText ?? (isLogOut ? 'yes'.tr : 'no'.tr),

                            textAlign: TextAlign.center,
                            style: robotoBold.copyWith(color: Theme.of(context).textTheme.bodyLarge!.color),
                          ),
                        )) : const SizedBox(),
                        SizedBox(width: isOnNoPressedShow ? Dimensions.paddingSizeLarge : 0),

                        Expanded(child: CustomButtonWidget(
                          buttonText: onYesButtonText ?? (isLogOut ? 'no'.tr : 'yes'.tr),
                          onPressed: () => isLogOut ? Get.back() : onYesPressed(),
                          height: 45,
                        )),

                      ]);
                      });
                    });
                  });
                });
              });
            });
      }),
    );
  }
}

/// The surface every confirmation sheet shares: card colour, rounded top, safe area, and scrolling when the content is tall.
/// The other yes/no dialogs (delete, subscription, disbursement) use it too, so they all look alike.
class ConfirmationSheetFrame extends StatelessWidget {
  /// The message: centred in the space between the header and the footer.
  final Widget content;
  /// The icon: always at the top of the sheet, just under the handle.
  final Widget? header;
  /// The buttons: always at the bottom of the sheet, however tall it is.
  final Widget? footer;
  final EdgeInsetsGeometry padding;
  const ConfirmationSheetFrame({super.key, required this.content, this.header, this.footer, this.padding = const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeLarge)});

  /// A confirmation is never shorter than this, so a one-line question doesn't leave a thin strip.
  static const double minHeight = 300;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(Dimensions.radiusExtraLarge), topRight: Radius.circular(Dimensions.radiusExtraLarge),
        ),
      ),
      child: SafeArea(top: false, child: SingleChildScrollView(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          // Drag handle: tells the vendor the sheet can be swiped away.
          Container(
            margin: const EdgeInsets.only(top: Dimensions.paddingSizeSmall),
            height: 4, width: 40,
            decoration: BoxDecoration(color: Theme.of(context).disabledColor.withValues(alpha: 0.4), borderRadius: BorderRadius.circular(2)),
          ),

          // At least the minimum height (the handle above takes 14 of it): the message is centred in what the
          // footer leaves, and the footer sits at the bottom. IntrinsicHeight gives the Column a finite height
          // to place them in, inside the scroll view.
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: minHeight - 14),
            child: IntrinsicHeight(child: Padding(
              padding: padding,
              child: Column(children: [
                if(header != null) Padding(
                  padding: const EdgeInsets.only(top: Dimensions.paddingSizeExtremeLarge),
                  child: header,
                ),

                Expanded(child: Center(child: Padding(
                  // More space below than above nudges the message up, closer to the icon.
                  padding: const EdgeInsets.only(bottom: Dimensions.paddingSizeExtraLarge),
                  child: SizedBox(width: double.infinity, child: content),
                ))),

                if(footer != null) Padding(
                  padding: const EdgeInsets.only(bottom: Dimensions.paddingSizeLarge),
                  child: SizedBox(width: double.infinity, child: footer),
                ),
              ]),
            )),
          ),
        ]),
      )),
    );
  }
}
