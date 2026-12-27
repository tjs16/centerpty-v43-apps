import 'package:sixam_mart_store/api/api_response.dart';

/// One page of `GET business/orders`: the rows, the tab counts and the page info.
class BusinessOrdersModel {
  Map<String, int> counts;
  List<BusinessOrderModel> orders;
  PaginationModel? pagination;

  BusinessOrdersModel({required this.counts, required this.orders, this.pagination});

  factory BusinessOrdersModel.fromJson(Map<String, dynamic> json, PaginationModel? pagination) {
    final Map<String, int> counts = {};
    if(json['counts'] is Map) {
      (json['counts'] as Map).forEach((key, value) => counts[key.toString()] = int.tryParse(value.toString()) ?? 0);
    }
    final List<BusinessOrderModel> orders = [];
    if(json['orders'] is List) {
      for(final order in json['orders']) {
        orders.add(BusinessOrderModel.fromJson(order));
      }
    }
    return BusinessOrdersModel(counts: counts, orders: orders, pagination: pagination);
  }
}

class BusinessOrderModel {
  int? id;
  String? orderType;
  String? orderStatus;
  String? createdAt;
  double? orderAmount;
  int? detailsCount;
  int? storeId;
  String? storeName;
  String? storeLogoFullUrl;
  String? moduleName;

  BusinessOrderModel.fromJson(Map<String, dynamic> json) {
    /// Each order carries its own store; read it nested, falling back to the flat order-row keys.
    final Map<String, dynamic> store = json['store'] is Map ? Map<String, dynamic>.from(json['store']) : {};
    id = int.tryParse(json['id'].toString());
    orderType = json['order_type'];
    orderStatus = json['order_status'];
    createdAt = json['created_at'];
    orderAmount = double.tryParse(json['order_amount'].toString()) ?? 0;
    detailsCount = int.tryParse(json['details_count'].toString()) ?? 0;
    storeId = int.tryParse((store['id'] ?? json['store_id']).toString());
    storeName = store['name'] ?? json['store_name'];
    storeLogoFullUrl = store['logo_full_url'] ?? json['store_logo_full_url'];
    moduleName = store['module_name'] ?? json['module_name'] ?? json['module_type'];
  }
}
