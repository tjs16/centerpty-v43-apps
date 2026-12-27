import 'package:sixam_mart_store/features/business/domain/models/package_model.dart';

/// `GET business/stores/plan?module_id=` — the business models a new store may choose from.
class StorePlanModel {
  bool commissionOn = false;
  bool subscriptionOn = false;
  double commission = 0;
  List<Packages> packages = [];
  bool freeTrialOn = false;
  int freeTrialDays = 0;
  double walletBalance = 0;
  List<StorePlanPaymentMethod> paymentMethods = [];

  StorePlanModel.fromJson(Map<String, dynamic> json) {
    commissionOn = _toBool(json['commission_on']);
    subscriptionOn = _toBool(json['subscription_on']);
    commission = double.tryParse(json['commission'].toString()) ?? 0;
    if(json['packages'] is List) {
      for(final package in json['packages']) {
        packages.add(Packages.fromJson(Map<String, dynamic>.from(package)));
      }
    }
    final Map freeTrial = json['free_trial'] is Map ? json['free_trial'] : {};
    freeTrialOn = _toBool(freeTrial['status']);
    freeTrialDays = int.tryParse(freeTrial['days'].toString()) ?? 0;
    walletBalance = double.tryParse(json['wallet_balance'].toString()) ?? 0;
    if(json['payment_methods'] is List) {
      for(final method in json['payment_methods']) {
        if(method is Map) {
          paymentMethods.add(StorePlanPaymentMethod.fromJson(Map<String, dynamic>.from(method)));
        }
      }
    }
  }

  static bool _toBool(dynamic value) => value == true || value == 1 || value == '1';
}

/// A gateway the plan can be paid through. The tracker elides this shape, so both the
/// config's `gateway` keys and the shorter ones are read.
class StorePlanPaymentMethod {
  String? key;
  String? title;
  String? imageFullUrl;

  StorePlanPaymentMethod.fromJson(Map<String, dynamic> json) {
    key = json['gateway'] ?? json['key'] ?? json['name'];
    title = json['gateway_title'] ?? json['title'] ?? key;
    imageFullUrl = json['gateway_image_full_url'] ?? json['image_full_url'];
  }
}
