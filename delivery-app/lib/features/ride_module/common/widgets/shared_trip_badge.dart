import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:sixam_mart_delivery/util/dimensions.dart';
import 'package:sixam_mart_delivery/util/styles.dart';

class SharedTripBadge extends StatelessWidget {
  final String? label;
  /// Left unset the label takes the body colour, which is what the request card wants.
  final Color? labelColor;
  const SharedTripBadge({super.key, this.label, this.labelColor});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeExtraSmall, vertical: Dimensions.paddingSizeExtraSmall),
      decoration: BoxDecoration(
        color: const Color(0xFFF0F2F5),
        borderRadius: BorderRadius.circular(Dimensions.radiusSmall),
      ),
      child: Text(label ?? 'shared_trip'.tr, style: robotoMedium.copyWith(fontSize: Dimensions.fontSizeExtraSmall, color: labelColor ?? const Color(0xFF222324))),
    );
  }
}