import 'package:sixam_mart_store/helper/data_parser_helper.dart';

class PrescriptionMedicineModel {
  int? itemId;
  dynamic variant;
  String? name;
  String? imageFullUrl;
  String? subtitle;
  String? unitType;
  double? price;
  String? priceLabel;
  double? discount;
  String? discountType;
  int? stock;

  PrescriptionMedicineModel({
    this.itemId, this.variant, this.name, this.imageFullUrl, this.subtitle, this.unitType, this.price,
    this.priceLabel, this.discount, this.discountType, this.stock,
  });

  PrescriptionMedicineModel.fromJson(Map<String, dynamic> json) {
    itemId = DataParserHelper.parseInt(json['item_id'], keepDefaultZero: false);
    variant = json['variant'];
    name = json['name']?.toString();
    imageFullUrl = json['image_full_url']?.toString();
    subtitle = json['subtitle']?.toString();
    unitType = json['unit_type']?.toString();
    price = DataParserHelper.parseDouble(json['price'], keepDefaultZero: false);
    priceLabel = json['price_label']?.toString();
    discount = DataParserHelper.parseDouble(json['discount'], keepDefaultZero: false);
    discountType = json['discount_type']?.toString();
    stock = DataParserHelper.parseInt(json['stock'], keepDefaultZero: false);
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['item_id'] = itemId;
    data['variant'] = variant;
    data['name'] = name;
    data['image_full_url'] = imageFullUrl;
    data['subtitle'] = subtitle;
    data['unit_type'] = unitType;
    data['price'] = price;
    data['price_label'] = priceLabel;
    data['discount'] = discount;
    data['discount_type'] = discountType;
    data['stock'] = stock;
    return data;
  }
}

/// One medicine the store is offering, with the quantity it will send.
class PrescriptionOfferLine {
  final PrescriptionMedicineModel medicine;
  int quantity;

  PrescriptionOfferLine({required this.medicine, this.quantity = 1});

  Map<String, dynamic> toJson() => {'item_id': medicine.itemId, 'variant': medicine.variant, 'quantity': quantity};
}

/// One medicine the store does not have: a typed name plus the store items offered instead.
class PrescriptionUnavailableLine {
  static int _nextKey = 0;

  /// Stable per entry, so its text field keeps its state when an earlier entry is removed.
  final int key = _nextKey++;
  String name;
  /// An out-of-stock medicine of this store picked from the suggestions; null when the name was only typed.
  PrescriptionMedicineModel? medicine;
  final List<PrescriptionOfferLine> alternatives;

  PrescriptionUnavailableLine({this.name = '', this.medicine, List<PrescriptionOfferLine>? alternatives}) : alternatives = alternatives ?? [];

  Map<String, dynamic> toJson() => {
    if(medicine != null) ...{'item_id': medicine!.itemId, 'variant': medicine!.variant} else 'name': name.trim(),
    'alternatives': alternatives.map((line) => line.toJson()).toList(),
  };
}
