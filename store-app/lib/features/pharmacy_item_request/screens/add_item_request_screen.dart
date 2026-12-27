import 'dart:io';

import 'package:dotted_border/dotted_border.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter/material.dart';
import 'package:sixam_mart_store/common/models/config_model.dart';
import 'package:sixam_mart_store/common/widgets/custom_app_bar_widget.dart';
import 'package:sixam_mart_store/common/widgets/custom_asset_image_widget.dart';
import 'package:sixam_mart_store/common/widgets/custom_button_widget.dart';
import 'package:sixam_mart_store/common/widgets/custom_drop_down_button.dart.dart';
import 'package:sixam_mart_store/common/widgets/custom_image_widget.dart';
import 'package:sixam_mart_store/common/widgets/custom_snackbar_widget.dart';
import 'package:sixam_mart_store/common/widgets/custom_text_field_widget.dart';
import 'package:sixam_mart_store/common/widgets/custom_tool_tip_widget.dart';
import 'package:sixam_mart_store/features/ai/controllers/ai_controller.dart';
import 'package:sixam_mart_store/features/ai/domain/models/other_data_model.dart';
import 'package:sixam_mart_store/features/ai/widgets/ai_generator_bottom_sheet.dart';
import 'package:sixam_mart_store/features/ai/widgets/animated_border_container.dart';
import 'package:sixam_mart_store/features/category/controllers/category_controller.dart';
import 'package:sixam_mart_store/features/category/domain/models/category_model.dart';
import 'package:sixam_mart_store/features/pharmacy_item_request/controllers/item_request_controller.dart';
import 'package:sixam_mart_store/features/pharmacy_item_request/domain/models/item_request_body.dart';
import 'package:sixam_mart_store/features/pharmacy_item_request/widgets/alternative_medicine_bottom_sheet.dart';
import 'package:sixam_mart_store/features/profile/domain/models/profile_model.dart';
import 'package:sixam_mart_store/features/splash/controllers/splash_controller.dart';
import 'package:sixam_mart_store/features/store/controllers/store_controller.dart';
import 'package:sixam_mart_store/features/store/domain/models/item_model.dart';
import 'package:sixam_mart_store/features/store/widgets/add_item_section_header_widget.dart';
import 'package:sixam_mart_store/features/store/widgets/add_item_section_selector_widget.dart';
import 'package:sixam_mart_store/features/store/widgets/attribute_view_widget.dart';
import 'package:sixam_mart_store/features/store/widgets/item_meta_data_widget.dart';
import 'package:sixam_mart_store/features/store/widgets/product_video_widget.dart';
import 'package:sixam_mart_store/helper/price_converter_helper.dart';
import 'package:sixam_mart_store/util/debouncer.dart';
import 'package:sixam_mart_store/util/dimensions.dart';
import 'package:sixam_mart_store/util/images.dart';
import 'package:sixam_mart_store/util/styles.dart';

/// A pharmacy store asks the admin to add a medicine that isn't in the item gallery.
class AddItemRequestScreen extends StatefulWidget {
  const AddItemRequestScreen({super.key});

  @override
  State<AddItemRequestScreen> createState() => _AddItemRequestScreenState();
}

class _AddItemRequestScreenState extends State<AddItemRequestScreen>
    with TickerProviderStateMixin {
  /// The first tab is the default text; each language after it can override it.
  late final List<String> _languageTitles = [
    'default'.tr,
    ...(Get.find<SplashController>().configModel!.language ?? <Language>[]).map(
      (language) => language.value ?? '',
    ),
  ];
  /// One entry per tab for the AI: the Default tab generates in the first language.
  late final List<Language> _aiLanguages = [
    Language(key: Get.find<SplashController>().configModel!.language?.firstOrNull?.key ?? 'en', value: 'default'.tr),
    ...(Get.find<SplashController>().configModel!.language ?? <Language>[]),
  ];
  late final TabController _tabController = TabController(
    length: _languageTitles.length,
    vsync: this,
  );
  late final List<TextEditingController> _nameControllers = _languageTitles
      .map((_) => TextEditingController())
      .toList();
  late final List<TextEditingController> _shortDescriptionControllers =
      _languageTitles.map((_) => TextEditingController()).toList();
  late final List<TextEditingController> _descriptionControllers =
      _languageTitles.map((_) => TextEditingController()).toList();
  final TextEditingController _strengthController = TextEditingController();
  final TextEditingController _manufacturerController = TextEditingController();
  final TextEditingController _genericNameController = TextEditingController();
  String? _suitableForId;
  bool _isBasicMedicine = false;
  bool _isPrescriptionRequired = false;
  XFile? _thumbnail;
  final TextEditingController _unitValueController = TextEditingController();
  final TextEditingController _priceController = TextEditingController();
  final TextEditingController _discountController = TextEditingController();
  final TextEditingController _maxOrderQuantityController =
      TextEditingController();
  final TextEditingController _stockController = TextEditingController();
  String? _unitId;
  int _section = 0;
  List<Item> _alternatives = [];
  final TextEditingController _tagController = TextEditingController();
  final List<XFile> _additionalImages = [];
  XFile? _sizeGuideline;
  final TextEditingController _metaTitleController = TextEditingController();
  final TextEditingController _metaDescriptionController = TextEditingController();
  final FocusNode _metaTitleNode = FocusNode();
  final FocusNode _metaDescriptionNode = FocusNode();
  final TextEditingController _maxSnippetController = TextEditingController();
  final TextEditingController _maxVideoPreviewController = TextEditingController();
  final Debouncer _metaImagePickDebouncer = Debouncer();
  final Debouncer _aiTitleDescDebouncer = Debouncer();
  final Debouncer _aiOtherDataDebouncer = Debouncer();
  final Debouncer _aiVariationDebouncer = Debouncer();

  bool get _vatTaxEnable =>
      Get.find<SplashController>().configModel!.systemTaxType ==
          'product_wise' &&
      !(Get.find<SplashController>().configModel!.systemTaxIncludeStatus ??
          false);
  bool get _hasStock =>
      Get.find<SplashController>().configModel!.moduleConfig!.module!.stock ??
      false;

  /// A new key rebuilds the video widget, which keeps its typed link in its own state.
  int _videoGeneration = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Get.find<CategoryController>().initCategoryData(null);
      Get.find<StoreController>().getSuitableTagList(null);
      Get.find<StoreController>().getAttributeList(null);
      if (_vatTaxEnable) {
        Get.find<StoreController>().getVatTaxList();
      }
      Get.find<StoreController>().clearVatTax();
      Get.find<StoreController>().setDiscountTypeIndex(0, false);
      Get.find<StoreController>().initializeMetaData(null);
      Get.find<StoreController>().setTag(null, isClear: true);
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    for (final TextEditingController controller in [
      ..._nameControllers,
      ..._shortDescriptionControllers,
      ..._descriptionControllers,
      _strengthController,
      _manufacturerController,
      _genericNameController,
      _unitValueController,
      _priceController,
      _discountController,
      _maxOrderQuantityController,
      _stockController,
      _tagController,
      _metaTitleController,
      _metaDescriptionController,
      _maxSnippetController,
      _maxVideoPreviewController,
    ]) {
      controller.dispose();
    }
    _metaTitleNode.dispose();
    _metaDescriptionNode.dispose();
    _metaImagePickDebouncer.dispose();
    _aiTitleDescDebouncer.dispose();
    _aiOtherDataDebouncer.dispose();
    _aiVariationDebouncer.dispose();
    super.dispose();
  }

  /// Uses the AI's short description, like the name and long one. Without it, an empty field
  /// is seeded from the long description. Either is cut to the field's 300 characters.
  void _fillShortDescription(int index) {
    final String aiShortDescription = Get.find<AiController>().titleDesModel?.shortDescription?.trim() ?? '';
    final String description = _descriptionControllers[index].text.trim();
    final String text = aiShortDescription.isNotEmpty ? aiShortDescription
        : _shortDescriptionControllers[index].text.trim().isEmpty ? description : '';
    if(text.isNotEmpty) {
      _shortDescriptionControllers[index].text = text.length > 300 ? text.substring(0, 300) : text;
    }
  }

  /// The pharmacy fields this screen keeps itself; the shared ones (category, my category,
  /// tax, price, tags) are already filled by StoreController.generateAndSetOtherData.
  void _applyPharmacyAiData() {
    final Data? data = Get.find<AiController>().otherDataModel?.generalData?.data;
    if(data == null || !mounted) {
      return;
    }
    final StoreController storeController = Get.find<StoreController>();
    setState(() {
      if(data.strength?.isNotEmpty ?? false) {
        _strengthController.text = data.strength!;
      }
      if(data.genericNames?.isNotEmpty ?? false) {
        _genericNameController.text = data.genericNames!.first;
      }
      if(storeController.suitableTagList?.any((tag) => tag.id == data.conditionId) ?? false) {
        _suitableForId = data.conditionId.toString();
      }
      if(storeController.unitList?.any((unit) => unit.id == data.unitId) ?? false) {
        _unitId = data.unitId.toString();
      }
      _isBasicMedicine = data.isBasicMedicine ?? _isBasicMedicine;
      _isPrescriptionRequired = data.isPrescriptionRequired ?? _isPrescriptionRequired;
    });
  }

  /// The default tab's name and description for the AI, or null after telling the vendor
  /// which is missing. The long description is preferred; the required short one stands in.
  (String, String)? _aiTitleAndDescription() {
    final String title = _nameControllers.first.text.trim();
    final String longDescription = _descriptionControllers.first.text.trim();
    final String description = longDescription.isNotEmpty ? longDescription : _shortDescriptionControllers.first.text.trim();
    if (title.isEmpty) {
      showCustomSnackBar('item_name_required'.tr);
      return null;
    }
    if (description.isEmpty) {
      showCustomSnackBar('description_required'.tr);
      return null;
    }
    return (title, description);
  }

  /// A picked image within the size limit, or null.
  Future<XFile?> _pickImage() async {
    final XFile? file = await ImagePicker().pickImage(
      source: ImageSource.gallery,
    );
    if (file == null || !mounted) {
      return null;
    }
    final double maxFileSize =
        Get.find<SplashController>().configModel!.validationConfig!.maxFileSize;
    if (await file.length() > maxFileSize * 1024 * 1024) {
      showCustomSnackBar(
        'image_size_exceeds'.trParams({'size': maxFileSize.toString()}),
      );
      return null;
    }
    return file;
  }

  Future<void> _addAdditionalImage() async {
    final int maxCount = Get.find<SplashController>()
        .configModel!
        .validationConfig!
        .maxUploadFileCount;
    if (_additionalImages.length >= maxCount) {
      showCustomSnackBar(
        'maximum_image_limit_is'.trParams({'count': maxCount.toString()}),
      );
      return;
    }
    final XFile? file = await _pickImage();
    if (file != null && mounted) {
      setState(() => _additionalImages.add(file));
    }
  }

  void _addTag() {
    final String tag = _tagController.text.trim();
    final StoreController storeController = Get.find<StoreController>();
    if (tag.isNotEmpty && !storeController.tagList.contains(tag)) {
      storeController.setTag(tag);
    }
    _tagController.clear();
  }

  List<CategoryModel> _activeStoreCategories(
    CategoryController categoryController,
  ) {
    return (categoryController.myCategories ?? [])
        .where((category) => category.status != 0)
        .toList();
  }

  String? _validate(CategoryController categoryController) {
    if (_nameControllers.first.text.trim().isEmpty) {
      return 'enter_item_name'.tr;
    }
    if (_shortDescriptionControllers.first.text.trim().isEmpty) {
      return 'enter_short_description'.tr;
    }
    if (categoryController.selectedCategoryID == null) {
      return 'select_a_category'.tr;
    }
    if ((categoryController.subCategoryList?.isNotEmpty ?? false) &&
        categoryController.selectedSubCategoryID == null) {
      return 'select_a_category'.tr;
    }
    if (_activeStoreCategories(categoryController).isNotEmpty &&
        categoryController.selectedMyCategoryID == null) {
      return 'please_select_my_category'.tr;
    }
    if (_strengthController.text.trim().isEmpty) {
      return 'enter_strength'.tr;
    }
    if (_vatTaxEnable &&
        Get.find<StoreController>().selectedVatTaxIdList.isEmpty) {
      return 'select_vat_tax'.tr;
    }
    if (_thumbnail == null) {
      return 'upload_item_thumbnail_image'.tr;
    }
    return null;
  }

  void _validateDiscount() {
    final double price = double.tryParse(_priceController.text.trim()) ?? 0.0;
    final double discount =
        double.tryParse(_discountController.text.trim()) ?? 0.0;
    if (Get.find<StoreController>().discountTypeIndex == 0) {
      if (discount > 100) {
        showCustomSnackBar(
          'discount_cannot_be_more_than_100'.tr,
          isError: true,
        );
        _discountController.text = '100';
      }
    } else if (Get.find<StoreController>().discountTypeIndex == 1) {
      if (discount > price && price > 0) {
        showCustomSnackBar(
          'discount_cannot_be_more_than_price'.tr,
          isError: true,
        );
        _discountController.text = price.toString();
      }
    }
  }

  String? get _priceError {
    final double price = double.tryParse(_priceController.text.trim()) ?? 0;
    if (price <= 0) {
      return 'enter_price'.tr;
    }
    final StoreController storeController = Get.find<StoreController>();
    final String discountText = _discountController.text.trim();
    if (discountText.isNotEmpty) {
      final double discount = double.tryParse(discountText) ?? 0;
      if (storeController.discountTypeIndex == 0) {
        if (discount > 100) {
          return 'discount_cannot_be_more_than_100'.tr;
        }
      } else if (storeController.discountTypeIndex == 1) {
        if (discount > price) {
          return 'discount_cannot_be_more_than_price'.tr;
        }
      }
    }
    final int maxOrderQuantity =
        int.tryParse(_maxOrderQuantityController.text.trim()) ?? 0;
    if (_maxOrderQuantityController.text.trim().isNotEmpty &&
        maxOrderQuantity < 0) {
      return 'maximum_order_quantity_can_not_be_negative'.tr;
    }
    if (_hasStock) {
      if (storeController.variantTypeList?.isNotEmpty ?? false) {
        if (storeController.variantTypeList!.any(
          (type) => type.stockController.text.trim().isEmpty,
        )) {
          return 'enter_stock_for_every_variant'.tr;
        }
      } else if (_stockController.text.trim().isEmpty) {
        return 'enter_stock'.tr;
      }
    }
    if ((storeController.attributeList ?? []).any(
      (attribute) => attribute.active && attribute.variants.isEmpty,
    )) {
      return 'add_at_least_one_variant_for_every_attribute'.tr;
    }
    if ((storeController.variantTypeList ?? []).any(
      (type) => (double.tryParse(type.priceController.text.trim()) ?? 0) <= 0,
    )) {
      return 'enter_price_for_every_variant'.tr;
    }
    if (storeController.discountTypeIndex == 1 &&
        (storeController.variantTypeList?.isNotEmpty ?? false)) {
      final double discountValue = double.tryParse(discountText) ?? 0;
      for (final type in storeController.variantTypeList!) {
        final double? variantPrice = double.tryParse(
          type.priceController.text.trim(),
        );
        if (variantPrice != null && variantPrice < discountValue) {
          return 'discount_cant_be_more_then_minimum_variation_price'.tr;
        }
      }
    }
    return null;
  }

  Future<void> _submit() async {
    final StoreController storeController = Get.find<StoreController>();
    if (storeController.toggleVideo &&
        storeController.rawVideo != null &&
        !storeController.isVideoValid) {
      showCustomSnackBar(
        '${'video_size_exceeds'.tr} ${Get.find<SplashController>().configModel!.validationConfig!.productVideoMaxFileSize} MB',
      );
      return;
    }
    final CategoryController categoryController =
        Get.find<CategoryController>();
    final String?
    message = await Get.find<ItemRequestController>().submitRequest(
      ItemRequestBody(
        locales:
            (Get.find<SplashController>().configModel!.language ?? <Language>[])
                .map((language) => language.key ?? '')
                .toList(),
        names: _nameControllers.map((controller) => controller.text).toList(),
        shortDescriptions: _shortDescriptionControllers
            .map((controller) => controller.text)
            .toList(),
        descriptions: _descriptionControllers
            .map((controller) => controller.text)
            .toList(),
        categoryId: categoryController.selectedCategoryID,
        subCategoryId: categoryController.selectedSubCategoryID,
        storeCategoryId: categoryController.selectedMyCategoryID,
        strength: _strengthController.text,
        conditionId: _suitableForId,
        manufacturer: _manufacturerController.text,
        genericName: _genericNameController.text,
        isBasicMedicine: _isBasicMedicine,
        isPrescriptionRequired: _isPrescriptionRequired,
        alternativeIds: _alternatives.map((item) => item.id!).toList(),
        unitId: _unitId,
        unitValue: _unitValueController.text,
        price: _priceController.text,
        discount: _discountController.text,
        discountType:
            storeController.discountTypeList[storeController.discountTypeIndex],
        maxOrderQuantity: _maxOrderQuantityController.text,
        stock: _hasStock ? _stockController.text : null,
        taxVatIds: _vatTaxEnable ? storeController.selectedVatTaxIdList : null,
        attributes: storeController.attributeList ?? [],
        variantTypes: storeController.variantTypeList ?? [],
        tags: storeController.tagList.whereType<String>().toList(),
        videoLink: storeController.toggleVideo
            ? null
            : storeController.videoLink,
        thumbnail: _thumbnail!,
        additionalImages: _additionalImages,
        video: storeController.toggleVideo ? storeController.rawVideo : null,
        metaTitle: _metaTitleController.text,
        metaDescription: _metaDescriptionController.text,
        metaData: MetaSeoData(
          metaIndex: storeController.metaIndex,
          metaNoFollow: storeController.noFollow,
          metaNoImageIndex: storeController.noImageIndex,
          metaNoArchive: storeController.noArchive,
          metaNoSnippet: storeController.noSnippet,
          metaMaxSnippet: storeController.maxSnippet,
          metaMaxVideoPreview: storeController.maxVideoPreview,
          metaMaxImagePreview: storeController.maxImagePreview,
          metaMaxSnippetValue: _maxSnippetController.text.trim(),
          metaMaxVideoPreviewValue: _maxVideoPreviewController.text.trim(),
          metaMaxImagePreviewValue: storeController.imagePreviewSelectedType,
        ),
        metaImage: storeController.pickedMetaImage,
      ),
    );
    if (message == null || !mounted) {
      return;
    }
    // Not Get.back(): with a snackbar still open it closes only the snackbar.
    Navigator.of(context).pop();
    showCustomSnackBar(message, isError: false);
    storeController.getItemList(
      offset: '1',
      type: 'all',
      search: '',
      categoryId: 0,
    );
  }

  String? _sectionError(int section) => switch (section) {
    0 => _validate(Get.find<CategoryController>()),
    1 => _priceError,
    3 when Get.find<StoreController>().pickedMetaImage != null &&
        !Get.find<StoreController>().isMetaImageValid =>
      'image_size_exceeds'.trParams({
        'size': Get.find<SplashController>().configModel!.validationConfig!.maxFileSize.toString(),
      }),
    _ => null,
  };

  /// Moving forward checks every tab it passes and stops on the first problem. Going back is
  /// always allowed, so a problem on an earlier tab can be reached and fixed.
  void _goToSection(int target) {
    for (int section = _section; section < target; section++) {
      final String? error = _sectionError(section);
      if (error != null) {
        setState(() => _section = section);
        showCustomSnackBar(error);
        return;
      }
    }
    setState(() => _section = target);
  }

  void _next() {
    if (_section < 3) {
      _goToSection(_section + 1);
      return;
    }
    // Submit checks all the tabs: an earlier one may have changed after it was passed.
    for (final int section in [0, 1, 3]) {
      final String? error = _sectionError(section);
      if (error != null) {
        setState(() => _section = section);
        showCustomSnackBar(error);
        return;
      }
    }
    _submit();
  }

  void _reset() {
    final StoreController storeController = Get.find<StoreController>();
    if (_section == 3) {
      for (final TextEditingController controller in [
        _metaTitleController,
        _metaDescriptionController,
        _maxSnippetController,
        _maxVideoPreviewController,
      ]) {
        controller.clear();
      }
      storeController.initializeMetaData(null);
      storeController.update();
      return;
    }
    if (_section == 2) {
      _tagController.clear();
      storeController.removeVideo();
      storeController.setVideoLink(null);
      storeController.setToggleVideo(true);
      storeController.setTag(null, isClear: true);
      setState(() {
        _additionalImages.clear();
        _sizeGuideline = null;
        _videoGeneration++;
      });
      return;
    }
    if (_section == 1) {
      _unitValueController.clear();
      _priceController.clear();
      _discountController.clear();
      _maxOrderQuantityController.clear();
      _stockController.clear();
      storeController.setDiscountTypeIndex(0, false);
      setState(() => _unitId = null);
      // Keeps the video chosen on Other Setup, which this call would otherwise clear.
      storeController.getAttributeList(null, resetMedia: false);
      return;
    }
    Get.find<CategoryController>().initCategoryData(null);
    storeController.clearVatTax();
    for (final TextEditingController controller in [
      ..._nameControllers,
      ..._shortDescriptionControllers,
      ..._descriptionControllers,
      _strengthController,
      _manufacturerController,
      _genericNameController,
    ]) {
      controller.clear();
    }
    setState(() {
      _suitableForId = null;
      _isBasicMedicine = false;
      _isPrescriptionRequired = false;
      _thumbnail = null;
      _alternatives = [];
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: CustomAppBarWidget(title: 'add_item_request'.tr),
      floatingActionButton: (Get.find<SplashController>().configModel!.openAiStatus ?? false) ? Padding(
        padding: const EdgeInsets.only(bottom: 70),
        child: FloatingActionButton(
          heroTag: 'add_item_request_fab',
          child: CustomAssetImageWidget(Images.useAi),
          onPressed: () {
            Get.bottomSheet(
              isScrollControlled: true, useRootNavigator: true,
              backgroundColor: Theme.of(context).cardColor,
              shape: const RoundedRectangleBorder(
                borderRadius: BorderRadius.only(topLeft: Radius.circular(Dimensions.radiusExtraLarge), topRight: Radius.circular(Dimensions.radiusExtraLarge)),
              ),
              AiGeneratorBottomSheet(
                languageList: _aiLanguages,
                tabController: _tabController,
                nameControllerList: _nameControllers,
                descriptionControllerList: _descriptionControllers,
                priceController: _priceController,
                discountController: _discountController,
                stockController: _stockController,
                maxOrderQuantityController: _maxOrderQuantityController,
                onImageDataApplied: () {
                  if(!mounted) {
                    return;
                  }
                  final StoreController storeController = Get.find<StoreController>();
                  _fillShortDescription(_tabController.index);
                  _applyPharmacyAiData();
                  setState(() {
                    // The analysed photo becomes the thumbnail unless one is already picked.
                    _thumbnail ??= storeController.rawLogo;
                    // Like add_item_screen: open the first tab still missing something, else the last.
                    _section = [0, 1, 2].firstWhere((section) => _sectionError(section) != null, orElse: () => 3);
                  });
                },
              ),
            );
          },
        ),
      ) : null,
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(Dimensions.paddingSizeDefault),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AddItemSectionSelectorWidget(
                    sectionTitles: [
                      'general_info'.tr,
                      'price_variation'.tr,
                      'other_setup'.tr,
                      'meta_data'.tr,
                    ],
                    selectedIndex: _section,
                    onSelect: _goToSection,
                    fontSize: Dimensions.fontSizeSmall,
                  ),
                  const SizedBox(height: Dimensions.paddingSizeDefault),

                  if (_section == 0) ...[
                    _basicInfoCard(context),
                    const SizedBox(height: Dimensions.paddingSizeSmall),
                    _generalInfoCard(context),
                    const SizedBox(height: Dimensions.paddingSizeSmall),
                    _alternativesCard(context),
                    const SizedBox(height: Dimensions.paddingSizeSmall),
                    _thumbnailCard(context),
                  ] else if (_section == 1) ...[
                    _priceCard(context),
                    const SizedBox(height: Dimensions.paddingSizeDefault),
                    _attributeCard(context),
                  ] else if (_section == 2) ...[
                    _tagCard(context),
                    const SizedBox(height: Dimensions.paddingSizeDefault),
                    _additionalImagesCard(context),
                    const SizedBox(height: Dimensions.paddingSizeDefault),
                    GetBuilder<StoreController>(
                      builder: (storeController) => ProductVideoWidget(
                        key: ValueKey(_videoGeneration),
                        storeController: storeController,
                      ),
                    ),
                    const SizedBox(height: Dimensions.paddingSizeDefault),
                    
                  ] else
                    GetBuilder<StoreController>(
                      builder: (storeController) => ItemMetaDataWidget(
                        storeController: storeController,
                        metaTitleController: _metaTitleController,
                        metaTitleNode: _metaTitleNode,
                        metaDescriptionController: _metaDescriptionController,
                        metaDescriptionNode: _metaDescriptionNode,
                        metaImagePickDebouncer: _metaImagePickDebouncer,
                        maxSnippetController: _maxSnippetController,
                        maxVideoPreviewController: _maxVideoPreviewController,
                      ),
                    ),
                ],
              ),
            ),
          ),

          Container(
            padding: const EdgeInsets.symmetric(
              vertical: Dimensions.paddingSizeSmall,
              horizontal: Dimensions.paddingSizeLarge,
            ),
            decoration: BoxDecoration(
              color: Theme.of(context).cardColor,
              boxShadow: const [
                BoxShadow(
                  color: Colors.black12,
                  spreadRadius: 0,
                  blurRadius: 5,
                ),
              ],
            ),
            child: Row(
              children: [
                Expanded(
                  child: CustomButtonWidget(
                    buttonText: 'reset'.tr,
                    fontSize: Dimensions.fontSizeDefault,
                    onPressed: _reset,
                    textColor: Theme.of(context).disabledColor,
                    color: Theme.of(context).disabledColor.withAlpha(20),
                    borderColor: Theme.of(context).disabledColor.withAlpha(100),
                    isBorder: true,
                  ),
                ),
                const SizedBox(width: Dimensions.paddingSizeSmall),

                Expanded(
                  child: GetBuilder<ItemRequestController>(
                    builder: (itemRequestController) => CustomButtonWidget(
                      buttonText: _section == 3 ? 'submit'.tr : 'next'.tr,
                      fontSize: Dimensions.fontSizeDefault,
                      isLoading: itemRequestController.isSubmitting,
                      onPressed: _next,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _card(
    BuildContext context, {
    required Widget child,
    EdgeInsets padding = const EdgeInsets.all(Dimensions.paddingSizeSmall),
  }) {
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
        boxShadow: const [
          BoxShadow(color: Colors.black12, spreadRadius: 0, blurRadius: 5),
        ],
      ),
      child: child,
    );
  }

  Widget _title(BuildContext context, String title, String subtitle) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: robotoBold.copyWith(fontSize: Dimensions.fontSizeLarge),
        ),
        const SizedBox(height: Dimensions.paddingSizeExtraSmall),
        Text(
          subtitle,
          style: robotoRegular.copyWith(
            fontSize: Dimensions.fontSizeSmall,
            color: Theme.of(context).disabledColor,
          ),
        ),
      ],
    );
  }

  Widget _basicInfoCard(BuildContext context) {
    return GetBuilder<AiController>(
      builder: (aiController) => AnimatedBorderContainer(
        isLoading: aiController.titleLoading,
        child: AddItemSectionHeaderWidget(
          title: 'basic_info'.tr,
          subTitle: 'here_you_can_setup_the_item_information'.tr,
          isLoading: aiController.titleLoading,
          showAction: Get.find<SplashController>().configModel!.openAiStatus ?? false,
          onTap: () => _aiTitleDescDebouncer.run(() {
            final int index = _tabController.index;
            if(_nameControllers[index].text.trim().isEmpty) {
              showCustomSnackBar('item_name_required'.tr);
              return;
            }
            aiController.generateTitleAndDes(
              title: _nameControllers[index].text.trim(),
              langCode: _aiLanguages[index].key!,
            ).then((_) {
              if(aiController.titleDesModel != null) {
                _nameControllers[index].text = aiController.titleDesModel!.title ?? '';
                _descriptionControllers[index].text = aiController.titleDesModel!.description ?? '';
                _fillShortDescription(index);
              }
            });
          }),
          child: Container(
            padding: const EdgeInsets.all(Dimensions.paddingSizeSmall),
            decoration: BoxDecoration(
              color: Theme.of(context).disabledColor.withValues(alpha: 0.06),
              borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
            ),
            child: AnimatedBuilder(
              animation: _tabController,
              builder: (context, _) {
                final int index = _tabController.index;
                final bool isDefault = index == 0;
                final String language = _languageTitles[index];
                return Column(
                  children: [
                    TabBar(
                      controller: _tabController,
                      isScrollable: true,
                      tabAlignment: TabAlignment.start,
                      labelColor: Theme.of(context).primaryColor,
                      unselectedLabelColor: Theme.of(
                        context,
                      ).textTheme.bodyLarge?.color,
                      indicatorColor: Theme.of(context).primaryColor,
                      labelStyle: robotoBold.copyWith(
                        fontSize: Dimensions.fontSizeSmall,
                      ),
                      unselectedLabelStyle: robotoRegular.copyWith(
                        fontSize: Dimensions.fontSizeSmall,
                      ),
                      tabs: _languageTitles
                          .map((title) => Tab(text: title, height: 32))
                          .toList(),
                    ),
                    const SizedBox(height: Dimensions.paddingSizeLarge),

                    CustomTextFieldWidget(
                      fontSize: Dimensions.fontSizeDefault,
                      key: ValueKey('name_$index'),
                      hintText: '${'item_name'.tr} ($language)',
                      labelText: '${'item_name'.tr} ($language)',
                      required: isDefault,
                      controller: _nameControllers[index],
                    ),
                    const SizedBox(height: Dimensions.paddingSizeLarge),

                    CustomTextFieldWidget(
                      fontSize: Dimensions.fontSizeDefault,
                      key: ValueKey('short_description_$index'),
                      hintText: '${'item_short_description'.tr} ($language)',
                      labelText: '${'item_short_description'.tr} ($language)',
                      required: isDefault,
                      controller: _shortDescriptionControllers[index],
                      maxLines: 2,
                      maxLength: 300,
                      inputType: TextInputType.multiline,
                    ),
                    const SizedBox(height: Dimensions.paddingSizeSmall),

                    CustomTextFieldWidget(
                      fontSize: Dimensions.fontSizeDefault,
                      key: ValueKey('description_$index'),
                      hintText: '${'item_long_description'.tr} ($language)',
                      labelText: '${'item_long_description'.tr} ($language)',
                      controller: _descriptionControllers[index],
                      maxLines: 4,
                      maxLength: 10000,
                      inputType: TextInputType.multiline,
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _generalInfoCard(BuildContext context) {
    return GetBuilder<AiController>(
      builder: (aiController) => AnimatedBorderContainer(
        isLoading: aiController.otherDataLoading,
        child: AddItemSectionHeaderWidget(
          title: 'general_info'.tr,
          subTitle: 'here_you_can_setup_the_item_information'.tr,
          isLoading: aiController.otherDataLoading,
          showAction: Get.find<SplashController>().configModel!.openAiStatus ?? false,
          onTap: () => _aiOtherDataDebouncer.run(() {
            if (_aiTitleAndDescription() case (final String title, final String description)) {
              Get.find<StoreController>().generateAndSetOtherData(
                title: title,
                description: description,
                priceController: _priceController,
                discountController: _discountController,
                stockController: _stockController,
                maxOrderQuantityController: _maxOrderQuantityController,
              ).then((_) => _applyPharmacyAiData());
            }
          }),
          child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [

          GetBuilder<CategoryController>(
            builder: (categoryController) {
              final List categories = categoryController.categoryList ?? [];
              final List subCategories =
                  categoryController.subCategoryList ?? [];
              return Column(
                children: [
                  CustomDropdownButton(
                    isCompact: true,
                    hintText: '${'main_category'.tr} *',
                    selectedValue:
                        categories.any(
                          (item) =>
                              item.id.toString() ==
                              categoryController.selectedCategoryID,
                        )
                        ? categoryController.selectedCategoryID
                        : null,
                    dropdownMenuItems: categories
                        .map(
                          (item) => DropdownMenuItem<String>(
                            value: item.id.toString(),
                            child: Text(item.name ?? '', style: robotoRegular),
                          ),
                        )
                        .toList(),
                    onChanged: (String? value) =>
                        categoryController.setSelectedCategory(value),
                  ),

                  // Only a category that has sub-categories asks for one (_validate does the same).
                  if (subCategories.isNotEmpty) ...[
                  const SizedBox(height: Dimensions.paddingSizeLarge),

                  CustomDropdownButton(
                    isCompact: true,
                    hintText: '${'main_sub_category'.tr} *',
                    selectedValue:
                        subCategories.any(
                          (item) =>
                              item.id.toString() ==
                              categoryController.selectedSubCategoryID,
                        )
                        ? categoryController.selectedSubCategoryID
                        : null,
                    dropdownMenuItems: subCategories
                        .map(
                          (item) => DropdownMenuItem<String>(
                            value: item.id.toString(),
                            child: Text(item.name ?? '', style: robotoRegular),
                          ),
                        )
                        .toList(),
                    onChanged: (String? value) {
                      if (value != null) {
                        categoryController.setSelectedSubCategory(value);
                      }
                    },
                  ),
                  ],

                  // Not in the design, but the API refuses a store with active categories without one.
                  if (_activeStoreCategories(
                    categoryController,
                  ).isNotEmpty) ...[
                    const SizedBox(height: Dimensions.paddingSizeLarge),
                    CustomDropdownButton(
                      isCompact: true,
                      hintText: '${'my_category'.tr} *',
                      selectedValue:
                          _activeStoreCategories(categoryController).any(
                            (item) =>
                                item.id.toString() ==
                                categoryController.selectedMyCategoryID,
                          )
                          ? categoryController.selectedMyCategoryID
                          : null,
                      dropdownMenuItems:
                          _activeStoreCategories(categoryController)
                              .map(
                                (item) => DropdownMenuItem<String>(
                                  value: item.id.toString(),
                                  child: Text(
                                    item.name ?? '',
                                    style: robotoRegular,
                                  ),
                                ),
                              )
                              .toList(),
                      onChanged: (String? value) =>
                          categoryController.setSelectedMyCategory(value),
                    ),
                  ],
                ],
              );
            },
          ),
          const SizedBox(height: Dimensions.paddingSizeLarge),

          CustomTextFieldWidget(
            fontSize: Dimensions.fontSizeDefault,
            hintText: 'strength'.tr,
            labelText: 'strength'.tr,
            required: true,
            controller: _strengthController,
            maxLength: 100,
          ),
          const SizedBox(height: Dimensions.paddingSizeSmall),

          GetBuilder<StoreController>(
            builder: (storeController) {
              return CustomDropdownButton(
                isCompact: true,
                hintText: 'suitable_for'.tr,
                selectedValue: _suitableForId,
                dropdownMenuItems: (storeController.suitableTagList ?? [])
                    .map(
                      (tag) => DropdownMenuItem<String>(
                        value: tag.id.toString(),
                        child: Text(tag.name ?? '', style: robotoRegular),
                      ),
                    )
                    .toList(),
                onChanged: (String? value) =>
                    setState(() => _suitableForId = value),
              );
            },
          ),
          const SizedBox(height: Dimensions.paddingSizeLarge),

          CustomTextFieldWidget(
            fontSize: Dimensions.fontSizeDefault,
            hintText: 'manufacturer'.tr,
            labelText: 'manufacturer'.tr,
            controller: _manufacturerController,
          ),
          const SizedBox(height: Dimensions.paddingSizeLarge),

          CustomTextFieldWidget(
            fontSize: Dimensions.fontSizeDefault,
            hintText: 'generic_name'.tr,
            labelText: 'generic_name'.tr,
            controller: _genericNameController,
            suffixChild: CustomToolTipWidget(
              message:
                  'specify_the_medicine_active_ingredient_that_makes_it_work'
                      .tr,
              preferredDirection: AxisDirection.up,
            ),
          ),
          const SizedBox(height: Dimensions.paddingSizeLarge),

          _checkField(
            context,
            'is_basic_medicine'.tr,
            _isBasicMedicine,
            (value) => setState(() => _isBasicMedicine = value),
          ),
          const SizedBox(height: Dimensions.paddingSizeLarge),

          _checkField(
            context,
            'is_prescription_required'.tr,
            _isPrescriptionRequired,
            (value) => setState(() => _isPrescriptionRequired = value),
          ),

          if (_vatTaxEnable) ...[
            const SizedBox(height: Dimensions.paddingSizeLarge),
            GetBuilder<StoreController>(
              builder: (storeController) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    CustomDropdownButton(
                      isCompact: true,
                      dropdownMenuItems: storeController.vatTaxList?.map((e) {
                        bool isInVatTaxList = storeController
                            .selectedVatTaxNameList
                            .contains(e.name);
                        return DropdownMenuItem<String>(
                          value: e.name,
                          child: Row(
                            children: [
                              Text(
                                '${e.name!} (${e.taxRate}%)',
                                style: robotoRegular,
                              ),
                              const Spacer(),
                              if (isInVatTaxList)
                                const Icon(Icons.check, color: Colors.green),
                            ],
                          ),
                        );
                      }).toList(),
                      showTitle: false,
                      hintText: '${'select_vat_tax'.tr} *',
                      onChanged: (String? value) {
                        final selectedVatTax = storeController.vatTaxList
                            ?.firstWhereOrNull(
                              (vatTax) => vatTax.name == value,
                            );
                        if (selectedVatTax != null) {
                          storeController.setSelectedVatTax(
                            selectedVatTax.name,
                            selectedVatTax.id,
                            selectedVatTax.taxRate,
                          );
                        }
                      },
                      selectedValue: null,
                      selectedItemBuilder: (context) {
                        return storeController.vatTaxList?.map((e) {
                              return Text(
                                'select_vat_tax'.tr,
                                style: robotoRegular.copyWith(
                                  color: Colors.grey,
                                ),
                              );
                            }).toList() ??
                            [];
                      },
                    ),
                    SizedBox(
                      height: storeController.selectedVatTaxNameList.isNotEmpty
                          ? Dimensions.paddingSizeSmall
                          : 0,
                    ),

                    Wrap(
                      children: List.generate(
                        storeController.selectedVatTaxNameList.length,
                        (index) {
                          final vatTaxName =
                              storeController.selectedVatTaxNameList[index];
                          final vatTaxId =
                              storeController.selectedVatTaxIdList[index];
                          final taxRate =
                              storeController.selectedTaxRateList[index];
                          return Padding(
                            padding: const EdgeInsets.only(
                              right: Dimensions.paddingSizeSmall,
                            ),
                            child: Stack(
                              clipBehavior: Clip.none,
                              children: [
                                FilterChip(
                                  label: Text('$vatTaxName ($taxRate%)'),
                                  selected: false,
                                  onSelected: (bool value) {},
                                ),

                                Positioned(
                                  right: -5,
                                  top: 0,
                                  child: InkWell(
                                    onTap: () {
                                      storeController.removeVatTax(
                                        vatTaxName,
                                        vatTaxId,
                                        taxRate,
                                      );
                                    },
                                    child: Container(
                                      padding: const EdgeInsets.all(1),
                                      decoration: BoxDecoration(
                                        color: Theme.of(context).cardColor,
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                          color: Colors.red,
                                          width: 1,
                                        ),
                                      ),
                                      child: const Icon(
                                        Icons.close,
                                        size: 10,
                                        color: Colors.red,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                );
              },
            ),
          ],
        ],
      ),
        ),
      ),
    );
  }

  Widget _priceCard(BuildContext context) {
    final String currency =
        Get.find<SplashController>().configModel!.currencySymbol ?? '';
    return GetBuilder<AiController>(
      builder: (aiController) => AnimatedBorderContainer(
      isLoading: aiController.otherDataLoading,
      child: GetBuilder<StoreController>(
        builder: (storeController) {
          if (_hasStock &&
              (storeController.variantTypeList?.isNotEmpty ?? false)) {
            final String totalStockText = storeController.totalStock.toString();
            if (_stockController.text != totalStockText) {
              _stockController.text = totalStockText;
            }
          }

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _title(
                context,
                'price_other_info'.tr,
                'here_you_can_setup_the_item_information'.tr,
              ),
              const SizedBox(height: Dimensions.paddingSizeLarge),

              CustomTextFieldWidget(
                fontSize: Dimensions.fontSizeDefault,
                hintText: '${'base_price'.tr} ($currency)',
                labelText: '${'base_price'.tr} ($currency)',
                required: true,
                controller: _priceController,
                isAmount: true,
                onChanged: (_) => _validateDiscount(),
              ),
              const SizedBox(height: Dimensions.paddingSizeLarge),

              CustomDropdownButton(
                isCompact: true,
                hintText: 'discount_type'.tr,
                selectedValue: storeController
                    .discountTypeList[storeController.discountTypeIndex],
                dropdownMenuItems: storeController.discountTypeList
                    .map(
                      (type) => DropdownMenuItem<String>(
                        value: type,
                        child: Text(type!.tr, style: robotoRegular),
                      ),
                    )
                    .toList(),
                onChanged: (String? value) {
                  final int index = storeController.discountTypeList.indexOf(
                    value,
                  );
                  if (index != -1) {
                    storeController.setDiscountTypeIndex(index, true);
                    _validateDiscount();
                  }
                },
              ),
              const SizedBox(height: Dimensions.paddingSizeLarge),

              CustomTextFieldWidget(
                fontSize: Dimensions.fontSizeDefault,
                hintText: 'discount'.tr,
                labelText: 'discount'.tr,
                controller: _discountController,
                isAmount: true,
                onChanged: (_) => _validateDiscount(),
              ),
              const SizedBox(height: Dimensions.paddingSizeLarge),

              CustomTextFieldWidget(
                fontSize: Dimensions.fontSizeDefault,
                hintText: 'maximum_order_quantity'.tr,
                labelText: 'maximum_order_quantity'.tr,
                controller: _maxOrderQuantityController,
                isNumber: true,
              ),
              if (_hasStock) ...[
                const SizedBox(height: Dimensions.paddingSizeLarge),
                CustomTextFieldWidget(
                  fontSize: Dimensions.fontSizeDefault,
                  hintText: 'total_stock'.tr,
                  labelText: 'total_stock'.tr,
                  controller: _stockController,
                  isNumber: true,
                  isEnabled: storeController.variantTypeList?.isEmpty ?? true,
                ),
              ],
              const SizedBox(height: Dimensions.paddingSizeLarge),

              CustomDropdownButton(
                isCompact: true,
                hintText: 'unit'.tr,
                selectedValue: _unitId,
                dropdownMenuItems: (storeController.unitList ?? [])
                    .map(
                      (unit) => DropdownMenuItem<String>(
                        value: unit.id.toString(),
                        child: Text(unit.unit ?? '', style: robotoRegular),
                      ),
                    )
                    .toList(),
                onChanged: (String? value) => setState(() => _unitId = value),
              ),
              const SizedBox(height: Dimensions.paddingSizeLarge),

              CustomTextFieldWidget(
                fontSize: Dimensions.fontSizeDefault,
                hintText: 'unit_value'.tr,
                labelText: 'unit_value'.tr,
                controller: _unitValueController,
                isAmount: true,
              ),
            ],
          );
        },
      ),
      ),
    );
  }

  Widget _attributeCard(BuildContext context) {
    return GetBuilder<AiController>(
      builder: (aiController) => AnimatedBorderContainer(
        isLoading: aiController.variationDataLoading,
        child: AddItemSectionHeaderWidget(
          title: 'attribute'.tr,
          subTitle: 'here_you_can_setup_the_item_variation'.tr,
          isLoading: aiController.variationDataLoading,
          showAction: Get.find<SplashController>().configModel!.openAiStatus ?? false,
          onTap: () => _aiVariationDebouncer.run(() {
            if (_aiTitleAndDescription() case (final String title, final String description)) {
              Get.find<StoreController>().generateAndSetAttributeData(title: title, description: description);
            }
          }),
          child: GetBuilder<StoreController>(
            builder: (storeController) => storeController.attributeList == null
                ? const Center(child: CircularProgressIndicator())
                : AttributeViewWidget(storeController: storeController, product: null),
          ),
        ),
      ),
    );
  }

  Widget _checkField(
    BuildContext context,
    String title,
    bool value,
    ValueChanged<bool> onChanged,
  ) {
    return InkWell(
      onTap: () => onChanged(!value),
      borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
      child: Container(
        padding: const EdgeInsets.only(left: Dimensions.paddingSizeDefault),
        decoration: BoxDecoration(
          border: Border.all(
            color: Theme.of(context).disabledColor.withValues(alpha: 0.5),
          ),
          borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
        ),
        child: Row(
          children: [
            Expanded(child: Text(title, style: robotoRegular)),
            Checkbox(
              value: value,
              activeColor: Theme.of(context).primaryColor,
              onChanged: (bool? checked) => onChanged(checked ?? false),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openAlternatives() async {
    final List<Item>? result = await showModalBottomSheet<List<Item>>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).cardColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(Dimensions.radiusExtraLarge),
        ),
      ),
      builder: (_) => AlternativeMedicineBottomSheet(selected: _alternatives),
    );
    if (result != null && mounted) {
      setState(() => _alternatives = result);
    }
  }

  Widget _alternativesCard(BuildContext context) {
    return _card(
      context,
      padding: const EdgeInsets.symmetric(
        vertical: Dimensions.paddingSizeSmall,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: Dimensions.paddingSizeSmall,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('add_alternative_medicine'.tr, style: robotoMedium),
                      const SizedBox(height: Dimensions.paddingSizeExtraSmall),
                      Text(
                        'connect_alternative_medicines'.tr,
                        style: robotoRegular.copyWith(
                          fontSize: Dimensions.fontSizeSmall,
                          color: Theme.of(context).disabledColor,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: Dimensions.paddingSizeSmall),

                CustomButtonWidget(
                  width: 70,
                  height: 36,
                  buttonText: 'add'.tr,
                  fontSize: Dimensions.fontSizeDefault,
                  onPressed: _openAlternatives,
                ),
              ],
            ),
          ),

          if (_alternatives.isNotEmpty) ...[
            const SizedBox(height: Dimensions.paddingSizeSmall),
            SingleChildScrollView(
              key: const ValueKey('alternatives_list'),
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(
                horizontal: Dimensions.paddingSizeSmall,
              ),
              child: Row(
                children: [
                  for (
                    int index = 0;
                    index < _alternatives.length;
                    index++
                  ) ...[
                    if (index > 0)
                      const SizedBox(width: Dimensions.paddingSizeSmall),
                    _alternativeCard(context, _alternatives[index]),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _alternativeCard(BuildContext context, Item item) {
    return Container(
      width: 235,
      padding: const EdgeInsets.all(Dimensions.paddingSizeSmall),
      decoration: BoxDecoration(
        border: Border.all(
          color: Theme.of(context).disabledColor.withValues(alpha: 0.2),
        ),
        borderRadius: BorderRadius.circular(Dimensions.radiusSmall),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(Dimensions.radiusSmall),
            child: CustomImageWidget(
              image: item.imageFullUrl ?? '',
              height: 50,
              width: 50,
              fit: BoxFit.cover,
            ),
          ),
          const SizedBox(width: Dimensions.paddingSizeSmall),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.name ?? '',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: robotoMedium.copyWith(
                    fontSize: Dimensions.fontSizeSmall,
                  ),
                ),
                const SizedBox(height: Dimensions.paddingSizeExtraSmall),
                Text(
                  item.shortDescription ?? item.description ?? '',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: robotoRegular.copyWith(
                    fontSize: Dimensions.fontSizeExtraSmall,
                    color: Theme.of(context).disabledColor,
                  ),
                ),
                const SizedBox(height: Dimensions.paddingSizeExtraSmall),
                Text(
                  PriceConverterHelper.convertPrice(item.price),
                  style: robotoBold.copyWith(
                    fontSize: Dimensions.fontSizeSmall,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: Dimensions.paddingSizeExtraSmall),

          InkWell(
            onTap: () => setState(
              () => _alternatives = _alternatives
                  .where((other) => other != item)
                  .toList(),
            ),
            child: Icon(
              Icons.cancel_outlined,
              size: 18,
              color: Theme.of(context).colorScheme.error,
              semanticLabel: 'remove'.tr,
            ),
          ),
        ],
      ),
    );
  }

  Widget _thumbnailCard(BuildContext context) {
    return _imageCard(
      context,
      title: 'thumbnail_image'.tr,
      isRequired: true,
      file: _thumbnail,
      onPick: () async {
        final XFile? file = await _pickImage();
        if (file != null && mounted) {
          setState(() => _thumbnail = file);
        }
      },
    );
  }

  Widget _tagCard(BuildContext context) {
    return GetBuilder<AiController>(
      builder: (aiController) => AnimatedBorderContainer(
        isLoading: aiController.otherDataLoading,
        child: GetBuilder<StoreController>(
          builder: (storeController) => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _title(context, 'tag'.tr, 'here_you_can_setup_the_item_tag'.tr),
              const SizedBox(height: Dimensions.paddingSizeLarge),

              Row(
                children: [
                  Expanded(
                    child: CustomTextFieldWidget(
                      fontSize: Dimensions.fontSizeDefault,
                      hintText: 'type'.tr,
                      labelText: 'tag'.tr,
                      controller: _tagController,
                      inputAction: TextInputAction.done,
                      onSubmit: (String _) => _addTag(),
                    ),
                  ),
                  const SizedBox(width: Dimensions.paddingSizeSmall),

                  CustomButtonWidget(
                    width: 70,
                    height: 40,
                    buttonText: 'add'.tr,
                    fontSize: Dimensions.fontSizeDefault,
                    onPressed: _addTag,
                  ),
                ],
              ),

              if (storeController.tagList.isNotEmpty) ...[
                const SizedBox(height: Dimensions.paddingSizeSmall),
                Wrap(
                  spacing: Dimensions.paddingSizeExtraSmall,
                  children: [
                    for (int index = 0; index < storeController.tagList.length; index++)
                      Chip(
                        label: Text(
                          storeController.tagList[index] ?? '',
                          style: robotoRegular.copyWith(fontSize: Dimensions.fontSizeSmall),
                        ),
                        onDeleted: () => storeController.removeTag(index),
                      ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _additionalImagesCard(BuildContext context) {
    return _imageCardFrame(
      context,
      title: 'additional_image'.tr,
      child: Wrap(
        alignment: WrapAlignment.center,
        spacing: Dimensions.paddingSizeSmall,
        runSpacing: Dimensions.paddingSizeSmall,
        children: [
          ..._additionalImages.map(
            (image) => _imageBox(
              context,
              image,
              onRemove: () => setState(() => _additionalImages.remove(image)),
            ),
          ),
          _imageBox(context, null, onPick: _addAdditionalImage),
        ],
      ),
    );
  }

  Widget _imageCard(
    BuildContext context, {
    required String title,
    bool isRequired = false,
    required XFile? file,
    required VoidCallback onPick,
  }) {
    return _imageCardFrame(
      context,
      title: title,
      isRequired: isRequired,
      child: _imageBox(context, file, onPick: onPick),
    );
  }

  Widget _imageCardFrame(
    BuildContext context, {
    required String title,
    bool isRequired = false,
    required Widget child,
  }) {
    final double maxFileSize =
        Get.find<SplashController>().configModel!.validationConfig!.maxFileSize;
    return _card(
      context,
      child: Column(
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(text: title, style: robotoMedium),
                      if (isRequired)
                        TextSpan(
                          text: ' *',
                          style: robotoMedium.copyWith(
                            color: Theme.of(context).colorScheme.error,
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: Dimensions.paddingSizeExtraSmall),
                Text(
                  'jpg_jpeg_png_less_than_size'.trParams({
                    'size': maxFileSize % 1 == 0
                        ? maxFileSize.toInt().toString()
                        : maxFileSize.toString(),
                  }),
                  style: robotoRegular.copyWith(
                    fontSize: Dimensions.fontSizeSmall,
                    color: Theme.of(context).disabledColor,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: Dimensions.paddingSizeLarge),

          child,
        ],
      ),
    );
  }

  Widget _imageBox(
    BuildContext context,
    XFile? file, {
    VoidCallback? onPick,
    VoidCallback? onRemove,
  }) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        InkWell(
          onTap: onPick,
          borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
          child: DottedBorder(
            options: RoundedRectDottedBorderOptions(
              dashPattern: const [5, 4],
              strokeWidth: 1,
              color: Theme.of(context).disabledColor.withValues(alpha: 0.5),
              radius: const Radius.circular(Dimensions.radiusDefault),
            ),
            child: SizedBox(
              height: 100,
              width: 100,
              child: file != null
                  ? ClipRRect(
                      borderRadius: BorderRadius.circular(
                        Dimensions.radiusDefault,
                      ),
                      child: Image.file(File(file.path), fit: BoxFit.cover),
                    )
                  : Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.add_photo_alternate_outlined,
                          size: 30,
                          color: Theme.of(context).disabledColor,
                        ),
                        const SizedBox(
                          height: Dimensions.paddingSizeExtraSmall,
                        ),
                        Text(
                          'click_to_add'.tr,
                          style: robotoMedium.copyWith(
                            fontSize: Dimensions.fontSizeExtraSmall,
                            color: Colors.blue,
                          ),
                        ),
                      ],
                    ),
            ),
          ),
        ),

        if (onRemove != null)
          Positioned(
            top: -6,
            right: -6,
            child: InkWell(
              onTap: onRemove,
              child: Icon(
                Icons.cancel,
                size: 20,
                color: Theme.of(context).colorScheme.error,
                semanticLabel: 'remove'.tr,
              ),
            ),
          ),
      ],
    );
  }
}
