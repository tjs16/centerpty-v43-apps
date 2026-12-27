import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:sixam_mart_store/features/order/widgets/pharmacy_section_card_widget.dart';
import 'package:sixam_mart_store/features/order/widgets/uploaded_prescription_bottom_sheet_widget.dart';
import 'package:sixam_mart_store/util/dimensions.dart';
import 'package:sixam_mart_store/util/styles.dart';

/// "Prescription" section (same as the user app's pharmacy order details): a banner saying the prescription was
/// uploaded, whose View opens the uploaded-prescription sheet.
class PharmacyPrescriptionImagesWidget extends StatelessWidget {
  final List<String> images;
  const PharmacyPrescriptionImagesWidget({super.key, required this.images});

  @override
  Widget build(BuildContext context) {
    final Color accentColor = Theme.of(context).colorScheme.tertiary;

    return PharmacySectionCardWidget(title: 'prescription'.tr, divider: false, children: [
      Container(
        width: double.infinity,
        padding: const EdgeInsets.all(Dimensions.paddingSizeDefault),
        decoration: BoxDecoration(
          color: Theme.of(context).disabledColor.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
        ),
        child: Row(children: [
          Icon(Icons.description_outlined, size: 20, color: accentColor),
          const SizedBox(width: Dimensions.paddingSizeSmall),
          Flexible(child: Text('prescription_has_been_uploaded'.tr, style: robotoRegular.copyWith(fontSize: Dimensions.fontSizeDefault))),
          const SizedBox(width: Dimensions.paddingSizeExtraSmall),
          InkWell(
            onTap: () => UploadedPrescriptionBottomSheetWidget.show(context, images),
            child: Text('view'.tr, style: robotoMedium.copyWith(fontSize: Dimensions.fontSizeDefault, color: accentColor)),
          ),
        ]),
      ),
    ]);
  }
}
