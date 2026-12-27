import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:sixam_mart_store/common/widgets/custom_image_widget.dart';
import 'package:sixam_mart_store/common/widgets/custom_snackbar_widget.dart';
import 'package:sixam_mart_store/features/chat/domain/models/conversation_model.dart';
import 'package:sixam_mart_store/features/notification/domain/models/notification_body_model.dart';
import 'package:sixam_mart_store/features/order/domain/models/order_model.dart';
import 'package:sixam_mart_store/features/order/widgets/pharmacy_section_card_widget.dart';
import 'package:sixam_mart_store/features/profile/controllers/profile_controller.dart';
import 'package:sixam_mart_store/helper/route_helper.dart';
import 'package:sixam_mart_store/util/dimensions.dart';
import 'package:sixam_mart_store/util/images.dart';
import 'package:sixam_mart_store/util/styles.dart';
import 'package:url_launcher/url_launcher_string.dart';

/// "Delivery Information": the receiver's name, phone and address.
class PharmacyDeliveryInfoWidget extends StatelessWidget {
  final DeliveryAddress address;
  const PharmacyDeliveryInfoWidget({super.key, required this.address});

  @override
  Widget build(BuildContext context) {
    final Color? textColor = Theme.of(context).textTheme.bodyLarge!.color;
    final TextStyle detailStyle = robotoRegular.copyWith(fontSize: Dimensions.fontSizeSmall, color: textColor?.withValues(alpha: 0.7));
    final String extra = [
      if(address.streetNumber?.isNotEmpty ?? false) '${'street_number'.tr}: ${address.streetNumber}',
      if(address.house?.isNotEmpty ?? false) '${'house'.tr}: ${address.house}',
      if(address.floor?.isNotEmpty ?? false) '${'floor'.tr}: ${address.floor}',
    ].join(', ');

    return PharmacySectionCardWidget(title: 'delivery_information'.tr, divider: false, children: [
      if(address.contactPersonName != null) _row(context, Images.userIcon, Text(
        address.contactPersonName!, style: robotoSemiBold.copyWith(fontSize: Dimensions.fontSizeSmall, color: textColor),
      )),
      if(address.contactPersonNumber != null) _row(context, Images.phoneFlip, Text(address.contactPersonNumber!, style: detailStyle)),
      if(address.address != null) _row(context, Images.markerIcon, Text(address.address!, style: detailStyle)),
      if(extra.isNotEmpty) Padding(
        padding: const EdgeInsets.only(left: 18),
        child: Text(extra, style: detailStyle),
      ),
    ]);
  }

  Widget _row(BuildContext context, String icon, Widget text) {
    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Padding(padding: EdgeInsets.only(top: 2), child: Image.asset(icon, width: 10, height: 10, color: Theme.of(context).hintColor,)),
      const SizedBox(width: 8),
      Expanded(child: text),
    ]);
  }
}

/// "Delivery Man" of a repeat child: the assigned delivery man with a call action. Shown only once one is assigned.
class PharmacyDeliveryManWidget extends StatelessWidget {
  final DeliveryMan deliveryMan;
  const PharmacyDeliveryManWidget({super.key, required this.deliveryMan});

  @override
  Widget build(BuildContext context) {
    final Color? textColor = Theme.of(context).textTheme.bodyLarge!.color;

    return PharmacySectionCardWidget(
      padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeLarge, vertical: 14),
      boxShadow: [BoxShadow(offset: const Offset(0, 3), blurRadius: 10, color: Theme.of(context).primaryColor.withValues(alpha: 0.1))],
      children: [
        Text('delivery_man'.tr, style: robotoBold.copyWith(fontSize: Dimensions.fontSizeDefault, color: textColor)),

        Row(children: [
          ClipOval(child: CustomImageWidget(image: deliveryMan.imageFullUrl ?? '', height: 44, width: 44, fit: BoxFit.cover)),
          const SizedBox(width: Dimensions.paddingSizeSmall),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(
              '${deliveryMan.fName ?? ''} ${deliveryMan.lName ?? ''}'.trim(), maxLines: 1, overflow: TextOverflow.ellipsis,
              style: robotoSemiBold.copyWith(fontSize: Dimensions.fontSizeSmall, color: textColor),
            ),
            const SizedBox(height: 4),
            if(deliveryMan.phone != null) Text(
              deliveryMan.phone!,
              style: robotoRegular.copyWith(fontSize: Dimensions.fontSizeSmall, color: Theme.of(context).disabledColor),
            ),
          ])),
          if(deliveryMan.phone?.isNotEmpty ?? false) InkWell(
            onTap: () async {
              final String url = 'tel:${deliveryMan.phone}';
              if(await canLaunchUrlString(url)) {
                launchUrlString(url, mode: LaunchMode.externalApplication);
              }else {
                showCustomSnackBar('${'can_not_launch'.tr} ${deliveryMan.phone}');
              }
            },
            child: Image.asset(Images.callIcon, width: 22, height: 22),
          ),
        ]),
      ],
    );
  }
}

/// "Customer Details": avatar, name, address and the chat / call / directions actions,
/// behind the same gates as the other modules' order details.
class PharmacyCustomerWidget extends StatelessWidget {
  final OrderModel order;
  final Future<void> Function(String route) onPushRoute;
  const PharmacyCustomerWidget({super.key, required this.order, required this.onPushRoute});

  @override
  Widget build(BuildContext context) {
    final Color? textColor = Theme.of(context).textTheme.bodyLarge!.color;
    final ProfileController profileController = Get.find<ProfileController>();
    final bool showContact = order.orderStatus != 'delivered' && order.orderStatus != 'failed' && (profileController.modulePermission?.chat ?? true)
        && order.orderStatus != 'canceled' && order.orderStatus != 'refunded' && !(order.isGuest ?? false);
    final bool showDirections = order.orderType == 'take_away' && order.deliveryAddress != null
        && (order.orderStatus == 'pending' || order.orderStatus == 'confirmed' || order.orderStatus == 'processing');

    return PharmacySectionCardWidget(title: 'customer_details'.tr, divider: false, children: [
      Row(children: [
        ClipOval(child: CustomImageWidget(image: order.customer?.imageFullUrl ?? '', height: 44, width: 44, fit: BoxFit.cover)),
        const SizedBox(width: Dimensions.paddingSizeSmall),

        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(
            order.deliveryAddress?.contactPersonName ?? '${order.customer?.fName ?? ''} ${order.customer?.lName ?? ''}'.trim(), maxLines: 1, overflow: TextOverflow.ellipsis,
            style: robotoSemiBold.copyWith(fontSize: Dimensions.fontSizeSmall, color: textColor),
          ),
          const SizedBox(height: 4),
          Text(
            order.deliveryAddress?.address ?? order.customer?.phone ?? '', maxLines: 1, overflow: TextOverflow.ellipsis,
            style: robotoRegular.copyWith(fontSize: Dimensions.fontSizeSmall, color: Theme.of(context).disabledColor),
          ),
        ])),

        if(showDirections) IconButton(
          onPressed: () async {
            String url ='https://www.google.com/maps/dir/?api=1&destination=${order.deliveryAddress!.latitude}'
                ',${order.deliveryAddress!.longitude}&mode=d';
            if (await canLaunchUrlString(url)) {
              await launchUrlString(url, mode: LaunchMode.externalApplication);
            }else {
              showCustomSnackBar('unable_to_launch_google_map'.tr);
            }
          },
          icon: const Icon(Icons.directions),
        ),

        if(showContact) ...[
          InkWell(
            onTap: () {
              if(_noChatSubscription(profileController)) {
                showCustomSnackBar('you_have_no_available_subscription'.tr);
              } else {
                onPushRoute(RouteHelper.getChatRoute(
                  notificationBody: NotificationBodyModel(orderId: order.id, customerId: order.customer!.id),
                  user: User(
                    id: order.customer!.id, fName: order.customer!.fName,
                    lName: order.customer!.lName, imageFullUrl: order.customer!.imageFullUrl,
                  ),
                ));
              }
            },
            child: Image.asset(Images.chatIcon, width: 22, height: 22),
          ),

          if(order.customer?.phone != null && order.customer?.phone != '') ...[
            const SizedBox(width: Dimensions.paddingSizeDefault),
            InkWell(
              onTap: () async {
                if(_noChatSubscription(profileController)) {
                  showCustomSnackBar('you_have_no_available_subscription'.tr);
                } else if(await canLaunchUrlString('tel:${order.customer?.phone ?? '' }')) {
                  launchUrlString('tel:${order.customer?.phone ?? '' }', mode: LaunchMode.externalApplication);
                }else {
                  showCustomSnackBar('${'can_not_launch'.tr} ${order.customer?.phone ?? ''}');
                }
              },
              child: Image.asset(Images.callIcon, width: 22, height: 22),
            ),
          ],
        ],
      ]),
    ]);
  }

  bool _noChatSubscription(ProfileController profileController) {
    return profileController.profileModel?.subscription != null && profileController.profileModel!.subscription!.chat == 0
        && profileController.profileModel?.stores?.storeBusinessModel == 'subscription';
  }
}
