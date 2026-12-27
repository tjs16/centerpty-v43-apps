class ReferralReportModel {
  List<ReferralEarnings>? referralEarnings;
  double? totalLoyaltyPointEarning;
  double? totalReferral;
  double? totalDmTips;
  double? totalDeliveryCharge;
  double? totalAdminCommission;
  String? type;
  String? limit;
  String? offset;
  int? total;

  ReferralReportModel({
    this.referralEarnings,
    this.totalLoyaltyPointEarning,
    this.totalReferral,
    this.totalDmTips,
    this.totalDeliveryCharge,
    this.totalAdminCommission,
    this.type,
    this.limit,
    this.offset,
    this.total,
  });

  ReferralReportModel.fromJson(Map<String, dynamic> json) {
    var earningList = json['refrealEarnings'] ?? json['data'];
    if (earningList != null) {
      referralEarnings = <ReferralEarnings>[];
      earningList.forEach((v) {
        referralEarnings!.add(ReferralEarnings.fromJson(v));
      });
    }
    totalLoyaltyPointEarning = json['total_loyalty_point_earning']?.toDouble();
    totalReferral = json['total_referal']?.toDouble();
    totalDmTips = json['total_dm_tips']?.toDouble();
    totalDeliveryCharge = json['total_delivery_charge']?.toDouble();
    totalAdminCommission = json['total_admin_commission']?.toDouble();
    type = json['type'];
    limit = json['pagination'] != null ? json['pagination']['per_page']?.toString() : json['limit'];
    offset = json['pagination'] != null ? json['pagination']['current_page']?.toString() : json['offset'];
    total = json['pagination'] != null ? json['pagination']['total'] : json['total'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    if (referralEarnings != null) {
      data['refrealEarnings'] = referralEarnings!.map((v) => v.toJson()).toList();
    }
    data['total_loyalty_point_earning'] = totalLoyaltyPointEarning;
    data['total_referal'] = totalReferral;
    data['total_dm_tips'] = totalDmTips;
    data['total_delivery_charge'] = totalDeliveryCharge;
    data['total_admin_commission'] = totalAdminCommission;
    data['type'] = type;
    data['limit'] = limit;
    data['offset'] = offset;
    return data;
  }
}

class ReferralEarnings {
  int? id;
  String? transactionId;
  double? amount;
  String? createdAt;

  ReferralEarnings({this.id, this.transactionId, this.amount, this.createdAt});

  ReferralEarnings.fromJson(Map<String, dynamic> json) {
    id = json['id'];
    transactionId = json['transaction_id'];
    amount = json['amount']?.toDouble();
    createdAt = json['created_at'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['id'] = id;
    data['transaction_id'] = transactionId;
    data['amount'] = amount;
    data['created_at'] = createdAt;
    return data;
  }
}
