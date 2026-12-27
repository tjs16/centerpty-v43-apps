import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:sixam_mart_store/features/splash/controllers/splash_controller.dart';
import 'package:sixam_mart_store/util/dimensions.dart';
import 'package:sixam_mart_store/util/styles.dart';

/// Overlay on a picked image that is larger than the allowed upload size.
class InvalidImageViewWidget extends StatelessWidget {
  const InvalidImageViewWidget({super.key});

  String get _maxFileSizeText {
    final double maxFileSize = Get.find<SplashController>().configModel!.validationConfig!.maxFileSize;
    if(maxFileSize % 1 == 0) {
      return maxFileSize.toInt().toString();
    }
    return maxFileSize.toString();
  }

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: Container(
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.45),
          borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
          border: Border.all(color: Get.theme.colorScheme.error, width: 1)
        ),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(Icons.error_outline, color: Get.theme.colorScheme.error, size: 28),
          const SizedBox(height: Dimensions.paddingSizeExtraSmall),
          Text(
            '${'max_size'.tr} $_maxFileSizeText MB',
            style: robotoMedium.copyWith(color: Colors.white, fontSize: Dimensions.fontSizeExtraSmall),
            textAlign: TextAlign.center
          ),
        ])
      )
    );
  }
}
