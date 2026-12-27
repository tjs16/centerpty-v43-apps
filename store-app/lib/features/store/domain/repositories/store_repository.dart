import 'package:sixam_mart_store/features/category/domain/models/category_model.dart';
import 'dart:convert';
import 'dart:developer';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:sixam_mart_store/common/models/vat_tax_model.dart';
import 'package:sixam_mart_store/features/profile/controllers/profile_controller.dart';
import 'package:sixam_mart_store/features/splash/controllers/splash_controller.dart';
import 'package:sixam_mart_store/api/api_client.dart';
import 'package:sixam_mart_store/api/api_response.dart';
import 'package:sixam_mart_store/features/store/controllers/store_controller.dart';
import 'package:sixam_mart_store/features/store/domain/models/attr.dart';
import 'package:sixam_mart_store/features/store/domain/models/attribute_model.dart';
import 'package:sixam_mart_store/features/store/domain/models/brand_model.dart';
import 'package:sixam_mart_store/features/store/domain/models/item_model.dart';
import 'package:sixam_mart_store/features/profile/domain/models/profile_model.dart';
import 'package:sixam_mart_store/features/store/domain/models/pending_item_model.dart';
import 'package:sixam_mart_store/features/store/domain/models/review_model.dart';
import 'package:sixam_mart_store/features/store/domain/models/suitable_tag_model.dart';
import 'package:sixam_mart_store/features/store/domain/models/unit_model.dart';
import 'package:sixam_mart_store/util/app_constants.dart';
import 'package:get/get.dart';
import 'package:sixam_mart_store/features/category/controllers/category_controller.dart';
import 'package:sixam_mart_store/features/store/domain/repositories/store_repository_interface.dart';

class StoreRepository implements StoreRepositoryInterface {
  final ApiClient apiClient;
  StoreRepository({required this.apiClient});

  @override
  Future<ItemModel?> getItemList({required String offset, required String type, required String search, int? categoryId}) async {
    ItemModel? itemModel;
    Response response = await apiClient.getData('${AppConstants.itemListUri}?offset=$offset&limit=10&type=$type&search=${Uri.encodeQueryComponent(search)}${categoryId != null ? '&category_id=$categoryId' : ''}');
    if(response.statusCode == 200) {
      itemModel = ItemModel.fromJson(response.contentMap);
    }
    return itemModel;
  }

  @override
  Future<ItemModel?> getGalleryItemList({required String offset, required String name, int? categoryId}) async {
    ItemModel? itemModel;
    Response response = await apiClient.getData('${AppConstants.itemGalleryUri}?offset=$offset&limit=10&name=${Uri.encodeQueryComponent(name)}${categoryId != null ? '&category_id=$categoryId' : ''}');
    if(response.statusCode == 200) {
      itemModel = ItemModel.fromJson(response.contentMap);
    }
    return itemModel;
  }

  /// The selected store can differ from the open one, so these calls name it in their own headers.
  Map<String, String> _headersForStore(int storeId, int? moduleId) => {
    ...apiClient.getHeader(),
    'storeId': storeId.toString(),
    if(moduleId != null) AppConstants.moduleId: moduleId.toString(),
  };

  @override
  Future<List<CategoryModel>?> getCategoriesOfStore({required int storeId, int? moduleId}) async {
    List<CategoryModel>? categories;
    Response response = await apiClient.getData('${AppConstants.storeCategoryListUri}?limit=100&offset=1&search=', headers: _headersForStore(storeId, moduleId), handleError: false);
    if(response.statusCode == 200) {
      categories = [];
      for(final category in response.dataList) {
        categories.add(CategoryModel.fromJson(category));
      }
    }
    return categories;
  }

  @override
  Future<Response> addGalleryItem({required Map<String, dynamic> fields, required int storeId, int? moduleId}) {
    return apiClient.postData(AppConstants.addItemUri, fields, headers: _headersForStore(storeId, moduleId));
  }

  @override
  Future<ItemModel?> getStockItemList(String offset) async {
    ItemModel? itemModel;
    Response response = await apiClient.getData('${AppConstants.stockLimitItemsUri}?offset=$offset&limit=10');
    if(response.statusCode == 200) {
      itemModel = ItemModel.fromJson(response.contentMap);
    }
    return itemModel;
  }

  @override
  Future<PendingItemModel?> getPendingItemList(String offset, String type) async {
    PendingItemModel? pendingItemModel;
    Response response = await apiClient.getData('${AppConstants.pendingItemListUri}?status=$type&offset=$offset&limit=20');
    if(response.statusCode == 200) {
      pendingItemModel = PendingItemModel.fromJson(response.contentMap);
    }
    return pendingItemModel;
  }

  @override
  Future<Item?> getPendingItemDetails(int itemId) async {
    Item? pendingItem;
    Response response = await apiClient.getData('${AppConstants.pendingItemDetailsUri}/$itemId');
    if(response.statusCode == 200) {
      pendingItem = Item.fromJson(response.contentMap);
    }
    return pendingItem;
  }

  @override
  Future<Item?> get(int? id) async {
    Item? item;
    Response response = await apiClient.getData('${AppConstants.itemDetailsUri}/$id');
    if(response.statusCode == 200) {
      item = Item.fromJson(response.contentMap);
    }
    return item;
  }

  @override
  Future<List<AttributeModel>?> getAttributeList(Item? item) async {
    List<AttributeModel>? attributeList;
    Response response = await apiClient.getData(AppConstants.attributeUri);
    if(response.statusCode == 200) {
      attributeList = [];
      for (final attribute in response.dataList) {
        if(item != null) {
          final Attr attr = Attr.fromJson(attribute);
          final int index = item.attributes!.indexOf(attr.id);
          // The server can send attribute ids without matching choice_options; treat those as having no options.
          final List<String> options = index == -1 ? [] : [...?item.choiceOptions?.elementAtOrNull(index)?.options];
          attributeList.add(AttributeModel(
            attribute: attr,
            active: index != -1,
            controller: TextEditingController(), variants: options,
          ));
        }else {
          attributeList.add(AttributeModel(attribute: Attr.fromJson(attribute), active: false,
            controller: TextEditingController(), variants: [],
          ));
        }
      }
    }
    return attributeList;
  }

  @override
  Future<bool> updateStoreBasicInfo(Store store, XFile? logo, XFile? cover, List<Translation> translation, XFile? metaImage) async {
    Map<String, String> fields = {};
    fields.addAll(<String, String>{
      '_method': 'put',
      'translations': jsonEncode(translation),
      'contact_number': store.phone ?? '',
      'meta_index' : store.metaData?.metaIndex.toString() ?? '',
      'meta_title' : store.metaTitle ?? '',
      'meta_description' : store.metaDescription ?? '',
      'meta_image' : store.metaImageFullUrl ?? '',
      'meta_no_follow' : store.metaData?.metaNoFollow ?? '',
      'meta_no_image_index' : store.metaData?.metaNoImageIndex ?? '',
      'meta_no_archive' : store.metaData?.metaNoArchive ?? '',
      'meta_no_snippet' : store.metaData?.metaNoSnippet ?? '',
      'meta_max_snippet' : store.metaData?.metaMaxSnippet.toString() ?? '',
      'meta_max_snippet_value' : store.metaData?.metaMaxSnippetValue.toString() ?? '',
      'meta_max_video_preview' : store.metaData?.metaMaxVideoPreview.toString() ?? '',
      'meta_max_video_preview_value' : store.metaData?.metaMaxVideoPreviewValue.toString() ?? '',
      'meta_max_image_preview' : store.metaData?.metaMaxImagePreview.toString() ?? '',
      'meta_max_image_preview_value' : store.metaData?.metaMaxImagePreviewValue ?? '',
    });
    Response response = await apiClient.postMultipartData(AppConstants.vendorBasicInfoUpdateUri, fields, [MultipartBody('logo', logo), MultipartBody('cover_photo', cover), MultipartBody('meta_image', metaImage)]);
    return (response.statusCode == 200);
  }

  @override
  Future<bool> updateStore(Store store, String min, String max, String type) async {
    Map<String, String> fields = {};
    fields.addAll(<String, String>{
      '_method': 'put', 'schedule_order': store.scheduleOrder! ? '1' : '0',
      'minimum_order': store.minimumOrder.toString(), 'delivery': store.delivery! ? '1' : '0',
      'take_away': store.takeAway! ? '1' : '0', 'gst_status': store.gstStatus! ? '1' : '0', 'gst': store.gstCode!,
      'minimum_delivery_charge': store.minimumShippingCharge.toString(), 'per_km_delivery_charge': store.perKmShippingCharge.toString(),
      'veg': store.veg.toString(), 'non_veg': store.nonVeg.toString(),
      'halal_tag_status': store.isHalalActive! ? '1' : '0',
      'show_low_stock_count': store.showLowStockCount == true ? '1' : '0',
      'order_place_to_schedule_interval': store.orderPlaceToScheduleInterval.toString(), 'minimum_delivery_time': min,
      'maximum_delivery_time': max, 'delivery_time_type': type, 'prescription_order': store.prescriptionStatus! ? '1' : '0', 'repeat_order': store.repeatOrder == true ? '1' : '0',
      'cutlery': store.cutlery! ? '1' : '0', 'free_delivery': store.freeDelivery! ? '1' : '0',
      'extra_packaging_status': store.extraPackagingStatus! ? '1' : '0', 'extra_packaging_amount': store.extraPackagingAmount!.toString(),
      'minimum_stock_for_warning': store.minimumStockForWarning?.toString() ?? '0',
    });
    if(store.maximumShippingCharge != null){
      fields.addAll({'maximum_delivery_charge':  store.maximumShippingCharge.toString()});
    }

    debugPrint('SENDING TO API - Halal: ${store.isHalalActive}, Veg: ${store.veg}, Non-Veg: ${store.nonVeg}');
    debugPrint('API Fields: $fields');
    
    Response response = await apiClient.postData(AppConstants.vendorUpdateUri, fields);

    debugPrint('API RESPONSE - Status: ${response.statusCode}, Body: ${response.body}');
    
    return (response.statusCode == 200);
  }

  @override
  Future<Response> addItem(Item item, XFile? metaImage, XFile? image, List<XFile> images, XFile? video, String? videoLink, bool isVideoLink, bool removeSavedVideo, List<String> savedImages, Map<String, String> attributes, bool isAdd, String tags, String nutrition, String allergicIngredients, String genericName,) async {
    Map<String, String> fields = {};
    fields.addAll(<String, String>{
      'price': item.price.toString(), 'discount': item.discount.toString(), 'veg': item.veg.toString(),
      'discount_type': item.discountType!, 'category_id': item.categoryIds![0].id!,
      'translations': jsonEncode(item.translations), 'tags': tags,
    });
    // 0 means "no limit" in the app, but the API rejects anything below 1; leave it out instead.
    if((item.maxOrderQuantity ?? 0) > 0) {
      fields['maximum_cart_quantity'] = item.maxOrderQuantity.toString();
    }
    if(Get.find<ProfileController>().profileModel!.stores!.module!.moduleType == 'grocery' || Get.find<ProfileController>().profileModel!.stores!.module!.moduleType == 'food') {
      fields.addAll(<String, String> {'nutritions': nutrition, 'allergies': allergicIngredients});
    }
    if(Get.find<ProfileController>().profileModel!.stores!.module!.moduleType == 'pharmacy') {
      fields.addAll(<String, String> {'generic_name': genericName});
      fields.addAll((<String, String> {'condition_id': item.conditionId!.toString()}));
    }
    if(Get.find<SplashController>().configModel!.moduleConfig!.module!.stock!) {
      fields.addAll((<String, String> {'current_stock': item.stock.toString()}));
    }
    if(Get.find<ProfileController>().profileModel!.stores!.module!.moduleType == 'pharmacy') {
      fields.addAll((<String, String> {'is_prescription_required': item.isPrescriptionRequired!.toString()}));
      fields.addAll((<String, String> {'basic': item.isBasicMedicine!.toString()}));
    }
    if(Get.find<ProfileController>().profileModel!.stores!.module!.moduleType == 'ecommerce') {
      fields.addAll((<String, String> {
        'brand_id': item.brandId.toString(),
        'meta_title' : item.metaTitle ?? '',
        'meta_description' : item.metaDescription ?? '',
        'meta_index' : item.metaData?.metaIndex.toString() ?? '',
        'meta_no_follow' : item.metaData?.metaNoFollow ?? '',
        'meta_no_image_index' : item.metaData?.metaNoImageIndex ?? '',
        'meta_no_archive' : item.metaData?.metaNoArchive ?? '',
        'meta_no_snippet' : item.metaData?.metaNoSnippet ?? '',
        'meta_max_snippet' : item.metaData?.metaMaxSnippet.toString() ?? '',
        'meta_max_snippet_value' : item.metaData?.metaMaxSnippetValue.toString() ?? '',
        'meta_max_video_preview' : item.metaData?.metaMaxVideoPreview.toString() ?? '',
        'meta_max_video_preview_value' : item.metaData?.metaMaxVideoPreviewValue.toString() ?? '',
        'meta_max_image_preview' : item.metaData?.metaMaxImagePreview.toString() ?? '',
        'meta_max_image_preview_value' : item.metaData?.metaMaxImagePreviewValue ?? '',
      }));
      log('fields of add item product meta data: ${fields.toString()}');
    }

    if(Get.find<ProfileController>().profileModel!.stores!.module!.moduleType == 'grocery' || Get.find<ProfileController>().profileModel!.stores!.module!.moduleType == 'food') {
      fields.addAll((<String, String> {'is_halal': item.isHalal.toString()}));
    }
    if(Get.find<SplashController>().configModel!.moduleConfig!.module!.unit! && item.unitType != null) {
      fields.addAll((<String, String> {'unit': item.unitType!}));
    }
    if(Get.find<SplashController>().configModel!.moduleConfig!.module!.itemAvailableTime!) {
      fields.addAll((<String, String> {'available_time_starts': item.availableTimeStarts!, 'available_time_ends': item.availableTimeEnds!}));
    }
    String addon = '';
    for(int index=0; index<item.addOns!.length; index++) {
      addon = '$addon${index == 0 ? item.addOns![index].id : ',${item.addOns![index].id}'}';
    }
    fields.addAll(<String, String> {'addon_ids': addon});
    if(item.categoryIds!.length > 1) {
      fields.addAll(<String, String> {'sub_category_id': item.categoryIds![1].id!});
    }
    final CategoryController categoryController = Get.find<CategoryController>();
    if(categoryController.isMyCategoryFeatureEnabled && (categoryController.myCategories?.isNotEmpty ?? false) && item.storeCategoryId != null) {
      fields.addAll(<String, String> {'store_category_id': item.storeCategoryId.toString()});
    }
    if(!isAdd) {
      fields.addAll(<String, String> {'_method': 'put', 'id': item.itemId != null ? item.itemId.toString() : item.id.toString(), 'images': jsonEncode(savedImages)});
    }
    if(Get.find<SplashController>().getStoreModuleConfig().newVariation! && item.foodVariations!.isNotEmpty) {
      fields.addAll({'options': jsonEncode(item.foodVariations)});
    }
    else if(!Get.find<SplashController>().getStoreModuleConfig().newVariation! && attributes.isNotEmpty) {
      fields.addAll(attributes);
    }

    if(Get.find<SplashController>().configModel!.systemTaxType == 'product_wise'){
      fields.addAll({'tax_ids': jsonEncode(item.taxVatIds)});
    }

    List<MultipartBody> images0 = [];
    images0.add(MultipartBody('image', image));
    if(metaImage != null) {
      images0.add(MultipartBody('meta_image', metaImage));
    }
    for(int index=0; index<images.length; index++) {
      images0.add(MultipartBody('item_images[]', images[index]));
    }
    if(!isVideoLink && video != null) {
      images0.add(MultipartBody('video', video));
      fields.addAll({'video_upload_type': 'file'});
    }

    final String trimmedVideoLink = videoLink?.trim() ?? '';
    if(!isAdd) {
      final bool hasReplacementVideo = video != null || (isVideoLink && trimmedVideoLink.isNotEmpty);
      if(removeSavedVideo && !hasReplacementVideo) {
        fields.addAll({'remove_video' : "1",});
      }
    }

    if(isVideoLink) {
      fields.addAll(<String, String>{
        'video_link': trimmedVideoLink,
        'video_upload_type': 'link',
      });
    }

    fields.addAll({'removedImageKeys': jsonEncode(Get.find<StoreController>().removeImageList)});
    if(!isAdd){
      fields.addAll({'temp_product' : '1'});
    }

    Response response = await apiClient.postMultipartData(
        isAdd ? AppConstants.addItemUri : AppConstants.updateItemUri,
        fields,
        images0,
    );
    return response;
  }

  @override
  Future<bool> deleteItem(int? itemID, bool pendingItem) async {
    Response response = await apiClient.deleteData('${AppConstants.deleteItemUri}?id=$itemID${pendingItem ? '&temp_product=1' : ''}');
    return (response.statusCode == 200);
  }

  @override
  Future<List<ReviewModel>?> getStoreReviewList(int? storeID, String? searchText) async {
    List<ReviewModel>? storeReviewList;
    Response response = await apiClient.getData('${AppConstants.vendorReviewUri}?store_id=$storeID&search=$searchText');
    if(response.statusCode == 200) {
      storeReviewList = [];
      for (final review in response.dataList) {
        storeReviewList.add(ReviewModel.fromJson(review));
      }
    }
    return storeReviewList;
  }

  @override
  Future<List<ReviewModel>?> getItemReviewList(int? itemID) async {
    List<ReviewModel>? itemReviewList;
    Response response = await apiClient.getData('${AppConstants.itemReviewUri}/$itemID');
    if(response.statusCode == 200) {
      itemReviewList = [];
      for (final review in response.dataList) {
        itemReviewList.add(ReviewModel.fromJson(review));
      }
    }
    return itemReviewList;
  }

  @override
  Future<bool> updateItemStatus(int? itemID, int status) async {
    Response response = await apiClient.getData('${AppConstants.updateItemStatusUri}?id=$itemID&status=$status');
    return (response.statusCode == 200);
  }

  @override
  Future<int?> add(Schedules schedule) async {
    int? scheduleID;
    Response response = await apiClient.postData(AppConstants.addSchedule, schedule.toJson());
    if(response.statusCode == 200) {
      scheduleID = int.parse(response.contentMap['id'].toString());
    }
    return scheduleID;
  }

  @override
  Future<Response> stockUpdate(Map<String, String> data) async {
    return await apiClient.postData(AppConstants.itemStockUpdateUri, data);
  }

  @override
  Future<bool> delete(int? id) async {
    Response response = await apiClient.deleteData('${AppConstants.deleteSchedule}$id');
    return (response.statusCode == 200);
  }

  @override
  Future<List<UnitModel>?> getUnitList() async {
    List<UnitModel>? unitList;
    Response response = await apiClient.getData(AppConstants.unitListUri);
    if(response.statusCode == 200) {
      unitList = [];
      for (final unit in response.dataList) {
        unitList.add(UnitModel.fromJson(unit));
      }
    }
    return unitList;
  }

  @override
  Future<bool> updateRecommendedProductStatus(int? productID, int status) async {
    Response response = await apiClient.getData('${AppConstants.updateProductRecommendedUri}?id=$productID&status=$status');
    return (response.statusCode == 200);
  }

  @override
  Future<bool> updateOrganicProductStatus(int? productID, int status) async {
    Response response = await apiClient.getData('${AppConstants.updateProductOrganicUri}?id=$productID&organic=$status');
    return (response.statusCode == 200);
  }

  @override
  Future<bool> updateAnnouncement(int status, String announcement) async {
    Map<String, String> fields = {'announcement_status': status.toString(), 'announcement_message': announcement, '_method': 'put'};
    Response response = await apiClient.postData(AppConstants.announcementUri, fields);
    return (response.statusCode == 200);
  }

  @override
  Future update(Map<String, dynamic> body) {
    throw UnimplementedError();
  }

  @override
  Future getList() {
    throw UnimplementedError();
  }

  @override
  Future<List<BrandModel>?> getBrandList() async {
    List<BrandModel>? brands;
    // moduleId is already sent in _mainHeaders automatically; also append as query param for explicitness
    final int? moduleId = Get.find<ProfileController>().profileModel?.stores?.module?.id;
    final String uri = moduleId != null
        ? '${AppConstants.getBrandsUri}?module_id=$moduleId'
        : AppConstants.getBrandsUri;
    Response response = await apiClient.getData(uri);
    if(response.statusCode == 200) {
      brands = [];
      for (final brand in response.dataList) {
        brands.add(BrandModel.fromJson(brand));
      }
    }
    return brands;
  }

  @override
  Future<List<SuitableTagModel>?> getSuitableTagList() async {
    List<SuitableTagModel>? suitableTagList;
    Response response = await apiClient.getData(AppConstants.suitableTagUri);
    if(response.statusCode == 200) {
      suitableTagList = [];
      for (final tag in response.dataList) {
        suitableTagList.add(SuitableTagModel.fromJson(tag));
      }
    }
    return suitableTagList;
  }

  /// Medicine forms are `{id, name}` like the conditions; most installs have a handful, so one page covers them.
  @override
  Future<List<SuitableTagModel>?> getMedicineFormList() async {
    Response response = await apiClient.getData('${AppConstants.medicineFormListUri}?limit=100&offset=1');
    if(response.statusCode == 200) {
      return [for(final dynamic form in response.dataList) SuitableTagModel.fromJson(form)];
    }
    return null;
  }

  @override
  Future<bool> updateReply(int reviewID, String reply) async {
    Map<String, String> fields = {'id': reviewID.toString(), 'reply': reply, '_method': 'put'};
    Response response = await apiClient.postData(AppConstants.updateReplyUri, fields);
    return (response.statusCode == 200);
  }

  @override
  Future<List<String?>?> getNutritionSuggestionList() async {
    List<String?>? nutritionSuggestionList;
    Response response = await apiClient.getData(AppConstants.getNutritionSuggestionUri);
    if(response.statusCode == 200) {
      nutritionSuggestionList = [];
      for (final nutrition in response.dataList) {
        nutritionSuggestionList.add(nutrition is Map ? nutrition['name']?.toString() : nutrition?.toString());
      }
    }
    return nutritionSuggestionList;
  }

  @override
  Future<List<String?>?> getAllergicIngredientsSuggestionList() async {
    List<String?>? allergicIngredientsSuggestionList;
    Response response = await apiClient.getData(AppConstants.getAllergicIngredientsSuggestionUri);
    if(response.statusCode == 200) {
      allergicIngredientsSuggestionList = [];
      for (final allergicIngredients in response.dataList) {
        allergicIngredientsSuggestionList.add(allergicIngredients is Map ? allergicIngredients['name']?.toString() : allergicIngredients?.toString());
      }
    }
    return allergicIngredientsSuggestionList;
  }

  @override
  Future<List<String?>?> getGenericNameSuggestionList() async {
    List<String?>? genericNameSuggestionList;
    Response response = await apiClient.getData(AppConstants.getGenericNameSuggestionUri);
    if(response.statusCode == 200) {
      genericNameSuggestionList = [];
      for (final genericName in response.dataList) {
        genericNameSuggestionList.add(genericName is Map ? genericName['name']?.toString() : genericName?.toString());
      }
    }
    return genericNameSuggestionList;
  }

  @override
  Future<List<VatTaxModel>?> getVatTaxList() async {
    List<VatTaxModel>? vatTaxList;
    Response response = await apiClient.getData(AppConstants.vatTaxListUri);
    if(response.statusCode == 200) {
      vatTaxList = [];
      for (final vatTax in response.dataList) {
        vatTaxList.add(VatTaxModel.fromJson(vatTax));
      }
    }
    return vatTaxList;
  }

}
