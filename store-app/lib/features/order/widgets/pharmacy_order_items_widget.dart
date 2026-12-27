import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:sixam_mart_store/common/widgets/custom_image_widget.dart';
import 'package:sixam_mart_store/features/order/domain/models/order_details_model.dart';
import 'package:sixam_mart_store/features/order/widgets/bogo_order_item_widget.dart';
import 'package:sixam_mart_store/features/order/widgets/bundle_order_item_widget.dart';
import 'package:sixam_mart_store/features/order/widgets/pharmacy_section_card_widget.dart';
import 'package:sixam_mart_store/helper/price_converter_helper.dart';
import 'package:sixam_mart_store/util/dimensions.dart';
import 'package:sixam_mart_store/util/styles.dart';

/// Collapsible "Item Info" section of a pharmacy order. Prescription-offer lines get an
/// "Available Medicine" / "Alternative Medicine" heading wherever the type changes.
class PharmacyOrderItemsWidget extends StatefulWidget {
  final List<OrderDetailsModel> orderDetails;
  const PharmacyOrderItemsWidget({super.key, required this.orderDetails});

  @override
  State<PharmacyOrderItemsWidget> createState() => _PharmacyOrderItemsWidgetState();
}

class _PharmacyOrderItemsWidgetState extends State<PharmacyOrderItemsWidget> {
  bool _isExpanded = true;

  @override
  Widget build(BuildContext context) {
    final List<Object> groupedItems = groupBundleOrderDetails(groupBogoOrderDetails(widget.orderDetails));
    final Color? textColor = Theme.of(context).textTheme.bodyLarge!.color;

    return PharmacySectionCardWidget(divider: false, children: [
      InkWell(
        onTap: () => setState(() => _isExpanded = !_isExpanded),
        child: Row(children: [
          Text('item_info'.tr, style: robotoSemiBold.copyWith(fontSize: Dimensions.fontSizeDefault, color: textColor)),
          const SizedBox(width: Dimensions.paddingSizeExtraSmall),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeExtraSmall, vertical: 2),
            decoration: BoxDecoration(
              color: Theme.of(context).hintColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(Dimensions.radiusLarge),
            ),
            child: Text('${groupedItems.length}', style: robotoMedium.copyWith(fontSize: Dimensions.fontSizeExtraSmall, color: textColor)),
          ),
          const Spacer(),
          Icon(_isExpanded ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down, size: 15, color: textColor),
        ]),
      ),

      if(_isExpanded)
        for(int index = 0; index < groupedItems.length; index++) ...[
          if(index > 0) const PharmacyDividerWidget(),
          _buildItem(context, groupedItems[index], index > 0 ? _prescriptionType(groupedItems[index - 1]) : null),
        ],
    ]);
  }

  /// Prescription type of an entry; a BOGO or bundle group takes it from its first line.
  static String? _prescriptionType(Object item) {
    final OrderDetailsModel? line = item is BogoOrderItemGroup ? [...item.buyItems, ...item.freeItems].firstOrNull
        : item is BundleOrderItemGroup ? item.items.firstOrNull : item as OrderDetailsModel;
    return line?.prescriptionLine?.type;
  }

  Widget _buildItem(BuildContext context, Object item, String? previousType) {
    final String? type = _prescriptionType(item);
    final Widget child = item is BogoOrderItemGroup ? BogoOrderItemWidget(group: item)
        : item is BundleOrderItemGroup ? BundleOrderItemWidget(group: item) : _PharmacyOrderItemRow(line: item as OrderDetailsModel);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      if(type != null && type != previousType) ...[
        Text(
          (type == 'alternative' ? 'alternative_medicine' : 'available_medicine').tr,
          style: robotoSemiBold.copyWith(fontSize: Dimensions.fontSizeSmall, color: Theme.of(context).primaryColor),
        ),
        const SizedBox(height: Dimensions.paddingSizeSmall),
      ],
      child,
    ]);
  }
}

class _PharmacyOrderItemRow extends StatelessWidget {
  final OrderDetailsModel line;
  const _PharmacyOrderItemRow({required this.line});

  @override
  Widget build(BuildContext context) {
    final Color? textColor = Theme.of(context).textTheme.bodyLarge!.color;
    final Color? secondaryColor = textColor?.withValues(alpha: 0.7);
    final bool hasDiscount = (line.discountOnItem ?? 0) > 0;
    final String? alternativeFor = line.prescriptionLine?.alternativeFor;
    // Unit and variation, e.g. "pcs, 500mg"; the server can send a missing variant as "null", "\"\"" or "[]".
    final String unitAndVariant = [
      line.itemDetails?.unitType,
      (line.variation?.isNotEmpty ?? false) ? line.variation!.first.type : line.variant,
    ].where((text) => text != null && text.trim() != 'null' && text.replaceAll(RegExp(r'[\[\]{}"\s,]'), '').isNotEmpty).join(', ');

    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      ClipRRect(
        borderRadius: BorderRadius.circular(Dimensions.radiusSmall),
        child: CustomImageWidget(image: line.itemDetails?.imageFullUrl ?? '', height: 45, width: 45, fit: BoxFit.cover),
      ),
      const SizedBox(width: 12),

      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(
          line.itemDetails?.name ?? '', maxLines: 2, overflow: TextOverflow.ellipsis,
          style: robotoMedium.copyWith(fontSize: Dimensions.fontSizeSmall, color: secondaryColor),
        ),
        const SizedBox(height: Dimensions.paddingSizeExtraSmall),

        Wrap(crossAxisAlignment: WrapCrossAlignment.end, spacing: Dimensions.paddingSizeExtraSmall, children: [
          Text(
            PriceConverterHelper.convertPrice(line.price, discount: line.discountOnItem, discountType: 'amount'),
            style: robotoBold.copyWith(fontSize: Dimensions.fontSizeDefault, color: textColor),
          ),
          if(hasDiscount) Text(
            PriceConverterHelper.convertPrice(line.price),
            style: robotoMedium.copyWith(
              fontSize: Dimensions.fontSizeExtraSmall, color: Theme.of(context).disabledColor,
              decoration: TextDecoration.lineThrough, decorationColor: Theme.of(context).disabledColor,
            ),
          ),
        ]),

        if(unitAndVariant.isNotEmpty) ...[
          const SizedBox(height: Dimensions.paddingSizeExtraSmall),
          Text(unitAndVariant, style: robotoRegular.copyWith(fontSize: Dimensions.fontSizeSmall, color: secondaryColor)),
        ],

        if((line.prescriptionLine?.isAlternative ?? false) && alternativeFor != null && alternativeFor.isNotEmpty) ...[
          const SizedBox(height: Dimensions.paddingSizeExtraSmall),
          Text(
            '${'alternative_for'.tr}: $alternativeFor', maxLines: 2, overflow: TextOverflow.ellipsis,
            style: robotoRegular.copyWith(fontSize: Dimensions.fontSizeSmall, color: Theme.of(context).hintColor),
          ),
        ],
      ])),
      const SizedBox(width: Dimensions.paddingSizeExtraSmall),

      Text('${'quantity'.tr}:', style: robotoRegular.copyWith(fontSize: Dimensions.fontSizeSmall, color: secondaryColor)),
      const SizedBox(width: Dimensions.paddingSizeExtraSmall),
      Text('${line.quantity ?? 0}', style: robotoSemiBold.copyWith(fontSize: Dimensions.fontSizeSmall, color: textColor)),
    ]);
  }
}
