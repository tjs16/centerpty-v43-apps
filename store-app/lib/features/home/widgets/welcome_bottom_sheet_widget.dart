import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:sixam_mart_store/common/widgets/custom_button_widget.dart';
import 'package:sixam_mart_store/common/widgets/custom_image_widget.dart';
import 'package:sixam_mart_store/helper/route_helper.dart';
import 'package:sixam_mart_store/util/dimensions.dart';
import 'package:sixam_mart_store/util/images.dart';
import 'package:sixam_mart_store/util/styles.dart';

/// Shown once, on the first provider home with no store yet: a nudge to set one up.
class WelcomeBottomSheetWidget extends StatelessWidget {
  final String? name;
  final String? image;
  const WelcomeBottomSheetWidget({super.key, required this.name, required this.image});

  static const double _bgHeight = 86;
  static const double _imageSize = 90;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    return Container(
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(Dimensions.radiusExtraLarge)),
      ),
      child: SafeArea(top: false, child: Column(mainAxisSize: MainAxisSize.min, children: [
        // The confetti strip, with the provider's photo resting on its lower edge.
        SizedBox(
          height: _bgHeight + _imageSize / 2,
          child: Stack(clipBehavior: Clip.none, alignment: Alignment.topCenter, children: [
            ClipRRect(
              borderRadius: const BorderRadius.vertical(top: Radius.circular(Dimensions.radiusExtraLarge)),
              child: Image.asset(Images.welcomePopBg, height: _bgHeight, width: double.infinity, fit: BoxFit.cover),
            ),

            Positioned(
              top: Dimensions.paddingSizeSmall, right: Dimensions.paddingSizeSmall,
              child: InkWell(
                onTap: () => Get.back(),
                customBorder: const CircleBorder(),
                child: Container(
                  height: 32, width: 32,
                  decoration: BoxDecoration(color: theme.cardColor, shape: BoxShape.circle),
                  child: Icon(Icons.close, size: 20, color: theme.textTheme.bodyLarge?.color),
                ),
              ),
            ),

            Positioned(
              top: _bgHeight - _imageSize / 2,
              child: ClipOval(child: CustomImageWidget(image: image ?? '', height: _imageSize, width: _imageSize, fit: BoxFit.cover)),
            ),
          ]),
        ),

        Padding(
          padding: const EdgeInsets.fromLTRB(Dimensions.paddingSizeExtraLarge, Dimensions.paddingSizeLarge, Dimensions.paddingSizeExtraLarge, Dimensions.paddingSizeExtraLarge),
          child: Column(children: [
            Text(
              (name?.trim().isNotEmpty ?? false) ? '${'welcome'.tr}, ${name!.trim()}' : 'welcome'.tr,
              textAlign: TextAlign.center,
              style: robotoBold.copyWith(fontSize: Dimensions.fontSizeLarge),
            ),
            const SizedBox(height: Dimensions.paddingSizeSmall),

            Text(
              'your_system_looks_empty_setup_your_store'.tr,
              textAlign: TextAlign.center,
              style: robotoRegular.copyWith(fontSize: Dimensions.fontSizeSmall, color: theme.hintColor),
            ),
            const SizedBox(height: Dimensions.paddingSizeExtraLarge),

            CustomButtonWidget(
              buttonText: 'lets_start'.tr,
              width: 220,
              onPressed: () {
                Get.back();
                Get.toNamed(RouteHelper.getRestaurantRegistrationRoute());
              },
            ),
          ]),
        ),
      ])),
    );
  }
}
