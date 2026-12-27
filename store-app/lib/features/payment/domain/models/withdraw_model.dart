class WithdrawModel {
  int? id;
  double? amount;
  String? updatedAt;
  String? status;
  String? bankName;
  String? requestedAt;
  /// `manual`, `adjustment`, `disbursement` for a withdraw request; `subscription` for a package paid from the wallet.
  String? type;
  /// The admin's note on a withdraw; the package and store on a subscription payment, e.g. `Pro (Organic Shop)`.
  String? transactionNote;
  /// A short reason the row needs attention, e.g. `Store deleted`; null when there is none.
  String? warning;

  WithdrawModel({this.id, this.amount, this.updatedAt, this.status, this.bankName, this.requestedAt, this.type, this.transactionNote, this.warning});

  /// The wallet history mixes row types, and a subscription id can equal a withdraw id — `type` + `id` is the key.
  bool get isSubscription => type == 'subscription';

  WithdrawModel.fromJson(Map<String, dynamic> json) {
    id = json['id'];
    amount = json['amount'].toDouble();
    updatedAt = json['updated_at'];
    status = json['status'];
    bankName = json['bank_name'];
    requestedAt = json['requested_at'];
    type = json['type']?.toString();
    transactionNote = json['transaction_note']?.toString();
    final String? warningText = json['warning']?.toString().trim();
    warning = (warningText == null || warningText.isEmpty) ? null : warningText;
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['id'] = id;
    data['amount'] = amount;
    data['updated_at'] = updatedAt;
    data['status'] = status;
    data['bank_name'] = bankName;
    data['requested_at'] = requestedAt;
    data['type'] = type;
    data['transaction_note'] = transactionNote;
    data['warning'] = warning;
    return data;
  }
}