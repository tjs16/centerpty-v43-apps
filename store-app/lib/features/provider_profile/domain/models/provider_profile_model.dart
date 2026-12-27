import 'package:sixam_mart_store/features/payment/domain/models/vendor_wallet_model.dart';

class ProviderProfileModel {
  VendorWalletModel wallet = const VendorWalletModel();
  int? id;
  String? fName;
  String? lName;
  String? phone;
  String? email;
  String? address;
  String? imageFullUrl;
  bool? isEmployee;
  List<String>? roles;
  int? employeeRoleId;
  String? roleName;
  int? totalStores;
  int? totalItems;
  int? totalOrders;
  double? totalEarning;
  double? balance;
  double? cashInHands;
  double? pendingWithdraw;
  double? totalWithdrawn;

  ProviderProfileModel.fromJson(Map<String, dynamic> json) {
    final Map counters = json['counters'] is Map ? json['counters'] : {};
    final Map wallet = json['wallet'] is Map ? json['wallet'] : {};
    this.wallet = VendorWalletModel.fromJson(wallet);
    id = int.tryParse(json['id'].toString());
    fName = json['f_name'];
    lName = json['l_name'];
    phone = json['phone'];
    email = json['email'];
    address = json['address'];
    imageFullUrl = json['image_full_url'];
    isEmployee = json['is_employee'] == true || json['is_employee'] == 1;
    if (json['roles'] != null && json['roles'] is List) {
      roles = (json['roles'] as List).map((e) => e.toString()).toList();
    }
    // `employee_role` is `{id, name}` (null for the owner); `role` is the older shape. Verified
    // against the live API: this endpoint also returns the permission keys in `roles`.
    final dynamic role = json['employee_role'] ?? json['role'];
    if (role is Map) {
      employeeRoleId = int.tryParse(role['id']?.toString() ?? '');
      roleName = role['name']?.toString();
      if (roles == null && role['modules'] is List) {
        roles = (role['modules'] as List).map((e) => e.toString()).toList();
      }
    }
    totalStores = int.tryParse(counters['stores'].toString()) ?? 0;
    totalItems = int.tryParse(counters['items'].toString()) ?? 0;
    totalOrders = int.tryParse(counters['orders'].toString()) ?? 0;
    totalEarning = double.tryParse(wallet['total_earning'].toString()) ?? 0;
    balance = double.tryParse(wallet['balance'].toString()) ?? 0;
    cashInHands = double.tryParse(wallet['cash_in_hands'].toString()) ?? 0;
    pendingWithdraw = double.tryParse(wallet['pending_withdraw'].toString()) ?? 0;
    totalWithdrawn = double.tryParse(wallet['total_withdrawn'].toString()) ?? 0;
  }

  String get fullName => [fName, lName].where((name) => name != null && name.trim().isNotEmpty).join(' ');
}
