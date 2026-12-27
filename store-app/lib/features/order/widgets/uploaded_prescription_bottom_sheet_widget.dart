import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:sixam_mart_store/common/widgets/custom_button_widget.dart';
import 'package:sixam_mart_store/common/widgets/custom_image_widget.dart';
import 'package:sixam_mart_store/helper/route_helper.dart';
import 'package:sixam_mart_store/util/dimensions.dart';
import 'package:sixam_mart_store/util/styles.dart';

/// Full-screen sheet listing an order's prescriptions in a two-column grid (same as the user app's).
/// Tapping one opens the black viewer on that image; Continue closes the sheet.
class UploadedPrescriptionBottomSheetWidget extends StatelessWidget {
  final List<String> images;
  const UploadedPrescriptionBottomSheetWidget({super.key, required this.images});

  static Future<void> show(BuildContext context, List<String> images) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useRootNavigator: true,
      backgroundColor: Theme.of(context).cardColor,
      clipBehavior: Clip.antiAlias,
      shape: const RoundedRectangleBorder(),
      builder: (_) => SizedBox(height: MediaQuery.sizeOf(context).height, child: UploadedPrescriptionBottomSheetWidget(images: images)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final Color? textColor = Theme.of(context).textTheme.bodyLarge?.color;

    return SafeArea(
      bottom: false,
      child: Column(children: [
        const SizedBox(height: Dimensions.paddingSizeExtraLarge),

        Padding(
          padding: const EdgeInsets.fromLTRB(Dimensions.paddingSizeLarge, Dimensions.paddingSizeDefault, Dimensions.paddingSizeDefault, Dimensions.paddingSizeDefault),
          child: Row(children: [
            const Spacer(),
            InkWell(
              customBorder: const CircleBorder(),
              onTap: () => Get.back(),
              child: Container(
                height: 36, width: 36,
                decoration: BoxDecoration(color: Theme.of(context).disabledColor.withValues(alpha: 0.1), shape: BoxShape.circle),
                child: Icon(Icons.close, size: 18, color: textColor),
              ),
            ),
          ]),
        ),
        Divider(height: 1, color: Theme.of(context).disabledColor.withValues(alpha: 0.6)),

        Expanded(child: SingleChildScrollView(
          padding: const EdgeInsets.all(Dimensions.paddingSizeLarge),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [

            Text('uploaded_prescription'.tr, style: robotoBold.copyWith(fontSize: Dimensions.fontSizeExtraLarge)),
            const SizedBox(height: Dimensions.paddingSizeExtraSmall),
            Text(
              'view_customer_uploaded_prescription_here'.tr,
              style: robotoRegular.copyWith(fontSize: Dimensions.fontSizeDefault, color: Theme.of(context).disabledColor),
            ),
            const SizedBox(height: Dimensions.paddingSizeLarge),

            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(Dimensions.paddingSizeLarge),
              decoration: BoxDecoration(
                color: Theme.of(context).cardColor,
                borderRadius: BorderRadius.circular(Dimensions.radiusExtraLarge),
                border: Border.all(color: Theme.of(context).disabledColor.withValues(alpha: 0.2)),
              ),
              child: GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                padding: EdgeInsets.zero,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2, crossAxisSpacing: Dimensions.paddingSizeDefault, mainAxisSpacing: Dimensions.paddingSizeDefault,
                ),
                itemCount: images.length,
                itemBuilder: (context, index) => InkWell(
                  onTap: () => Get.toNamed(RouteHelper.getImagesRoute(images: images, index: index)),
                  borderRadius: BorderRadius.circular(Dimensions.radiusLarge),
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(Dimensions.radiusLarge),
                      border: Border.all(color: Theme.of(context).disabledColor.withValues(alpha: 0.2), width: 2),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(Dimensions.radiusLarge - 2),
                      child: CustomImageWidget(image: images[index], fit: BoxFit.cover, width: double.infinity, height: double.infinity),
                    ),
                  ),
                ),
              ),
            ),

          ]),
        )),

        Divider(height: 1, color: Theme.of(context).disabledColor.withValues(alpha: 0.2)),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.all(Dimensions.paddingSizeLarge),
            child: CustomButtonWidget(buttonText: 'continue'.tr, onPressed: () => Get.back()),
          ),
        ),
      ]),
    );
  }
}
