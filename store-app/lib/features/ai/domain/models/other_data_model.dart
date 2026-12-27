import 'package:sixam_mart_store/helper/data_parser_helper.dart';

class OtherDataModel {
  GeneralData? generalData;
  PriceData? priceData;

  OtherDataModel({this.generalData, this.priceData});

  OtherDataModel.fromJson(Map<String, dynamic> json) {
    generalData = json['generalData'] != null ? GeneralData.fromJson(json['generalData']) : null;
    priceData = json['priceData'] != null ? PriceData.fromJson(json['priceData']) : null;
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    if (generalData != null) {
      data['generalData'] = generalData!.toJson();
    }
    if (priceData != null) {
      data['priceData'] = priceData!.toJson();
    }
    return data;
  }
}

class GeneralData {
  Data? data;

  GeneralData({this.data});

  GeneralData.fromJson(Map<String, dynamic> json) {
    data = json['data'] != null ? Data.fromJson(json['data']) : null;
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    if (this.data != null) {
      data['data'] = this.data!.toJson();
    }
    return data;
  }
}

class Data {
  String? categoryName;
  String? subCategoryName;
  List<String>? nutrition;
  List<String>? allergy;
  String? productType;
  List<String>? searchTags;
  bool? isHalal;
  bool? isOrganic;
  String? units;
  String? availableTimeStarts;
  String? availableTimeEnds;
  int? categoryId;
  int? subCategoryId;
  int? unitId;
  List<String>? addonsNames;
  List<int>? addonsIds;
  // Pharmacy only.
  List<String>? genericNames;
  String? strength;
  bool? isBasicMedicine;
  bool? isPrescriptionRequired;
  int? conditionId;
  int? storeCategoryId;
  List<int>? taxIds;

  Data({
    this.categoryName,
    this.subCategoryName,
    this.nutrition,
    this.allergy,
    this.productType,
    this.searchTags,
    this.isHalal,
    this.isOrganic,
    this.units,
    this.availableTimeStarts,
    this.availableTimeEnds,
    this.categoryId,
    this.subCategoryId,
    this.unitId,
    this.addonsNames,
    this.addonsIds,
    this.genericNames,
    this.strength,
    this.isBasicMedicine,
    this.isPrescriptionRequired,
    this.conditionId,
    this.storeCategoryId,
    this.taxIds,
  });

  Data.fromJson(Map<String, dynamic> json) {
    categoryName = json['category_name'];
    subCategoryName = json['sub_category_name'];
    nutrition = _toStringList(json['nutrition']);
    allergy = _toStringList(json['allergy']);
    productType = json['product_type'];
    searchTags = _toStringList(json['search_tags']);
    isHalal = DataParserHelper.parseBool(json['is_halal']);
    isOrganic = DataParserHelper.parseBool(json['is_organic']);
    units = json['units'];
    availableTimeStarts = json['available_time_starts'];
    availableTimeEnds = json['available_time_ends'];
    categoryId = json['category_id'];
    subCategoryId = json['sub_category_id'];
    unitId = json['unit_id'];
    addonsNames = _toStringList(json['addonsNames']);
    addonsIds = _toIntList(json['addonsIds']);
    genericNames = _toStringList(json['generic_names']);
    strength = json['strength']?.toString();
    isBasicMedicine = DataParserHelper.parseBool(json['is_basic_medicine']);
    isPrescriptionRequired = DataParserHelper.parseBool(json['is_prescription_required']);
    conditionId = _toInt(json['condition_id']);
    storeCategoryId = _toInt(json['store_category_id']);
    taxIds = _toIntList(json['tax_ids']);
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['category_name'] = categoryName;
    data['sub_category_name'] = subCategoryName;
    data['nutrition'] = nutrition;
    data['allergy'] = allergy;
    data['product_type'] = productType;
    data['search_tags'] = searchTags;
    data['is_halal'] = isHalal;
    data['is_organic'] = isOrganic;
    data['units'] = units;
    data['available_time_starts'] = availableTimeStarts;
    data['available_time_ends'] = availableTimeEnds;
    data['category_id'] = categoryId;
    data['sub_category_id'] = subCategoryId;
    data['unit_id'] = unitId;
    data['addonsNames'] = addonsNames;
    data['addonsIds'] = addonsIds;
    data['generic_names'] = genericNames;
    data['strength'] = strength;
    data['is_basic_medicine'] = isBasicMedicine;
    data['is_prescription_required'] = isPrescriptionRequired;
    data['condition_id'] = conditionId;
    data['store_category_id'] = storeCategoryId;
    data['tax_ids'] = taxIds;
    return data;
  }
}

class PriceData {
  double? unitPrice;
  int? minimumOrderQuantity;
  double? discountAmount;
  String? discountType;
  int? totalStock;
  int? maxOrderQuantity;

  PriceData({
    this.unitPrice,
    this.minimumOrderQuantity,
    this.discountAmount,
    this.discountType,
    this.totalStock,
    this.maxOrderQuantity,
  });

  PriceData.fromJson(Map<String, dynamic> json) {
    unitPrice = _toDouble(json['unit_price']);
    minimumOrderQuantity = _toInt(json['minimum_order_quantity']);
    discountAmount = _toDouble(json['discount_amount']);
    discountType = json['discount_type']?.toString();
    totalStock = _toInt(json['total_stock'] ?? json['current_stock'] ?? json['stock']);
    maxOrderQuantity = _toInt(json['max_order_quantity']);
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['unit_price'] = unitPrice;
    data['minimum_order_quantity'] = minimumOrderQuantity;
    data['discount_amount'] = discountAmount;
    data['discount_type'] = discountType;
    data['total_stock'] = totalStock;
    data['max_order_quantity'] = maxOrderQuantity;
    return data;
  }
}

// The AI sometimes sends a list key as "" or a comma-separated string instead of a list.
List<String>? _toStringList(dynamic value) {
  if (value is List) {
    return [for (final item in value) if (item != null && item.toString().trim().isNotEmpty) item.toString().trim()];
  } else if (value is String) {
    return [for (final item in value.split(',')) if (item.trim().isNotEmpty) item.trim()];
  }
  return null;
}

List<int>? _toIntList(dynamic value) => _toStringList(value)?.map(int.tryParse).whereType<int>().toList();

int? _toInt(dynamic value) {
  if (value == null) {
    return null;
  } else if (value is int) {
    return value;
  } else if (value is num) {
    return value.toInt();
  }

  return int.tryParse(value.toString());
}

double? _toDouble(dynamic value) {
  if (value == null) {
    return null;
  } else if (value is double) {
    return value;
  } else if (value is num) {
    return value.toDouble();
  }

  return double.tryParse(value.toString());
}
