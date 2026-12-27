import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:sixam_mart_store/common/widgets/confirmation_bottom_sheet_widget.dart';
import 'package:sixam_mart_store/common/widgets/custom_button_widget.dart';
import 'package:sixam_mart_store/features/disbursement/controllers/disbursement_controller.dart';
import 'package:sixam_mart_store/util/dimensions.dart';
import 'package:sixam_mart_store/util/styles.dart';

class ConfirmDialogWidget extends StatelessWidget {
  final int id;
  const ConfirmDialogWidget({super.key, required this.id, });

  @override
  Widget build(BuildContext context) {
    return GetBuilder<DisbursementController>(
      builder: (disbursementController) {
        return ConfirmationSheetFrame(
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(
              'are_you_sure_to_delete_this_method'.tr, textAlign: TextAlign.center,
              style: robotoMedium.copyWith(fontSize: Dimensions.fontSizeLarge),
            ),

          ]),
          header: Icon(Icons.error_outlined, color: Theme.of(context).colorScheme.error, size: 60),
          footer: !disbursementController.isDeleteLoading ? Row(children: [
            Expanded(
              child: CustomButtonWidget(
                buttonText: 'cancel'.tr,
                color: Theme.of(context).disabledColor,
                onPressed: () => Get.back(),
              ),
            ),
            const SizedBox(width: Dimensions.paddingSizeSmall),

            Expanded(
              child: CustomButtonWidget(
                buttonText: 'ok'.tr,
                onPressed: () => disbursementController.deleteMethod(id),
              ),
            ),
          ]) : const Center(child: CircularProgressIndicator()),
        );
      },
    );
  }
}
