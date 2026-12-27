import 'package:sixam_mart_store/helper/data_parser_helper.dart';

class DeliveryManModel {
  int? id;
  String? fName;
  String? lName;
  String? phone;
  String? email;
  String? identityNumber;
  String? identityType;
  List<String>? identityImageFullUrl;
  String? imageFullUrl;
  bool? status;
  int? active;
  int? earning;
  String? type;
  int? ordersCount;
  double? avgRating;
  int? ratingCount;
  double? cashInHands;
  int? zoneId;

  DeliveryManModel({
    this.id,
    this.fName,
    this.lName,
    this.phone,
    this.email,
    this.identityNumber,
    this.identityType,
    this.identityImageFullUrl,
    this.imageFullUrl,
    this.status,
    this.active,
    this.earning,
    this.type,
    this.ordersCount,
    this.avgRating,
    this.ratingCount,
    this.cashInHands,
    this.zoneId,
  });

  DeliveryManModel.fromJson(Map<String, dynamic> json) {
    id = json['id'];
    fName = json['f_name'];
    lName = json['l_name'];
    phone = json['phone'];
    email = json['email'];
    identityNumber = json['identity_number'];
    identityType = json['identity_type'];
    // The API can send null entries for images it can't resolve.
    identityImageFullUrl = json['identity_image_full_url'] is List ? (json['identity_image_full_url'] as List).whereType<String>().toList() : [];
    imageFullUrl = json['image_full_url'];
    status = DataParserHelper.parseBool(json['status']);
    active = DataParserHelper.parseInt(json['active']);
    earning = DataParserHelper.parseInt(json['earning']);
    type = json['type'];
    ordersCount = DataParserHelper.parseInt(json['orders_count']);
    avgRating = json['avg_rating']?.toDouble();
    ratingCount = DataParserHelper.parseInt(json['rating_count']);
    cashInHands = json['cash_in_hands']?.toDouble();
    zoneId = int.tryParse(json['zone_id'].toString());
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['id'] = id;
    data['f_name'] = fName;
    data['l_name'] = lName;
    data['phone'] = phone;
    data['email'] = email;
    data['identity_number'] = identityNumber;
    data['identity_type'] = identityType;
    data['identity_image_full_url'] = identityImageFullUrl;
    data['image_full_url'] = imageFullUrl;
    data['status'] = status;
    data['active'] = active;
    data['earning'] = earning;
    data['type'] = type;
    data['orders_count'] = ordersCount;
    data['avg_rating'] = avgRating;
    data['rating_count'] = ratingCount;
    data['cash_in_hands'] = cashInHands;
    data['zone_id'] = zoneId;
    return data;
  }
}