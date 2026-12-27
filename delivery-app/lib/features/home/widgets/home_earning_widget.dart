import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get/get_utils/src/extensions/internacionalization.dart';
import 'package:shimmer_animation/shimmer_animation.dart';
import 'package:sixam_mart_delivery/common/widgets/title_widget.dart';
import 'package:sixam_mart_delivery/features/profile/controllers/profile_controller.dart';
import 'package:sixam_mart_delivery/helper/price_converter_helper.dart';
import 'package:sixam_mart_delivery/util/dimensions.dart';
import 'package:sixam_mart_delivery/util/images.dart';
import 'package:sixam_mart_delivery/util/styles.dart';

class HomeEarningWidget extends StatelessWidget {
  final ProfileController profileController;
  const HomeEarningWidget({super.key, required this.profileController});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeDefault),
      child: Column(children: [

        TitleWidget(title: 'earnings'.tr),
        const SizedBox(height: Dimensions.paddingSizeSmall),

        Container(
          padding: const EdgeInsets.all(Dimensions.paddingSizeLarge),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
            color: Theme.of(context).primaryColor,
            boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 10, offset: const Offset(0, 5))],
          ),
          child: Column(children: [

            Row(children: [

              Container(
                width: 54, height: 54, alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: Image.asset(Images.wallet, width: 28, height: 28),
              ),
              const SizedBox(width: Dimensions.paddingSizeDefault),

              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [

                  Text(
                    'balance'.tr,
                    style: robotoRegular.copyWith(fontSize: Dimensions.fontSizeSmall, color: Colors.white),
                  ),
                  const SizedBox(height: Dimensions.paddingSizeSmall),

                  profileController.profileModel != null ? Text(
                    PriceConverterHelper.convertPrice(profileController.profileModel!.balance),
                    style: robotoBold.copyWith(fontSize: Dimensions.fontSizeOverLarge, color: Colors.white, letterSpacing: 1.2),
                    maxLines: 1, overflow: TextOverflow.ellipsis,
                  ) : Container(height: 30, width: 60, color: Colors.white),

                ]),
              ),
            ]),
            const SizedBox(height: Dimensions.paddingSizeExtraLarge),

            Row(children: [

              _EarningWidget(
                title: 'today'.tr,
                amount: profileController.profileModel?.todaysEarning,
              ),
              Container(height: 27, width: 1, margin: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeSmall), color: Colors.white),

              _EarningWidget(
                title: 'this_week'.tr,
                amount: profileController.profileModel?.thisWeekEarning,
              ),
              Container(height: 27, width: 1, margin: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeSmall), color: Colors.white),

              _EarningWidget(
                title: 'this_month'.tr,
                amount: profileController.profileModel?.thisMonthEarning,
              ),

            ]),

          ]),
        ),
        const SizedBox(height: Dimensions.paddingSizeDefault),
      ]),
    );
  }
}


class _EarningWidget extends StatelessWidget {
  final String title;
  final double? amount;
  const _EarningWidget({required this.title, required this.amount});

  @override
  Widget build(BuildContext context) {
    return Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(
        title,
        style: robotoRegular.copyWith(fontSize: Dimensions.fontSizeSmall, color: Colors.white),
      ),
      const SizedBox(height: Dimensions.paddingSizeSmall),
      amount != null ? Text(
        PriceConverterHelper.convertPrice(amount),
        style: robotoBold.copyWith(fontSize: Dimensions.fontSizeLarge, color: Colors.white, letterSpacing: 0.32),
        maxLines: 1, overflow: TextOverflow.ellipsis,
      ) : Shimmer(
        duration: const Duration(seconds: 2),
        enabled: amount == null,
        color: Colors.grey[500]!,
        child: Container(height: 20, width: 40, color: Colors.white),
      ),
    ]));
  }
}
