import 'package:sixam_mart_store/common/widgets/custom_bottom_sheet_widget.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_switch/flutter_switch.dart';
import 'package:get/get.dart';
import 'package:sixam_mart_store/common/widgets/confirmation_bottom_sheet_widget.dart';
import 'package:sixam_mart_store/common/widgets/custom_button_widget.dart';
import 'package:sixam_mart_store/common/widgets/custom_image_widget.dart';
import 'package:sixam_mart_store/common/widgets/custom_snackbar_widget.dart';
import 'package:sixam_mart_store/features/profile/controllers/profile_controller.dart';
import 'package:sixam_mart_store/features/splash/controllers/splash_controller.dart';
import 'package:sixam_mart_store/features/store/controllers/store_controller.dart';
import 'package:sixam_mart_store/features/store/domain/models/item_model.dart';
import 'package:sixam_mart_store/features/store/domain/models/suitable_tag_model.dart';
import 'package:sixam_mart_store/features/store/widgets/variation_view_widget.dart';
import 'package:sixam_mart_store/helper/price_converter_helper.dart';
import 'package:sixam_mart_store/helper/route_helper.dart';
import 'package:sixam_mart_store/util/dimensions.dart';
import 'package:sixam_mart_store/util/images.dart';
import 'package:sixam_mart_store/util/styles.dart';

/// Item Details for a pharmacy store, as the pharmacy design draws it: the medicine's
/// information and specification, its description and alternatives, then Delete and Edit.
class PharmacyItemDetailsView extends StatefulWidget {
  final Item item;
  /// Called once the edit form closes, so the details can be fetched again.
  final VoidCallback onEdited;
  const PharmacyItemDetailsView({super.key, required this.item, required this.onEdited});

  @override
  State<PharmacyItemDetailsView> createState() => _PharmacyItemDetailsViewState();
}

class _PharmacyItemDetailsViewState extends State<PharmacyItemDetailsView> {
  static const int _descriptionPreviewLength = 250;
  bool _showFullDescription = false;
  late final TapGestureRecognizer _seeMoreRecognizer = TapGestureRecognizer()
    ..onTap = () => setState(() => _showFullDescription = !_showFullDescription);

  @override
  void dispose() {
    _seeMoreRecognizer.dispose();
    super.dispose();
  }

  Item get item => widget.item;

  @override
  Widget build(BuildContext context) {
    return GetBuilder<StoreController>(builder: (storeController) {
      return Column(children: [
        Expanded(child: SingleChildScrollView(
          padding: const EdgeInsets.all(Dimensions.paddingSizeDefault),
          physics: const BouncingScrollPhysics(),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [

            _headerCard(context),
            const SizedBox(height: Dimensions.paddingSizeDefault),

            _statusCard(context, storeController),
            const SizedBox(height: Dimensions.paddingSizeDefault),

            ..._section(context, 'item_information'.tr, _informationRows()),
            ..._section(context, 'specification'.tr, _specificationRows(storeController)),

            VariationViewWidget(item: item, stock: Get.find<SplashController>().configModel!.moduleConfig!.module!.stock),
            if(item.variations?.isNotEmpty ?? false) const SizedBox(height: Dimensions.paddingSizeDefault),

            if(item.description?.trim().isNotEmpty ?? false) ...[
              _card(context, title: 'item_description'.tr, child: _description(context)),
              const SizedBox(height: Dimensions.paddingSizeDefault),
            ],

            if(item.alternatives?.isNotEmpty ?? false)
              _card(context, title: 'alternative_medicine'.tr, child: Column(children: [
                for(int index = 0; index < item.alternatives!.length; index++) ...[
                  if(index > 0) const SizedBox(height: Dimensions.paddingSizeSmall),
                  _alternativeTile(context, item.alternatives![index]),
                ],
              ])),
          ]),
        )),

        _bottomBar(context, storeController),
      ]);
    });
  }

  Widget _headerCard(BuildContext context) {
    final Color? textColor = Theme.of(context).textTheme.bodyLarge?.color;
    final Color? secondaryColor = textColor?.withValues(alpha: 0.7);
    final bool hasDiscount = (item.discount ?? 0) > 0;

    return _card(context, child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      InkWell(
        onTap: () => Get.toNamed(RouteHelper.getItemImagesRoute(item)),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(Dimensions.radiusSmall),
          child: CustomImageWidget(image: '${item.imageFullUrl}', height: 75, width: 75, fit: BoxFit.cover),
        ),
      ),
      const SizedBox(width: Dimensions.paddingSizeSmall),

      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(item.name ?? '', maxLines: 2, overflow: TextOverflow.ellipsis, style: robotoMedium.copyWith(fontSize: Dimensions.fontSizeSmall)),
        if(item.shortDescription?.trim().isNotEmpty ?? false) ...[
          const SizedBox(height: 2),
          Text(
            item.shortDescription!.trim(), maxLines: 2, overflow: TextOverflow.ellipsis,
            style: robotoRegular.copyWith(fontSize: Dimensions.fontSizeSmall, color: secondaryColor),
          ),
        ],
        const SizedBox(height: Dimensions.paddingSizeExtraSmall),

        Text.rich(TextSpan(children: [
          TextSpan(text: '${'price'.tr}: ', style: robotoRegular.copyWith(fontSize: Dimensions.fontSizeSmall, color: secondaryColor)),
          TextSpan(
            text: PriceConverterHelper.convertPrice(item.price, discount: item.discount, discountType: item.discountType),
            style: robotoMedium.copyWith(fontSize: Dimensions.fontSizeSmall, color: textColor),
          ),
          if(hasDiscount) TextSpan(
            text: '  ${PriceConverterHelper.convertPrice(item.price)}',
            style: robotoRegular.copyWith(fontSize: Dimensions.fontSizeExtraSmall, color: secondaryColor, decoration: TextDecoration.lineThrough),
          ),
        ]), maxLines: 1, overflow: TextOverflow.ellipsis),

        if(hasDiscount) Text.rich(TextSpan(children: [
          TextSpan(text: '${'discount'.tr}: ', style: robotoRegular.copyWith(fontSize: Dimensions.fontSizeSmall, color: secondaryColor)),
          TextSpan(
            text: item.discountType == 'percent' ? '${_trimNumber(item.discount!)}%' : PriceConverterHelper.convertPrice(item.discount),
            style: robotoRegular.copyWith(fontSize: Dimensions.fontSizeSmall, color: textColor),
          ),
        ])),
      ])),
    ]));
  }

  /// The listing's own show/hide and recommended switches: the design has no place for them, but they still work for pharmacy.
  Widget _statusCard(BuildContext context, StoreController storeController) {
    Widget toggle(String title, bool value, VoidCallback onToggle) {
      return Row(children: [
        Expanded(child: Text(title, style: robotoMedium.copyWith(fontSize: Dimensions.fontSizeDefault))),
        FlutterSwitch(
          width: 50, height: 25, valueFontSize: Dimensions.fontSizeExtraSmall, showOnOff: true,
          activeColor: Theme.of(context).primaryColor,
          value: value, onToggle: (_) => onToggle(),
        ),
      ]);
    }

    return _card(context, child: Column(children: [
      toggle('available'.tr, storeController.isAvailable, () => storeController.toggleAvailable(item.id)),
      const SizedBox(height: Dimensions.paddingSizeSmall),
      toggle('recommended'.tr, storeController.isRecommended, () => storeController.toggleRecommendedProduct(item.id)),
    ]));
  }

  List<MapEntry<String, String?>> _informationRows() {
    String? categoryAt(int position) => item.categoryIds?.firstWhereOrNull((category) => category.position == position)?.name;
    return [
      MapEntry('unit'.tr, item.unitType),
      MapEntry('unit_value'.tr, item.unitValue),
      MapEntry('stock'.tr, item.stock?.toString()),
      MapEntry('main_category'.tr, categoryAt(1)),
      MapEntry('main_sub_category'.tr, categoryAt(2)),
    ];
  }

  List<MapEntry<String, String?>> _specificationRows(StoreController storeController) {
    String? nameOf(List<SuitableTagModel>? list, int? id) => id == null ? null : list?.firstWhereOrNull((entry) => entry.id == id)?.name;
    String? yesNo(int? value) => value == null ? null : (value == 1 ? 'yes'.tr : 'no'.tr);
    final List<String> genericNames = (item.genericName ?? []).whereType<String>().where((name) => name.trim().isNotEmpty).toList();
    return [
      MapEntry('strength'.tr, item.strength),
      MapEntry('suitable_for'.tr, nameOf(storeController.suitableTagList, item.conditionId)),
      MapEntry('manufacturer'.tr, item.manufacturer),
      MapEntry('medicine_form'.tr, nameOf(storeController.medicineFormList, item.medicineFormId)),
      MapEntry('generic_name'.tr, genericNames.isEmpty ? null : genericNames.join(', ')),
      MapEntry('basic_medicine'.tr, yesNo(item.isBasicMedicine)),
      MapEntry('prescription_required'.tr, yesNo(item.isPrescriptionRequired)),
    ];
  }

  /// A card of label : value rows; rows without a value are left out, and so is a card left empty.
  List<Widget> _section(BuildContext context, String title, List<MapEntry<String, String?>> rows) {
    final List<MapEntry<String, String?>> filled = rows.where((row) => row.value?.trim().isNotEmpty ?? false).toList();
    if(filled.isEmpty) {
      return [];
    }
    final TextStyle style = robotoRegular.copyWith(fontSize: Dimensions.fontSizeSmall, color: Theme.of(context).textTheme.bodyLarge?.color);
    return [
      _card(context, title: title, child: Column(children: [
        for(int index = 0; index < filled.length; index++) ...[
          if(index > 0) const SizedBox(height: Dimensions.paddingSizeSmall),
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            SizedBox(width: 93, child: Text(filled[index].key, style: style)),
            SizedBox(width: 10, child: Text(':', style: style)),
            const SizedBox(width: Dimensions.paddingSizeExtraSmall),
            Expanded(child: Text(filled[index].value!.trim(), style: style)),
          ]),
        ],
      ])),
      const SizedBox(height: Dimensions.paddingSizeDefault),
    ];
  }

  Widget _description(BuildContext context) {
    final String description = item.description!.trim();
    final bool isLong = description.length > _descriptionPreviewLength;
    final TextStyle style = robotoRegular.copyWith(
      fontSize: Dimensions.fontSizeSmall, height: 1.65, color: Theme.of(context).textTheme.bodyLarge?.color?.withValues(alpha: 0.7),
    );

    return Text.rich(TextSpan(style: style, children: [
      TextSpan(text: isLong && !_showFullDescription ? '${description.substring(0, _descriptionPreviewLength).trimRight()}...' : description),
      if(isLong) TextSpan(
        text: _showFullDescription ? ' ${'see_less'.tr}' : 'see_more'.tr,
        recognizer: _seeMoreRecognizer,
        style: robotoMedium.copyWith(fontSize: Dimensions.fontSizeSmall, color: Theme.of(context).colorScheme.tertiary),
      ),
    ]));
  }

  Widget _alternativeTile(BuildContext context, Item alternative) {
    final Color? textColor = Theme.of(context).textTheme.bodyLarge?.color;
    final String subtitle = (alternative.shortDescription?.trim().isNotEmpty ?? false) ? alternative.shortDescription!.trim() : '';

    return Container(
      padding: const EdgeInsets.all(Dimensions.paddingSizeSmall),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(Dimensions.radiusMedium),
        border: Border.all(color: Theme.of(context).disabledColor.withValues(alpha: 0.2)),
      ),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(Dimensions.radiusSmall),
          child: CustomImageWidget(image: '${alternative.imageFullUrl}', height: 44, width: 44, fit: BoxFit.cover),
        ),
        const SizedBox(width: Dimensions.paddingSizeSmall - 2),

        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(alternative.name ?? '', maxLines: 1, overflow: TextOverflow.ellipsis, style: robotoMedium.copyWith(fontSize: Dimensions.fontSizeSmall)),
          if(subtitle.isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(
              subtitle, maxLines: 1, overflow: TextOverflow.ellipsis,
              style: robotoRegular.copyWith(fontSize: Dimensions.fontSizeExtraSmall, color: textColor?.withValues(alpha: 0.7)),
            ),
          ],
          if(alternative.stock != null) ...[
            const SizedBox(height: Dimensions.paddingSizeExtraSmall),
            Text.rich(TextSpan(children: [
              TextSpan(text: '${'stock_qty'.tr}  ', style: robotoRegular.copyWith(fontSize: Dimensions.fontSizeExtraSmall, color: textColor?.withValues(alpha: 0.7))),
              TextSpan(text: '${alternative.stock}', style: robotoRegular.copyWith(fontSize: Dimensions.fontSizeExtraSmall, color: textColor)),
            ])),
          ],
        ])),
      ]),
    );
  }

  Widget _bottomBar(BuildContext context, StoreController storeController) {
    final Color? textColor = Theme.of(context).textTheme.bodyLarge?.color;
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        boxShadow: [BoxShadow(color: Theme.of(context).shadowColor.withValues(alpha: 0.05), blurRadius: 5, offset: const Offset(0, -4))],
      ),
      padding: const EdgeInsets.all(Dimensions.paddingSizeDefault),
      child: Row(children: [
        Expanded(child: CustomButtonWidget(
          height: 40, radius: Dimensions.radiusSmall,
          color: Theme.of(context).colorScheme.error.withValues(alpha: 0.1),
          isBorder: true, borderColor: textColor?.withValues(alpha: 0.1),
          textColor: textColor?.withValues(alpha: 0.6),
          buttonText: 'delete'.tr,
          onPressed: () => _whenItemSectionOn(() => showCustomBottomSheet(child: ConfirmationBottomSheetWidget(
            icon: Images.warning, description: 'are_you_sure_want_to_delete_this_product'.tr,
            // Closes the dialog and this page, then refreshes My Items.
            onYesPressed: () => storeController.deleteItem(item.id),
          ))),
        )),
        const SizedBox(width: Dimensions.paddingSizeSmall),

        Expanded(child: CustomButtonWidget(
          height: 40, radius: Dimensions.radiusSmall,
          buttonText: 'edit'.tr,
          onPressed: () => _whenItemSectionOn(() => Get.toNamed(RouteHelper.getAddItemRoute(item))?.then((_) => widget.onEdited())),
        )),
      ]),
    );
  }

  void _whenItemSectionOn(VoidCallback action) {
    if(Get.find<ProfileController>().profileModel!.stores!.itemSection!) {
      action();
    }else {
      showCustomSnackBar('this_feature_is_blocked_by_admin'.tr);
    }
  }

  Widget _card(BuildContext context, {String? title, required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(Dimensions.paddingSizeSmall, Dimensions.paddingSizeSmall, Dimensions.paddingSizeSmall, Dimensions.paddingSizeLarge),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
        boxShadow: [BoxShadow(color: Theme.of(context).shadowColor.withValues(alpha: 0.05), blurRadius: 4, offset: const Offset(0, 3))],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if(title != null) ...[
          Text(title, style: robotoMedium.copyWith(fontSize: Dimensions.fontSizeDefault)),
          const SizedBox(height: Dimensions.paddingSizeSmall),
        ],
        child,
      ]),
    );
  }

  String _trimNumber(double value) => value == value.roundToDouble() ? value.toInt().toString() : value.toString();
}
