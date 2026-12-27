import 'package:sixam_mart_delivery/features/delivery_module/order/controllers/order_controller.dart';
import 'package:sixam_mart_delivery/util/dimensions.dart';
import 'package:sixam_mart_delivery/util/styles.dart';
import 'package:sixam_mart_delivery/common/widgets/custom_button_widget.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// The request a [NewRequestBottomSheetWidget] shows.
class NewRequestDialogData {
  final bool isRequest;
  final Function onTap;
  final int orderId;
  final bool hideItemCount;
  const NewRequestDialogData({required this.isRequest, required this.onTap, required this.orderId, required this.hideItemCount});
}

/// Opened only through `RequestAlertHelper.showNewRequest`, which owns the alarm and swaps [request]
/// when another one arrives while this is open, instead of stacking a second sheet (D-32).
class NewRequestBottomSheetWidget extends StatefulWidget {
  final ValueListenable<NewRequestDialogData> request;
  final VoidCallback? onClosed;
  const NewRequestBottomSheetWidget({super.key, required this.request, this.onClosed});

  @override
  State<NewRequestBottomSheetWidget> createState() => _NewRequestBottomSheetWidgetState();
}

class _NewRequestBottomSheetWidgetState extends State<NewRequestBottomSheetWidget> {

  NewRequestDialogData get _data => widget.request.value;

  @override
  void initState() {
    super.initState();

    widget.request.addListener(_onRequestChanged);
    Get.find<OrderController>().getOrderDetails(_data.orderId, _data.hideItemCount);
  }

  @override
  void dispose() {
    widget.request.removeListener(_onRequestChanged);
    widget.onClosed?.call();
    super.dispose();
  }

  void _onRequestChanged() {
    Get.find<OrderController>().getOrderDetails(_data.orderId, _data.hideItemCount);
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final Color primary = Theme.of(context).primaryColor;

    return SafeArea(
      child: Container(
        width: context.width,
        padding: const EdgeInsets.all(Dimensions.paddingSizeLarge),
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(Dimensions.radiusExtraLarge), topRight: Radius.circular(Dimensions.radiusExtraLarge),
          ),
        ),
        child: GetBuilder<OrderController>(builder: (orderController) {
          final int? itemCount = orderController.orderDetailsModel?.length;

          return Column(mainAxisSize: MainAxisSize.min, children: [

            Container(
              height: 5, width: 50,
              decoration: BoxDecoration(
                color: Theme.of(context).hintColor.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(Dimensions.radiusSmall),
              ),
            ),
            const SizedBox(height: Dimensions.paddingSizeLarge),

            Container(
              height: 72, width: 72,
              decoration: BoxDecoration(shape: BoxShape.circle, color: primary.withValues(alpha: 0.1)),
              child: Icon(
                _data.isRequest ? Icons.notifications_active_rounded : Icons.assignment_turned_in_rounded,
                size: 36, color: primary,
              ),
            ),
            const SizedBox(height: Dimensions.paddingSizeDefault),

            Text(
              _data.isRequest ? 'new_order_request'.tr : 'you_have_assigned_a_new_order'.tr,
              textAlign: TextAlign.center, style: robotoBold.copyWith(fontSize: Dimensions.fontSizeLarge),
            ),
            const SizedBox(height: Dimensions.paddingSizeExtraSmall),

            if(_data.isRequest) Text(
              'new_order_request_from_a_customer'.tr,
              textAlign: TextAlign.center, style: robotoRegular.copyWith(color: Theme.of(context).hintColor),
            ),
            const SizedBox(height: Dimensions.paddingSizeDefault),

            Container(
              padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeDefault, vertical: Dimensions.paddingSizeExtraSmall),
              decoration: BoxDecoration(color: primary.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(Dimensions.radiusSmall)),
              child: Text('${'order_id'.tr} # ${_data.orderId}', style: robotoMedium.copyWith(color: primary)),
            ),

            if(_data.hideItemCount && itemCount != null && itemCount != 0) Padding(
              padding: const EdgeInsets.only(top: Dimensions.paddingSizeDefault),
              child: Text('${'with'.tr} $itemCount ${'items'.tr}', style: robotoMedium.copyWith(fontSize: Dimensions.fontSizeDefault)),
            ),

            if(orderController.orderDetailsModel != null && orderController.orderDetailsModel!.isNotEmpty) Flexible(
              child: Container(
                width: double.infinity,
                margin: const EdgeInsets.only(top: Dimensions.paddingSizeDefault),
                decoration: BoxDecoration(
                  color: Theme.of(context).disabledColor.withValues(alpha: 0.05),
                  borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
                ),
                child: ListView.builder(
                  itemCount: orderController.orderDetailsModel!.length,
                  shrinkWrap: true,
                  padding: const EdgeInsets.all(Dimensions.paddingSizeDefault),
                  itemBuilder: (context, index) {
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: Dimensions.paddingSizeExtraSmall),
                      child: Row(children: [
                        Text('${'item'.tr} ${index + 1}: ', style: robotoMedium.copyWith(fontSize: Dimensions.fontSizeSmall)),
                        Flexible(child: Text(
                          '${orderController.orderDetailsModel![index].itemDetails!.name!} ( x ${orderController.orderDetailsModel![index].quantity})',
                          maxLines: 2, overflow: TextOverflow.ellipsis, style: robotoRegular.copyWith(fontSize: Dimensions.fontSizeSmall),
                        )),
                      ]),
                    );
                  },
                ),
              ),
            ),
            const SizedBox(height: Dimensions.paddingSizeLarge),

            CustomButtonWidget(
              buttonText: _data.isRequest ? (orderController.currentOrderList != null
                  && orderController.currentOrderList!.isNotEmpty) ? 'ok'.tr : 'go'.tr : 'view_details'.tr,
              onPressed: () {
                final Function onTap = _data.onTap;
                Get.back();
                onTap();
              },
            ),

          ]);
        }),
      ),
    );
  }
}
