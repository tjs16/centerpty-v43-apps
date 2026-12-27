import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:get/get.dart';
import 'package:sixam_mart_store/common/widgets/custom_button_widget.dart';
import 'package:sixam_mart_store/helper/notification_helper.dart';
import 'package:sixam_mart_store/helper/route_helper.dart';
import 'package:sixam_mart_store/util/dimensions.dart';
import 'package:sixam_mart_store/util/images.dart';
import 'package:sixam_mart_store/util/styles.dart';

/// Opens on a prescription request push; the title and body are the push's own.
class PrescriptionAssignedBottomSheetWidget extends StatelessWidget {
  final int requestId;
  final int? storeId;
  final String? title;
  final String? body;
  const PrescriptionAssignedBottomSheetWidget({super.key, required this.requestId, this.storeId, this.title, this.body});

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    return SafeArea(top: false, child: Padding(
      padding: const EdgeInsets.all(Dimensions.paddingSizeSmall),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Align(
          alignment: Alignment.centerRight,
          child: InkWell(onTap: () => Get.back(), child: Icon(Icons.close, size: 24, color: theme.disabledColor.withValues(alpha: 0.6))),
        ),

        Padding(
          padding: const EdgeInsets.fromLTRB(Dimensions.paddingSizeSmall, Dimensions.paddingSizeExtremeLarge, Dimensions.paddingSizeSmall, Dimensions.paddingSizeLarge),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            SvgPicture.asset(Images.prescriptionInfoIcon, height: 50, width: 50),
            const SizedBox(height: Dimensions.paddingSizeLarge),

            Text(
              title?.isNotEmpty ?? false ? title! : 'new_prescription_order_assigned'.tr, textAlign: TextAlign.center,
              style: robotoSemiBold.copyWith(fontSize: Dimensions.fontSizeLarge),
            ),
            const SizedBox(height: Dimensions.paddingSizeSmall),

            Text(
              body?.isNotEmpty ?? false ? body! : 'review_prescription_and_send_offer'.tr, textAlign: TextAlign.center,
              style: robotoRegular.copyWith(fontSize: Dimensions.fontSizeDefault, height: 18 / 14, color: theme.textTheme.bodyLarge?.color?.withValues(alpha: 0.8)),
            ),
            const SizedBox(height: Dimensions.paddingSizeExtremeLarge),

            CustomButtonWidget(
              width: 200, height: 40,
              buttonText: 'view_details'.tr,
              fontSize: Dimensions.fontSizeDefault,
              radius: Dimensions.radiusSmall,
              onPressed: () {
                Get.back();
                NotificationHelper.openInStore(storeId, () => Get.toNamed(RouteHelper.getPrescriptionRequestDetailsRoute(id: requestId)));
              },
            ),
          ]),
        ),
      ]),
    ));
  }
}
