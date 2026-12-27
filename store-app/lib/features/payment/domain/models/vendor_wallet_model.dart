import 'package:sixam_mart_store/helper/data_parser_helper.dart';

/// The vendor's wallet, the `wallet` object of `GET vendor/business/profile` (backend doc
/// vendor-wallet-api.md; `vendor/profile` carries the same one): 13 keys, never null, amounts in the base
/// currency. It is the vendor's, shared by every store, so the `storeId` header changes none of it.
class VendorWalletModel {
  final double balance;
  final double cashInHands;
  final double totalEarning;
  final double pendingWithdraw;
  final double totalWithdrawn;
  final double payableBalance;
  final double withdrawAbleBalance;
  final bool adjustable;
  final bool showPayNowButton;
  final double dynamicBalance;

  /// Already translated by the server: show it, never compare it. Branch on the numbers instead.
  final String? dynamicBalanceType;
  final bool overFlowWarning;
  final bool overFlowBlockWarning;

  const VendorWalletModel({
    this.balance = 0,
    this.cashInHands = 0,
    this.totalEarning = 0,
    this.pendingWithdraw = 0,
    this.totalWithdrawn = 0,
    this.payableBalance = 0,
    this.withdrawAbleBalance = 0,
    this.adjustable = false,
    this.showPayNowButton = false,
    this.dynamicBalance = 0,
    this.dynamicBalanceType,
    this.overFlowWarning = false,
    this.overFlowBlockWarning = false,
  });

  static double _amount(dynamic value) => double.tryParse(value.toString()) ?? 0;

  factory VendorWalletModel.fromJson(Map<dynamic, dynamic> json) {
    return VendorWalletModel(
      balance: _amount(json['balance']),
      cashInHands: _amount(json['cash_in_hands']),
      totalEarning: _amount(json['total_earning']),
      pendingWithdraw: _amount(json['pending_withdraw']),
      totalWithdrawn: _amount(json['total_withdrawn']),
      payableBalance: _amount(json['payable_balance']),
      withdrawAbleBalance: _amount(json['withdraw_able_balance']),
      adjustable: DataParserHelper.parseBool(json['adjust_able']),
      showPayNowButton: DataParserHelper.parseBool(json['show_pay_now_button']),
      dynamicBalance: _amount(json['dynamic_balance']),
      dynamicBalanceType: json['dynamic_balance_type']?.toString(),
      overFlowWarning: DataParserHelper.parseBool(json['over_flow_warning']),
      overFlowBlockWarning: DataParserHelper.parseBool(json['over_flow_block_warning']),
    );
  }
}
