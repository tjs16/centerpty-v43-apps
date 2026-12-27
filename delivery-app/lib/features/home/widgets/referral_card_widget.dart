import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:sixam_mart_delivery/features/refer_and_earn/screens/refer_and_earn_screen.dart';
import 'package:sixam_mart_delivery/features/refer_and_earn/widgets/refer_bottom_sheet.dart';
import 'package:sixam_mart_delivery/helper/image_cache_helper.dart';
import 'package:sixam_mart_delivery/util/dimensions.dart';
import 'package:sixam_mart_delivery/util/images.dart';
import 'package:sixam_mart_delivery/util/styles.dart';

class ReferralCardWidget extends StatelessWidget {
  const ReferralCardWidget({super.key});

  @override
  Widget build(BuildContext context) {
    const double widgetWidth = 100;

    return InkWell(
      onTap: () {
        Get.to(()=> const ReferAndEarnScreen());
      },
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
          color: const Color(0xFFF7F8FA),
        ),
        padding: const EdgeInsets.symmetric(vertical: Dimensions.paddingSizeSmall, horizontal: Dimensions.paddingSizeDefault),
        margin: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeDefault),
        child: Row(mainAxisAlignment: MainAxisAlignment.start, children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('invite_and_get_rewards'.tr, style: robotoRegular.copyWith(fontSize: Dimensions.fontSizeDefault, color: const Color(0xFF222324))),
              const SizedBox(height: Dimensions.paddingSizeSmall),

              Text('share_code_with_your_friends'.tr, style: robotoRegular.copyWith(fontSize: Dimensions.fontSizeExtraSmall, height: 1.4, color: const Color(0xFF4E4F50))),
              const SizedBox(height: Dimensions.paddingSizeLarge),

              InkWell(
                borderRadius: BorderRadius.circular(Dimensions.radiusSmall),
                onTap: () {
                  Get.bottomSheet(const ReferBottomSheet(), isScrollControlled: true);
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeSmall, vertical: Dimensions.paddingSizeExtraSmall),
                  decoration: BoxDecoration(color: Theme.of(context).primaryColor, borderRadius: BorderRadius.circular(Dimensions.radiusSmall)),
                  child: Text('invite_friends'.tr, style: robotoRegular.copyWith(fontSize: Dimensions.fontSizeSmall, color: Colors.white)),
                ),
              ),

            ]),
          ),
          const SizedBox(width: Dimensions.paddingSizeSmall),

          Image.asset(Images.shareImage, width: widgetWidth, cacheWidth: context.cacheSize(widgetWidth)),
        ]),
      ),
    );
  }
}
