import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:sixam_mart_store/common/widgets/custom_image_widget.dart';
import 'package:sixam_mart_store/common/widgets/custom_snackbar_widget.dart';
import 'package:sixam_mart_store/features/order/domain/models/order_model.dart';
import 'package:sixam_mart_store/util/dimensions.dart';
import 'package:sixam_mart_store/util/images.dart';
import 'package:sixam_mart_store/util/styles.dart';
import 'package:url_launcher/url_launcher_string.dart';

/// "Delivery Man" card of the order details: who the order is assigned to, with chat and call actions.
/// Shown only once a delivery man is assigned.
class OrderDeliveryManWidget extends StatelessWidget {
  final DeliveryMan deliveryMan;
  /// Opens the chat with the delivery man. The chat button is hidden when this is null, so the
  /// screen decides when messaging is allowed (permission, subscription, order not finished).
  final VoidCallback? onChat;
  const OrderDeliveryManWidget({super.key, required this.deliveryMan, this.onChat});

  @override
  Widget build(BuildContext context) {
    final String name = '${deliveryMan.fName ?? ''} ${deliveryMan.lName ?? ''}'.trim();
    final bool hasPhone = deliveryMan.phone?.isNotEmpty ?? false;
    final bool hasEmail = deliveryMan.email?.isNotEmpty ?? false;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeDefault, vertical: Dimensions.paddingSizeSmall),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(Dimensions.radiusSmall),
        boxShadow: [BoxShadow(offset: const Offset(0, 3), blurRadius: 8, color: Theme.of(context).shadowColor)],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('delivery_man'.tr, style: robotoBold),
        Divider(thickness: 1, color: Theme.of(context).hintColor.withValues(alpha: 0.1)),

        Row(children: [
          ClipOval(child: CustomImageWidget(image: deliveryMan.imageFullUrl ?? '', height: 55, width: 55, fit: BoxFit.cover)),
          const SizedBox(width: Dimensions.paddingSizeSmall),

          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: robotoMedium),
            if(hasPhone) Text(
              deliveryMan.phone!, maxLines: 1, overflow: TextOverflow.ellipsis,
              style: robotoRegular.copyWith(color: Theme.of(context).hintColor),
            ),
            if(hasEmail) Text(
              deliveryMan.email!, maxLines: 1, overflow: TextOverflow.ellipsis,
              style: robotoRegular.copyWith(color: Theme.of(context).hintColor, fontSize: Dimensions.fontSizeSmall),
            ),
          ])),

          if(onChat != null) IconButton(
            onPressed: onChat,
            icon: Image.asset(Images.chatIcon, width: 22, height: 22),
          ),

          if(hasPhone) IconButton(
            onPressed: () async {
              final String url = 'tel:${deliveryMan.phone}';
              if(await canLaunchUrlString(url)) {
                launchUrlString(url, mode: LaunchMode.externalApplication);
              } else {
                showCustomSnackBar('${'can_not_launch'.tr} ${deliveryMan.phone}');
              }
            },
            icon: Image.asset(Images.callIcon, width: 22, height: 22),
          ),
        ]),
      ]),
    );
  }
}
