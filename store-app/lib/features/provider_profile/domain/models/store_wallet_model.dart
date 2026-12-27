/// `GET business/store-wallet?store_id=` (tracker 2.5): one store's earnings. The wallet in
/// `vendor/profile` is the vendor's, shared by every store, so a store's own numbers come from here.
class StoreWalletModel {
  int? storeId;
  double totalEarning = 0;
  double adminCommission = 0;
  double todaysEarning = 0;
  double thisWeekEarning = 0;
  double thisMonthEarning = 0;

  StoreWalletModel.fromJson(Map<String, dynamic> json) {
    storeId = int.tryParse(json['store_id'].toString());
    totalEarning = _toDouble(json['total_earning']);
    adminCommission = _toDouble(json['admin_commission']);
    todaysEarning = _toDouble(json['todays_earning']);
    thisWeekEarning = _toDouble(json['this_week_earning']);
    thisMonthEarning = _toDouble(json['this_month_earning']);
  }

  static double _toDouble(dynamic value) => double.tryParse(value.toString()) ?? 0;
}
