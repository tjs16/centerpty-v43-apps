import 'package:get/get.dart';
import 'package:sixam_mart_delivery/common/widgets/custom_button_widget.dart';
import 'package:sixam_mart_delivery/features/notification/domain/models/notification_model.dart';
import 'package:sixam_mart_delivery/util/dimensions.dart';
import 'package:sixam_mart_delivery/util/styles.dart';
import 'package:flutter/material.dart';
import 'package:sixam_mart_delivery/common/widgets/custom_image_widget.dart';

class NotificationBottomSheetWidget extends StatelessWidget {
  final NotificationModel notificationModel;
  const NotificationBottomSheetWidget({super.key, required this.notificationModel});

  @override
  Widget build(BuildContext context) {
    final Color primary = Theme.of(context).primaryColor;
    final bool hasImage = notificationModel.imageFullUrl != null && notificationModel.imageFullUrl!.isNotEmpty;
    final bool isOrder = notificationModel.data?.type == 'order_status';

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
        child: Column(mainAxisSize: MainAxisSize.min, children: [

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
            child: Icon(isOrder ? Icons.receipt_long_rounded : Icons.notifications_rounded, size: 36, color: primary),
          ),
          const SizedBox(height: Dimensions.paddingSizeDefault),

          Text(
            notificationModel.title ?? '',
            textAlign: TextAlign.center, style: robotoBold.copyWith(fontSize: Dimensions.fontSizeLarge),
          ),
          const SizedBox(height: Dimensions.paddingSizeSmall),

          Flexible(
            child: SingleChildScrollView(
              child: Column(children: [

                if(hasImage) Padding(
                  padding: const EdgeInsets.only(bottom: Dimensions.paddingSizeDefault),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
                    child: CustomImageWidget(
                      image: '${notificationModel.imageFullUrl}',
                      height: 150, width: double.infinity, fit: BoxFit.cover,
                    ),
                  ),
                ),

                Text(
                  notificationModel.description ?? '',
                  textAlign: TextAlign.center, style: robotoRegular.copyWith(color: Theme.of(context).hintColor),
                ),

              ]),
            ),
          ),
          const SizedBox(height: Dimensions.paddingSizeLarge),

          CustomButtonWidget(buttonText: 'got_it'.tr, onPressed: () => Get.back()),

        ]),
      ),
    );
  }
}
