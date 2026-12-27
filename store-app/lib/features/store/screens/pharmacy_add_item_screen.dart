import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:sixam_mart_store/common/widgets/custom_app_bar_widget.dart';
import 'package:sixam_mart_store/common/widgets/custom_button_widget.dart';
import 'package:sixam_mart_store/common/widgets/custom_drop_down_button.dart.dart';
import 'package:sixam_mart_store/common/widgets/custom_image_widget.dart';
import 'package:sixam_mart_store/common/widgets/custom_snackbar_widget.dart';
import 'package:sixam_mart_store/common/widgets/custom_text_field_widget.dart';
import 'package:sixam_mart_store/features/auth/controllers/auth_controller.dart';
import 'package:sixam_mart_store/features/category/domain/models/category_model.dart';
import 'package:sixam_mart_store/features/home/controllers/provider_my_stores_controller.dart';
import 'package:sixam_mart_store/features/home/domain/models/provider_my_store_model.dart';
import 'package:sixam_mart_store/features/store/controllers/store_controller.dart';
import 'package:sixam_mart_store/features/store/domain/models/item_model.dart';
import 'package:sixam_mart_store/helper/price_converter_helper.dart';
import 'package:sixam_mart_store/util/dimensions.dart';
import 'package:sixam_mart_store/util/styles.dart';

class PharmacyAddItemScreen extends StatefulWidget {
  /// The gallery medicine being added.
  final Item item;
  const PharmacyAddItemScreen({super.key, required this.item});

  @override
  State<PharmacyAddItemScreen> createState() => _PharmacyAddItemScreenState();
}

class _VariationFields {
  final String name;
  /// The API's variant type: `price_{type}` drops its spaces, so `10 strip` sends `price_10strip`.
  final String type;
  final TextEditingController priceController = TextEditingController();
  final TextEditingController stockController = TextEditingController();
  bool isActive = false;
  _VariationFields(this.name, this.type);
}

class _PharmacyAddItemScreenState extends State<PharmacyAddItemScreen> {
  final TextEditingController _priceController = TextEditingController();
  final TextEditingController _discountController = TextEditingController();
  final TextEditingController _maxQuantityController = TextEditingController();
  final TextEditingController _stockController = TextEditingController();
  late List<_VariationFields> _variations = _fieldsFor(widget.item);
  late Item _item = widget.item;
  bool _isLoadingItem = true;
  bool _isSubmitting = false;
  String? _selectedStoreId;
  List<CategoryModel> _storeCategories = [];
  int? _storeCategoryId;

  bool get _hasVariations => _variations.isNotEmpty;

  /// A variation that is on carries its own price and stock, so the base ones lock.
  bool get _isVariationActive => _variations.any((variation) => variation.isActive);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadGalleryData());
  }

  List<_VariationFields> _fieldsFor(Item item) {
    return (item.variations ?? <Variation>[]).where((variation) => variation.type?.isNotEmpty ?? false)
        .map((variation) => _VariationFields('${item.name ?? ''} ${variation.type}', variation.type!)).toList();
  }

  /// A store that can sell the medicine: pharmacy, and past the admin's review.
  List<ProviderMyStoreModel> get _pharmacyStores => (Get.find<ProviderMyStoresController>().storeList ?? [])
      .where((store) => store.moduleType == 'pharmacy' && store.approvalStatus == 'approved').toList();

  String? get _openStoreId {
    final String? openId = Get.find<AuthController>().selectedStoreId?.toString();
    return _pharmacyStores.any((store) => store.id.toString() == openId) ? openId : null;
  }

  ProviderMyStoreModel? _storeOf(String? id) => _pharmacyStores.firstWhereOrNull((store) => store.id.toString() == id);

  Future<void> _loadGalleryData() async {
    final ProviderMyStoresController storesController = Get.find<ProviderMyStoresController>();
    final Future<Item?> details = Get.find<StoreController>().getGalleryItemDetails(widget.item.id!);
    if(storesController.storeList == null) {
      await storesController.getMyStores();
    }
    final Item? item = await details;
    if(!mounted) {
      return;
    }
    setState(() {
      _isLoadingItem = false;
      // Variations come from the details; if those failed the gallery row still shows the medicine.
      if(item != null) {
        _item = item;
        _disposeVariations();
        _variations = _fieldsFor(item);
      }
    });
    _selectStore(_openStoreId);
  }

  Future<void> _selectStore(String? storeId) async {
    setState(() {
      _selectedStoreId = storeId;
      _storeCategories = [];
      _storeCategoryId = null;
    });
    final ProviderMyStoreModel? store = _storeOf(storeId);
    if(store == null) {
      return;
    }
    final List<CategoryModel>? categories = await Get.find<StoreController>().getCategoriesOfStore(storeId: store.id!, moduleId: store.moduleId);
    // A slower answer for a store the vendor has since left is dropped.
    if(mounted && _selectedStoreId == storeId) {
      setState(() => _storeCategories = categories ?? []);
    }
  }

  String? _validate() {
    if(_storeOf(_selectedStoreId) == null) {
      return 'please_select_store'.tr;
    }
    if(_storeCategories.isNotEmpty && _storeCategoryId == null) {
      return 'please_select_my_category'.tr;
    }
    final double? discount = double.tryParse(_discountController.text.trim());
    if(discount == null) {
      return 'enter_discount'.tr;
    }
    if(discount >= 100) {
      return 'discount_must_be_less_than_100'.tr;
    }
    if(_isVariationActive) {
      if(_variations.any((variation) => variation.isActive && (double.tryParse(variation.priceController.text.trim()) ?? 0) <= 0)) {
        return 'enter_price'.tr;
      }
    } else if((double.tryParse(_priceController.text.trim()) ?? 0) <= 0) {
      return 'enter_price'.tr;
    }
    return null;
  }

  Map<String, dynamic> _buildFields() {
    final String maxQuantity = _maxQuantityController.text.trim();
    final String stock = _stockController.text.trim();
    return {
      'item_id': _item.id,
      'product_gellary': 1,
      'discount': _discountController.text.trim(),
      'discount_type': 'percent',
      if(maxQuantity.isNotEmpty) 'maximum_cart_quantity': maxQuantity,
      if(_storeCategoryId != null) 'store_category_id': _storeCategoryId,
      if(!_isVariationActive) 'price': _priceController.text.trim(),
      if(!_isVariationActive && stock.isNotEmpty) 'current_stock': stock,
      for(final _VariationFields variation in _variations.where((variation) => variation.isActive)) ...{
        'price_${variation.type.replaceAll(' ', '')}': variation.priceController.text.trim(),
        'stock_${variation.type.replaceAll(' ', '')}': variation.stockController.text.trim().isEmpty ? '0' : variation.stockController.text.trim(),
      },
    };
  }

  Future<void> _submit() async {
    final String? error = _validate();
    if(error != null) {
      showCustomSnackBar(error);
      return;
    }
    final ProviderMyStoreModel store = _storeOf(_selectedStoreId)!;
    setState(() => _isSubmitting = true);
    final String? message = await Get.find<StoreController>().addGalleryItem(
      itemId: _item.id!, fields: _buildFields(), storeId: store.id!, moduleId: store.moduleId,
    );
    if(!mounted) {
      return;
    }
    setState(() => _isSubmitting = false);
    if(message != null) {
      // Not Get.back(): with a validation snackbar still open it closes only the snackbar.
      Navigator.of(context).pop();
      showCustomSnackBar(message, isError: false);
    }
  }

  void _disposeVariations() {
    for(final _VariationFields variation in _variations) {
      variation.priceController.dispose();
      variation.stockController.dispose();
    }
  }

  void _reset() {
    _selectStore(_openStoreId);
    setState(() {
      _priceController.clear();
      _discountController.clear();
      _maxQuantityController.clear();
      _stockController.clear();
      for(final _VariationFields variation in _variations) {
        variation.isActive = false;
        variation.priceController.clear();
        variation.stockController.clear();
      }
    });
  }

  @override
  void dispose() {
    _priceController.dispose();
    _discountController.dispose();
    _maxQuantityController.dispose();
    _stockController.dispose();
    _disposeVariations();
    super.dispose();
  }

  BoxDecoration _sectionDecoration(BuildContext context) => BoxDecoration(
    color: Theme.of(context).disabledColor.withValues(alpha: 0.06),
    borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
  );

  Widget _disableable({required bool isEnabled, required Widget child}) {
    return Opacity(opacity: isEnabled ? 1 : 0.5, child: child);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: CustomAppBarWidget(title: 'add_item'.tr),
      body: _isLoadingItem ? const Center(child: CircularProgressIndicator()) : Column(children: [
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(Dimensions.paddingSizeDefault),
            child: Container(
              padding: const EdgeInsets.all(Dimensions.paddingSizeSmall),
              decoration: BoxDecoration(
                color: Theme.of(context).cardColor,
                borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
                boxShadow: const [BoxShadow(color: Colors.black12, spreadRadius: 0, blurRadius: 5)],
              ),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                _itemCard(context),
                const SizedBox(height: Dimensions.paddingSizeDefault),

                Container(
                  padding: const EdgeInsets.all(Dimensions.paddingSizeSmall),
                  decoration: _sectionDecoration(context),
                  child: CustomDropdownButton(
                    isCompact: true,
                    hintText: '${'select_store'.tr} *',
                    backgroundColor: Theme.of(context).cardColor,
                    selectedValue: _selectedStoreId,
                    dropdownMenuItems: _pharmacyStores.map((option) => DropdownMenuItem<String>(
                      value: option.id.toString(),
                      child: Text(option.name ?? '', style: robotoRegular),
                    )).toList(),
                    onChanged: _selectStore,
                  ),
                ),
                // Not in the design, but the API refuses a store with active categories without one.
                if(_storeCategories.isNotEmpty) ...[
                  const SizedBox(height: Dimensions.paddingSizeDefault),
                  Container(
                    padding: const EdgeInsets.all(Dimensions.paddingSizeSmall),
                    decoration: _sectionDecoration(context),
                    child: CustomDropdownButton(
                      isCompact: true,
                      hintText: '${'my_category'.tr} *',
                      backgroundColor: Theme.of(context).cardColor,
                      selectedValue: _storeCategoryId?.toString(),
                      dropdownMenuItems: _storeCategories.map((category) => DropdownMenuItem<String>(
                        value: category.id.toString(),
                        child: Text(category.name ?? '', style: robotoRegular),
                      )).toList(),
                      onChanged: (String? value) => setState(() => _storeCategoryId = int.tryParse(value ?? '')),
                    ),
                  ),
                ],
                const SizedBox(height: Dimensions.paddingSizeDefault),

                _pricingSection(context),

                if(_hasVariations) ...[
                  const SizedBox(height: Dimensions.paddingSizeDefault),
                  _variationsSection(context),
                ],
              ]),
            ),
          ),
        ),

        Container(
          padding: const EdgeInsets.symmetric(vertical: Dimensions.paddingSizeSmall, horizontal: Dimensions.paddingSizeLarge),
          decoration: BoxDecoration(
            color: Theme.of(context).cardColor,
            boxShadow: const [BoxShadow(color: Colors.black12, spreadRadius: 0, blurRadius: 5)],
          ),
          child: Row(children: [
            Expanded(
              child: CustomButtonWidget(
                buttonText: 'reset'.tr,
                onPressed: _reset,
                textColor: Theme.of(context).disabledColor,
                color: Theme.of(context).disabledColor.withAlpha(20),
                borderColor: Theme.of(context).disabledColor.withAlpha(100),
                isBorder: true,
              ),
            ),
            const SizedBox(width: Dimensions.paddingSizeSmall),

            Expanded(
              child: CustomButtonWidget(
                buttonText: 'add'.tr,
                isLoading: _isSubmitting,
                onPressed: _submit,
              ),
            ),
          ]),
        ),
      ]),
    );
  }

  Widget _itemCard(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(Dimensions.paddingSizeSmall),
      decoration: _sectionDecoration(context),
      child: Row(children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(Dimensions.radiusSmall),
          child: CustomImageWidget(image: _item.imageFullUrl ?? '', height: 60, width: 60, fit: BoxFit.cover),
        ),
        const SizedBox(width: Dimensions.paddingSizeSmall),

        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(_item.name ?? '', style: robotoMedium.copyWith(fontSize: Dimensions.fontSizeSmall), maxLines: 1, overflow: TextOverflow.ellipsis),
            const SizedBox(height: Dimensions.paddingSizeExtraSmall),

            Text(
              _item.shortDescription ?? '',
              style: robotoRegular.copyWith(fontSize: Dimensions.fontSizeExtraSmall, color: Theme.of(context).disabledColor),
              maxLines: 1, overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: Dimensions.paddingSizeExtraSmall),

            Text(PriceConverterHelper.convertPrice(_item.price), style: robotoBold.copyWith(fontSize: Dimensions.fontSizeSmall)),
          ]),
        ),
      ]),
    );
  }

  Widget _pricingSection(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(Dimensions.paddingSizeSmall),
      decoration: _sectionDecoration(context),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('pricing_setup'.tr, style: robotoBold.copyWith(fontSize: Dimensions.fontSizeDefault)),
        const SizedBox(height: Dimensions.paddingSizeSmall),

        _disableable(
          isEnabled: !_isVariationActive,
          child: CustomTextFieldWidget(
            hintText: 'selling_price'.tr,
            labelText: 'selling_price'.tr,
            required: true,
            controller: _priceController,
            isAmount: true,
            isEnabled: !_isVariationActive,
          ),
        ),
        const SizedBox(height: Dimensions.paddingSizeSmall),

        CustomTextFieldWidget(
          hintText: 'discount'.tr,
          labelText: 'discount'.tr,
          required: true,
          controller: _discountController,
          isAmount: true,
          suffixChild: Container(
            width: 45,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: Theme.of(context).disabledColor.withValues(alpha: 0.1),
              borderRadius: const BorderRadius.horizontal(right: Radius.circular(Dimensions.radiusDefault)),
            ),
            child: Text('%', style: robotoRegular),
          ),
        ),
        const SizedBox(height: Dimensions.paddingSizeSmall),

        CustomTextFieldWidget(
          hintText: 'maximum_purchase_quantity_limit'.tr,
          labelText: 'maximum_purchase_quantity_limit'.tr,
          controller: _maxQuantityController,
          isNumber: true,
        ),
        const SizedBox(height: Dimensions.paddingSizeSmall),

        _disableable(
          isEnabled: !_isVariationActive,
          child: CustomTextFieldWidget(
            hintText: 'total_stock'.tr,
            labelText: 'total_stock'.tr,
            controller: _stockController,
            isNumber: true,
            isEnabled: !_isVariationActive,
          ),
        ),
      ]),
    );
  }

  Widget _variationsSection(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(Dimensions.paddingSizeSmall),
      decoration: _sectionDecoration(context),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('variations_setup'.tr, style: robotoBold.copyWith(fontSize: Dimensions.fontSizeDefault)),
        const SizedBox(height: Dimensions.paddingSizeSmall),

        for(int index = 0; index < _variations.length; index++) ...[
          if(index > 0) const Divider(height: Dimensions.paddingSizeLarge),
          _variationCard(context, _variations[index]),
        ],
      ]),
    );
  }

  Widget _variationCard(BuildContext context, _VariationFields variation) {
    return Container(
      padding: const EdgeInsets.all(Dimensions.paddingSizeDefault),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
      ),
      child: Column(children: [
        Row(children: [
          Expanded(child: Text(variation.name, style: robotoRegular)),

          SizedBox(
            height: 20,
            child: Transform.scale(
              scale: 0.7,
              child: CupertinoSwitch(
                value: variation.isActive,
                activeTrackColor: Theme.of(context).primaryColor,
                onChanged: (bool value) => setState(() {
                  variation.isActive = value;
                  if(value) {
                    _priceController.clear();
                    _stockController.clear();
                  }
                }),
              ),
            ),
          ),
        ]),

        if(variation.isActive) ...[
          const Divider(height: Dimensions.paddingSizeExtraLarge),

          CustomTextFieldWidget(
            hintText: 'selling_price'.tr,
            labelText: 'selling_price'.tr,
            required: true,
            controller: variation.priceController,
            isAmount: true,
          ),
          const SizedBox(height: Dimensions.paddingSizeSmall),

          CustomTextFieldWidget(
            hintText: 'total_stock'.tr,
            labelText: 'total_stock'.tr,
            controller: variation.stockController,
            isNumber: true,
          ),
        ],
      ]),
    );
  }
}
