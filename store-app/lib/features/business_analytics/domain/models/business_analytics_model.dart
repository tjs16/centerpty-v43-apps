class BusinessAnalyticsModel {
  String? period;
  int? totalStores;
  int? totalItems;
  int? totalOrders;
  double? totalEarning;
  int? requestedStores;
  bool? hasStore;
  /// `rental_providers.total_items` — vehicles.
  int? vehicleItems;
  /// `service_providers.total_items` — services.
  int? serviceItems;

  /// Items across every module: store items + vehicles + services.
  int get allItems => (totalItems ?? 0) + (vehicleItems ?? 0) + (serviceItems ?? 0);

  BusinessAnalyticsModel({this.period, this.totalStores, this.totalItems, this.totalOrders, this.totalEarning, this.requestedStores, this.hasStore, this.vehicleItems, this.serviceItems});

  BusinessAnalyticsModel.fromJson(Map<String, dynamic> json) {
    period = json['period'];
    totalStores = int.tryParse(json['total_stores'].toString()) ?? 0;
    totalItems = int.tryParse(json['total_items'].toString()) ?? 0;
    totalOrders = int.tryParse(json['total_orders'].toString()) ?? 0;
    totalEarning = double.tryParse(json['total_earning'].toString()) ?? 0;
    requestedStores = int.tryParse(json['requested_stores'].toString()) ?? 0;
    hasStore = json['has_store'] == true || json['has_store'] == 1;
    final rental = json['rental_providers'];
    final service = json['service_providers'];
    vehicleItems = rental is Map ? int.tryParse(rental['total_items'].toString()) ?? 0 : 0;
    serviceItems = service is Map ? int.tryParse(service['total_items'].toString()) ?? 0 : 0;
  }
}
