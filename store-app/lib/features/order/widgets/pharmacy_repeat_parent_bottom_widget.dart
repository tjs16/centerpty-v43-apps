import 'package:sixam_mart_store/common/widgets/custom_bottom_sheet_widget.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:sixam_mart_store/common/widgets/confirmation_bottom_sheet_widget.dart';
import 'package:sixam_mart_store/common/widgets/custom_button_widget.dart';
import 'package:sixam_mart_store/features/order/controllers/order_controller.dart';
import 'package:sixam_mart_store/features/order/domain/models/order_model.dart';
import 'package:sixam_mart_store/features/order/widgets/cancellation_dialogue_widget.dart';
import 'package:sixam_mart_store/features/splash/controllers/splash_controller.dart';
import 'package:sixam_mart_store/util/app_constants.dart';
import 'package:sixam_mart_store/util/dimensions.dart';
import 'package:sixam_mart_store/util/images.dart';
import 'package:sixam_mart_store/util/styles.dart';

/// Bottom bar of a repeat parent: accept / cancel the series while it is pending, then
/// "Cancel Repeat Order" while the server still allows it. The parent has no swipe flow.
class PharmacyRepeatParentBottomWidget extends StatelessWidget {
  final OrderModel order;
  const PharmacyRepeatParentBottomWidget({super.key, required this.order});

  @override
  Widget build(BuildContext context) {
    return GetBuilder<OrderController>(builder: (orderController) {
      final String? parentStatus = order.repeatLog?.parentStatus ?? order.orderStatus;
      final bool cancelPermission = Get.find<SplashController>().configModel!.canceledByStore ?? false;

      Widget? child;
      if(parentStatus == 'pending') {
        child = Row(children: [
          if(cancelPermission) ...[
            Expanded(child: TextButton(
              onPressed: () {
                orderController.setOrderCancelReason('');
                Get.dialog(CancellationDialogueWidget(orderId: order.id, note: 'cancel_repeat_order_note'.tr));
              },
              style: TextButton.styleFrom(
                minimumSize: const Size(1170, 40), padding: EdgeInsets.zero,
                backgroundColor: Theme.of(context).hintColor.withValues(alpha: 0.2),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(Dimensions.radiusSmall),
                  side: BorderSide(width: 1, color: Theme.of(context).hintColor.withValues(alpha: 0.2)),
                ),
              ),
              child: Text('cancel'.tr, textAlign: TextAlign.center, style: robotoRegular.copyWith(
                color: Theme.of(context).textTheme.bodyLarge!.color,
                fontSize: Dimensions.fontSizeLarge,
              )),
            )),
            const SizedBox(width: Dimensions.paddingSizeSmall),
          ],

          Expanded(child: CustomButtonWidget(
            buttonText: 'confirm'.tr, height: 40, isLoading: orderController.isLoading,
            onPressed: () {
              showCustomBottomSheet(child: ConfirmationBottomSheetWidget(
                icon: Images.warning, title: 'are_you_sure_to_confirm'.tr, description: 'you_want_to_confirm_this_order'.tr,
                onYesPressed: () {
                  orderController.updateOrderStatus(order.id, AppConstants.confirmed).then((success) {
                    if(success) {
                      orderController.getOrderDetails(order.id!);
                    }
                  });
                },
              ), isDismissible: false);
            },
          )),
        ]);
      }else if(order.repeatLog?.canCancel ?? false) {
        child = CustomButtonWidget(
          buttonText: 'cancel_repeat_order'.tr, height: 40, radius: Dimensions.radiusSmall,
          color: Theme.of(context).colorScheme.error.withValues(alpha: 0.1), textColor: Theme.of(context).colorScheme.error,
          fontSize: Dimensions.fontSizeDefault, fontWeight: FontWeight.w600, isLoading: orderController.isLoading,
          onPressed: () {
            orderController.setOrderCancelReason('');
            Get.dialog(CancellationDialogueWidget(orderId: order.id, isRepeatOrder: true, note: 'cancel_repeat_order_note'.tr));
          },
        );
      }

      if(child == null) {
        return const SizedBox.shrink();
      }
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeLarge, vertical: 16),
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          boxShadow: [BoxShadow(offset: const Offset(0, -5), blurRadius: 5, color: Theme.of(context).shadowColor)],
        ),
        child: child,
      );
    });
  }
}
