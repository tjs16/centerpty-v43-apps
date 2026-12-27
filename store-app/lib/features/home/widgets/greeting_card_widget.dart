import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:get/get.dart';
import 'package:sixam_mart_store/common/widgets/custom_button_widget.dart';
import 'package:sixam_mart_store/util/dimensions.dart';
import 'package:sixam_mart_store/util/images.dart';
import 'package:sixam_mart_store/util/styles.dart';

class GreetingCardWidget extends StatelessWidget {
  final String? name;
  final VoidCallback onCreateStore;
  const GreetingCardWidget({super.key, required this.name, required this.onCreateStore});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(Dimensions.paddingSizeLarge),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.tertiaryContainer.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(Dimensions.radiusLarge),
        boxShadow: [BoxShadow(color: Colors.grey.withValues(alpha: 0.15), spreadRadius: 1, blurRadius: 5, offset: const Offset(0, 3))],
      ),
      child: Row(children: [
        SvgPicture.asset(Images.createStore, height: 40, width: 40),
        const SizedBox(width: Dimensions.paddingSizeSmall),

        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
          Text(
            (name?.trim().isNotEmpty ?? false) ? '${'welcome'.tr}, ${name!.trim()}' : 'welcome'.tr,
            style: robotoBold.copyWith(fontSize: Dimensions.fontSizeLarge, color: Theme.of(context).textTheme.bodyLarge!.color?.withValues(alpha: 0.8)),
            maxLines: 1, overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: Dimensions.paddingSizeExtraSmall),

          Text(
            'create_your_first_store_and_start_selling'.tr,
            style: robotoRegular.copyWith(fontSize: Dimensions.fontSizeSmall, color: Theme.of(context).disabledColor),
          ),
        ])),
        const SizedBox(width: Dimensions.paddingSizeSmall),

        CustomButtonWidget(
          buttonText: 'create_store'.tr,
          onPressed: onCreateStore,
          takeMinimumWidth: true,
          height: 40,
          fontSize: Dimensions.fontSizeSmall,
          padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeDefault),
        ),
      ]),
    );
  }
}
