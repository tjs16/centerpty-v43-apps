import 'dart:convert';

import 'package:image_picker/image_picker.dart';
import 'package:sixam_mart_store/api/api_client.dart';
import 'package:sixam_mart_store/features/profile/domain/models/profile_model.dart';
import 'package:sixam_mart_store/features/store/domain/models/attribute_model.dart';
import 'package:sixam_mart_store/features/store/domain/models/item_model.dart';
import 'package:sixam_mart_store/features/store/domain/models/variant_type_model.dart';

/// A new medicine request: `POST item/store` as multipart, without `item_id`.
class ItemRequestBody {
  final List<String> locales;
  /// Index 0 is the Default tab, and each index after it the matching locale's tab.
  final List<String> names;
  final List<String> shortDescriptions;
  final List<String> descriptions;
  final String? categoryId;
  final String? subCategoryId;
  final String? storeCategoryId;
  final String strength;
  final String? conditionId;
  final String manufacturer;
  final String genericName;
  final bool isBasicMedicine;
  final bool isPrescriptionRequired;
  final List<int> alternativeIds;
  final String? unitId;
  final String unitValue;
  final String price;
  final String? discount;
  final String? discountType;
  final String? maxOrderQuantity;
  final String? stock;
  final List<int>? taxVatIds;
  final List<AttributeModel> attributes;
  final List<VariantTypeModel> variantTypes;
  final List<String> tags;
  final String? videoLink;
  final XFile thumbnail;
  final List<XFile> additionalImages;
  final XFile? video;
  final String metaTitle;
  final String metaDescription;
  final MetaSeoData metaData;
  final XFile? metaImage;

  ItemRequestBody({
    required this.locales, required this.names, required this.shortDescriptions, required this.descriptions,
    required this.categoryId, this.subCategoryId, this.storeCategoryId, required this.strength, this.conditionId,
    required this.manufacturer, required this.genericName, required this.isBasicMedicine, required this.isPrescriptionRequired,
    required this.alternativeIds, this.unitId, required this.unitValue, required this.price,
    this.discount, this.discountType, this.maxOrderQuantity, this.stock, this.taxVatIds,
    required this.attributes, required this.variantTypes, required this.tags, this.videoLink,
    required this.thumbnail, required this.additionalImages, this.video,
    required this.metaTitle, required this.metaDescription, required this.metaData, this.metaImage,
  });

  /// A language left empty repeats the Default tab's text.
  List<Translation> get _translations {
    final List<Translation> translations = [];
    void add(String locale, String key, List<String> values, int index) {
      final String value = values[index].trim().isNotEmpty ? values[index].trim() : values[0].trim();
      if(value.isNotEmpty) {
        translations.add(Translation(locale: locale, key: key, value: value));
      }
    }
    for(int index = 0; index < locales.length; index++) {
      add(locales[index], 'name', names, index + 1);
      add(locales[index], 'short_description', shortDescriptions, index + 1);
      add(locales[index], 'description', descriptions, index + 1);
    }
    return translations;
  }

  Map<String, String> toFields() {
    final List<AttributeModel> active = attributes.where((attribute) => attribute.active).toList();
    return {
      'translations': jsonEncode(_translations),
      'category_id': categoryId ?? '',
      'sub_category_id': ?subCategoryId,
      'store_category_id': ?storeCategoryId,
      'strength': strength.trim(),
      'condition_id': ?conditionId,
      if(manufacturer.trim().isNotEmpty) 'manufacturer': manufacturer.trim(),
      if(genericName.trim().isNotEmpty) 'generic_name': genericName.trim(),
      'basic': isBasicMedicine ? '1' : '0',
      'is_prescription_required': isPrescriptionRequired ? '1' : '0',
      if(alternativeIds.isNotEmpty) 'alternative_ids': jsonEncode(alternativeIds),
      'unit': ?unitId,
      if(unitValue.trim().isNotEmpty) 'unit_value': unitValue.trim(),
      'price': price.trim(),
      if(discount != null && discount!.trim().isNotEmpty) 'discount': discount!.trim(),
      if(discountType != null && discountType!.trim().isNotEmpty) 'discount_type': discountType!.trim(),
      if(maxOrderQuantity != null && maxOrderQuantity!.trim().isNotEmpty) 'maximum_cart_quantity': maxOrderQuantity!.trim(),
      if(stock != null && stock!.trim().isNotEmpty) 'current_stock': stock!.trim(),
      if(taxVatIds != null && taxVatIds!.isNotEmpty) 'tax_ids': jsonEncode(taxVatIds),
      if(tags.isNotEmpty) 'tags': tags.join(','),
      if(video != null) 'video_upload_type': 'file'
      else if(videoLink?.trim().isNotEmpty ?? false) 'video_upload_type': 'link',
      if(video == null && (videoLink?.trim().isNotEmpty ?? false)) 'video_link': videoLink!.trim(),
      if(metaTitle.trim().isNotEmpty) 'meta_title': metaTitle.trim(),
      if(metaDescription.trim().isNotEmpty) 'meta_description': metaDescription.trim(),
      'meta_index': ?metaData.metaIndex,
      'meta_no_follow': ?metaData.metaNoFollow,
      'meta_no_image_index': ?metaData.metaNoImageIndex,
      'meta_no_archive': ?metaData.metaNoArchive,
      'meta_no_snippet': ?metaData.metaNoSnippet,
      'meta_max_snippet': ?metaData.metaMaxSnippet,
      if(metaData.metaMaxSnippetValue?.isNotEmpty ?? false) 'meta_max_snippet_value': metaData.metaMaxSnippetValue!,
      'meta_max_video_preview': ?metaData.metaMaxVideoPreview,
      if(metaData.metaMaxVideoPreviewValue?.isNotEmpty ?? false) 'meta_max_video_preview_value': metaData.metaMaxVideoPreviewValue!,
      'meta_max_image_preview': ?metaData.metaMaxImagePreview,
      'meta_max_image_preview_value': ?metaData.metaMaxImagePreviewValue,
      if(variantTypes.isNotEmpty) ...{
        'attribute_id': jsonEncode(active.map((attribute) => attribute.attribute.id).toList()),
        'choice_no': jsonEncode(active.map((attribute) => attribute.attribute.id).toList()),
        'choice': jsonEncode(active.map((attribute) => attribute.attribute.name).toList()),
        for(final AttributeModel attribute in active)
          'choice_options_${attribute.attribute.id}': jsonEncode([attribute.variants.map((variant) => variant.replaceAll(' ', '')).join(',')]),
        for(final VariantTypeModel type in variantTypes) ...{
          'price_${type.variantType.replaceAll(' ', '')}': type.priceController.text.trim(),
          'stock_${type.variantType.replaceAll(' ', '')}': type.stockController.text.trim().isEmpty ? '0' : type.stockController.text.trim(),
        },
      },
    };
  }

  List<MultipartBody> toFiles() => [
    MultipartBody('image', thumbnail),
    for(final XFile image in additionalImages) MultipartBody('item_images[]', image),
    if(video != null) MultipartBody('video', video),
    if(metaImage != null) MultipartBody('meta_image', metaImage),
  ];
}
