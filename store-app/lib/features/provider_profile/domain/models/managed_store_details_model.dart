import 'package:sixam_mart_store/features/provider_profile/domain/models/managed_store_model.dart';

/// `GET business/stores/details?store_id=` — everything in the 3.1 row plus what the details
/// and edit screens need.
class ManagedStoreDetailsModel extends ManagedStoreModel {
  String? zoneName;
  /// A rental store's pickup zone ids.
  /// TODO: provisional key — `business/stores/details` does not return the pickup zones yet (backend
  /// change pending). `pickup_zones` is a guess; confirm the key and shape once the server sends them.
  List<String> pickupZoneIds = [];
  double? latitude;
  double? longitude;
  String? deliveryTime;
  String? businessPlan;
  /// `business_plan` as sent: `{model, package_name, expiry_date, commission}`.
  String? businessModel;
  String? planPackageName;
  String? planExpiryDate;
  double? planCommission;
  String? tin;
  String? tinExpireDate;
  String? tinCertificateImageFullUrl;
  int? statItems;
  int? statOrders;
  double? statRating;
  int? statRatingCount;
  int? statOngoingOrders;
  int? statDeliveredOrders;
  double? statTotalEarning;

  /// Name and address per language, when the server sends `translations`; locale → value.
  final Map<String, String> nameTranslations = {};
  final Map<String, String> addressTranslations = {};

  ManagedStoreDetailsModel.fromJson(Map<String, dynamic> json) : super.fromJson(json) {
    zoneName = _text(json['zone_name']);
    if(json['pickup_zones'] is List) {
      pickupZoneIds = (json['pickup_zones'] as List).map((zone) => zone is Map ? zone['id'].toString() : zone.toString()).toList();
    }
    latitude = double.tryParse(json['latitude'].toString());
    longitude = double.tryParse(json['longitude'].toString());
    deliveryTime = _text(json['delivery_time']);
    // The tracker documents a printable string; the server sends `{model, package_name, expiry_date, commission}`.
    if(json['business_plan'] is Map) {
      final Map plan = json['business_plan'];
      businessModel = _text(plan['model']);
      planPackageName = _text(plan['package_name']);
      planExpiryDate = _text(plan['expiry_date']);
      planCommission = double.tryParse(plan['commission'].toString());
    }else {
      businessPlan = _text(json['business_plan']);
    }
    businessModel ??= storeBusinessModel;
    tin = _text(json['tin']);
    tinExpireDate = _text(json['tin_expire_date']);
    tinCertificateImageFullUrl = _text(json['tin_certificate_image_full_url']);
    final Map stats = json['stats'] is Map ? json['stats'] : {};
    // The server's `stats` carries orders and earning; the item count is the row's `items_count`.
    statItems = int.tryParse((stats['items'] ?? json['items_count']).toString()) ?? 0;
    final int totalOrders = int.tryParse((stats['total_orders'] ?? stats['orders']).toString()) ?? 0;
    final int activeOrders = int.tryParse(json['active_orders_count'].toString()) ?? 0;
    statOrders = totalOrders > activeOrders ? totalOrders : activeOrders;
    statOngoingOrders = int.tryParse((stats['ongoing_orders'] ?? json['active_orders_count']).toString()) ?? 0;
    statDeliveredOrders = int.tryParse(stats['delivered_orders'].toString()) ?? 0;
    statTotalEarning = double.tryParse(stats['total_earning'].toString()) ?? 0;
    // The ratings arrive at the top level: `avg_rating` and `rating_count`.
    statRating = double.tryParse((json['avg_rating'] ?? stats['rating']).toString()) ?? 0;
    statRatingCount = int.tryParse((json['rating_count'] ?? stats['rating_count']).toString()) ?? 0;
    if(json['translations'] is List) {
      for(final translation in json['translations']) {
        if(translation is Map && translation['locale'] != null && translation['value'] != null) {
          if(translation['key'] == 'name') {
            nameTranslations[translation['locale'].toString()] = translation['value'].toString();
          }else if(translation['key'] == 'address') {
            addressTranslations[translation['locale'].toString()] = translation['value'].toString();
          }
        }
      }
    }
  }

  /// A display string from a field that may arrive as a string, a number or an object.
  /// An object is read through its usual label keys, so one unexpected shape cannot break the screen.
  static String? _text(dynamic value) {
    if(value == null) {
      return null;
    }
    if(value is String) {
      return value;
    }
    if(value is num || value is bool) {
      return value.toString();
    }
    if(value is Map) {
      for(final String key in ['name', 'title', 'label', 'package_name', 'value', 'type']) {
        final dynamic label = value[key];
        if(label is String && label.isNotEmpty) {
          return label;
        }
      }
    }
    return null;
  }

  /// `delivery_time` arrives printed, e.g. "20-30 min"; the form needs its three parts.
  ({String min, String max, String unit})? get deliveryTimeParts {
    final RegExpMatch? match = RegExp(r'(\d+)\s*-\s*(\d+)\s*([a-zA-Z]+)').firstMatch(deliveryTime ?? '');
    if(match == null) {
      return null;
    }
    final String unit = match.group(3)!.toLowerCase();
    return (min: match.group(1)!, max: match.group(2)!, unit: unit.startsWith('h') ? 'hours' : unit.startsWith('d') ? 'days' : 'minute');
  }
}
