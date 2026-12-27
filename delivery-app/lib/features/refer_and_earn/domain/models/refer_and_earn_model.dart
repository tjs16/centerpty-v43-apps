class ReferEarningModel {
  int? total;
  String? limit;
  String? offset;
  List<ReferralEarnings>? referralEarnings;

  ReferEarningModel({this.total, this.limit, this.offset, this.referralEarnings});

  ReferEarningModel.fromJson(Map<String, dynamic> json) {
    if (json['pagination'] != null) {
      total = json['pagination']['total'];
      limit = json['pagination']['per_page']?.toString();
      offset = json['pagination']['current_page']?.toString();
    } else {
      total = json['total'];
      limit = json['limit'];
      offset = json['offset'];
    }
    var earningList = json['refrealEarnings'] ?? json['data'];
    if (earningList != null) {
      referralEarnings = <ReferralEarnings>[];
      earningList.forEach((v) {
        referralEarnings!.add(ReferralEarnings.fromJson(v));
      });
    }
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['total'] = total;
    data['limit'] = limit;
    data['offset'] = offset;
    if (referralEarnings != null) {
      data['refrealEarnings'] = referralEarnings!.map((v) => v.toJson()).toList();
    }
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