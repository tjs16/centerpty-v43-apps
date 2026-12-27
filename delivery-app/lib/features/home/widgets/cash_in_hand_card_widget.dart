import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:sixam_mart_delivery/features/profile/controllers/profile_controller.dart';
import 'package:sixam_mart_delivery/helper/price_converter_helper.dart';
import 'package:sixam_mart_delivery/helper/route_helper.dart';
import 'package:sixam_mart_delivery/util/dimensions.dart';
import 'package:sixam_mart_delivery/util/images.dart';
import 'package:sixam_mart_delivery/util/styles.dart';

class CashInHandCardWidget extends StatelessWidget {
  final ProfileController profileController;
  const CashInHandCardWidget({super.key, required this.profileController});

  @override
  Widget build(BuildContext context) {

    bool isPayable = profileController.profileModel != null && profileController.profileModel?.showPayNowButton == true;

    return Container(
      width: MediaQuery.sizeOf(context).width,
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
        border: Border.all(color: const Color(0xFF222324).withValues(alpha: 0.1)),
        boxShadow: [BoxShadow(color: Get.isDarkMode ? Colors.white.withValues(alpha: 0.05) : Colors.black.withValues(alpha: 0.05), blurRadius: 4, offset: const Offset(0, 3))],
      ),
      padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeDefault, vertical: Dimensions.paddingSizeExtraLarge),
      margin: const EdgeInsets.only(bottom: Dimensions.paddingSizeDefault, left: Dimensions.paddingSizeDefault, right: Dimensions.paddingSizeDefault),

      child: Column(children: [

        Container(
          width: 56, height: 56, alignment: Alignment.center,
          decoration: BoxDecoration(
            color: const Color(0xFF077648).withValues(alpha: 0.1),
            shape: BoxShape.circle,
          ),
          child: Image.asset(Images.payMoney, height: 30),
        ),
        const SizedBox(height: Dimensions.paddingSizeSmall),

        Text(
          PriceConverterHelper.convertPrice(profileController.profileModel!.cashInHands),
          style: robotoBold.copyWith(fontSize: Dimensions.fontSizeTitle, color: const Color(0xFF222324)),
        ),
        const SizedBox(height: Dimensions.paddingSizeExtraSmall),

        RichText(
          text: TextSpan(
            children: [
              TextSpan(text: 'cash_in_your_hand'.tr, style: robotoRegular.copyWith(fontSize: Dimensions.fontSizeSmall, color: const Color(0xFF4E4F50).withValues(alpha: 0.8))),

              if((profileController.profileModel!.dmMaxMyAccount != null) && (profileController.profileModel!.dmMaxMyAccount! > 0) && (profileController.profileModel!.cashInHands! > profileController.profileModel!.dmMaxMyAccount!))
                TextSpan(text: ' (${'limit_exceeded'.tr})', style: robotoRegular.copyWith(color: const Color(0xFFFF4040), fontSize: Dimensions.fontSizeExtraSmall)),
            ],
          ),
        ),

        if(isPayable) ...[
          const SizedBox(height: Dimensions.paddingSizeLarge),

          Material(
            color: Theme.of(context).primaryColor,
            borderRadius: BorderRadius.circular(Dimensions.radiusSmall),
            child: InkWell(
              borderRadius: BorderRadius.circular(Dimensions.radiusSmall),
              onTap: () => Get.toNamed(RouteHelper.getMyAccountRoute()),
              child: Container(
                width: 85, height: 35, alignment: Alignment.center,
                child: Text('pay_now'.tr, style: robotoMedium.copyWith(fontSize: Dimensions.fontSizeSmall, color: Colors.white)),
              ),
            ),
          ),
        ],

      ]),
    );
  }
}
