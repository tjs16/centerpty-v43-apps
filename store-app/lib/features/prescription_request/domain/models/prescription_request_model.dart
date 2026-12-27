import 'package:sixam_mart_store/helper/data_parser_helper.dart';

class PrescriptionRequestModel {
  int? id;
  List<String>? images;
  String? orderType;
  String? deliveryAddress;
  String? zipCode;
  String? createdAt;
  PrescriptionCustomerModel? customer;
  String? status;
  String? statusDate;
  String? instructions;
  bool? canSubmitOffer;
  String? offerBlockedReason;
  PrescriptionOfferModel? offer;

  PrescriptionRequestModel({
    this.id, this.images, this.orderType, this.createdAt, this.customer, this.status, this.statusDate,
    this.instructions, this.canSubmitOffer, this.offerBlockedReason, this.offer,
  });

  PrescriptionRequestModel.fromJson(Map<String, dynamic> json) {
    id = DataParserHelper.parseInt(json['id'], keepDefaultZero: false);
    if(json['images'] is List) {
      images = (json['images'] as List).whereType<String>().toList();
    }
    orderType = json['order_type']?.toString();
    // Details only: `address` is the delivery address object (a plain string is read as the address text).
    final dynamic address = json['address'];
    deliveryAddress = (address is Map ? address['address'] : address)?.toString();
    zipCode = (json['area_name'] ?? (address is Map ? address['area_name'] : null))?.toString();
    createdAt = json['created_at']?.toString();
    customer = json['customer'] is Map ? PrescriptionCustomerModel.fromJson(Map<String, dynamic>.from(json['customer'])) : null;
    status = json['status']?.toString();
    statusDate = json['status_date']?.toString();
    instructions = json['instructions']?.toString();
    canSubmitOffer = json['can_submit_offer'] == null ? null : DataParserHelper.parseBool(json['can_submit_offer']);
    offerBlockedReason = json['offer_blocked_reason']?.toString();
    offer = json['offer'] is Map ? PrescriptionOfferModel.fromJson(Map<String, dynamic>.from(json['offer'])) : null;
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['id'] = id;
    data['images'] = images;
    data['order_type'] = orderType;
    data['created_at'] = createdAt;
    data['customer'] = customer?.toJson();
    data['status'] = status;
    data['status_date'] = statusDate;
    data['instructions'] = instructions;
    data['can_submit_offer'] = canSubmitOffer;
    data['offer_blocked_reason'] = offerBlockedReason;
    data['offer'] = offer?.toJson();
    return data;
  }
}

class PrescriptionCustomerModel {
  int? id;
  String? name;
  String? phone;
  String? imageFullUrl;

  PrescriptionCustomerModel({this.id, this.name, this.phone, this.imageFullUrl});

  PrescriptionCustomerModel.fromJson(Map<String, dynamic> json) {
    id = DataParserHelper.parseInt(json['id'], keepDefaultZero: false);
    name = json['name']?.toString();
    phone = json['phone']?.toString();
    imageFullUrl = json['image_full_url']?.toString();
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['id'] = id;
    data['name'] = name;
    data['phone'] = phone;
    data['image_full_url'] = imageFullUrl;
    return data;
  }
}

class PrescriptionOfferModel {
  int? id;
  String? status;
  List<PrescriptionOfferItemModel>? availableItems;
  List<PrescriptionOfferItemModel>? unavailableItems;
  double? subtotal;
  double? deliveryFee;
  double? total;

  PrescriptionOfferModel({this.id, this.status, this.availableItems, this.unavailableItems, this.subtotal, this.deliveryFee, this.total});

  PrescriptionOfferModel.fromJson(Map<String, dynamic> json) {
    id = DataParserHelper.parseInt(json['id'], keepDefaultZero: false);
    status = json['status']?.toString();
    if(json['available_items'] is List) {
      availableItems = (json['available_items'] as List).whereType<Map>()
          .map((item) => PrescriptionOfferItemModel.fromJson(Map<String, dynamic>.from(item))).toList();
    }
    if(json['unavailable_items'] is List) {
      unavailableItems = (json['unavailable_items'] as List).whereType<Map>()
          .map((item) => PrescriptionOfferItemModel.fromJson(Map<String, dynamic>.from(item))).toList();
    }
    subtotal = DataParserHelper.parseDouble(json['subtotal'], keepDefaultZero: false);
    deliveryFee = DataParserHelper.parseDouble(json['delivery_fee'], keepDefaultZero: false);
    total = DataParserHelper.parseDouble(json['total'], keepDefaultZero: false);
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['id'] = id;
    data['status'] = status;
    data['available_items'] = availableItems?.map((item) => item.toJson()).toList();
    data['unavailable_items'] = unavailableItems?.map((item) => item.toJson()).toList();
    data['subtotal'] = subtotal;
    data['delivery_fee'] = deliveryFee;
    data['total'] = total;
    return data;
  }
}

class PrescriptionOfferItemModel {
  int? id;
  int? itemId;
  String? name;
  String? imageFullUrl;
  String? unitType;
  String? strength;
  dynamic variant;
  int? quantity;
  double? basePrice;
  double? discount;
  String? discountType;
  double? price;
  List<PrescriptionOfferItemModel>? alternatives;

  PrescriptionOfferItemModel({
    this.id, this.itemId, this.name, this.imageFullUrl, this.unitType, this.strength, this.variant,
    this.quantity, this.basePrice, this.discount, this.discountType, this.price, this.alternatives,
  });

  PrescriptionOfferItemModel.fromJson(Map<String, dynamic> json) {
    id = DataParserHelper.parseInt(json['id'], keepDefaultZero: false);
    itemId = DataParserHelper.parseInt(json['item_id'], keepDefaultZero: false);
    name = json['name']?.toString();
    imageFullUrl = json['image_full_url']?.toString();
    unitType = json['unit_type']?.toString();
    strength = json['strength']?.toString();
    variant = json['variant'];
    quantity = DataParserHelper.parseInt(json['quantity'], keepDefaultZero: false);
    basePrice = DataParserHelper.parseDouble(json['base_price'], keepDefaultZero: false);
    discount = DataParserHelper.parseDouble(json['discount'], keepDefaultZero: false);
    discountType = json['discount_type']?.toString();
    price = DataParserHelper.parseDouble(json['price'], keepDefaultZero: false);
    if(json['alternatives'] is List) {
      alternatives = (json['alternatives'] as List).whereType<Map>()
          .map((item) => PrescriptionOfferItemModel.fromJson(Map<String, dynamic>.from(item))).toList();
    }
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['id'] = id;
    data['item_id'] = itemId;
    data['name'] = name;
    data['image_full_url'] = imageFullUrl;
    data['unit_type'] = unitType;
    data['strength'] = strength;
    data['variant'] = variant;
    data['quantity'] = quantity;
    data['base_price'] = basePrice;
    data['discount'] = discount;
    data['discount_type'] = discountType;
    data['price'] = price;
    data['alternatives'] = alternatives?.map((item) => item.toJson()).toList();
    return data;
  }
}
