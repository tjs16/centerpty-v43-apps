import 'package:flutter_test/flutter_test.dart';
import 'package:sixam_mart_store/features/payment/domain/models/vendor_wallet_model.dart';
import 'package:sixam_mart_store/features/provider_profile/domain/models/provider_profile_model.dart';

// The example object of vendor-wallet-api.md, section 2.
const Map<String, dynamic> _wallet = {
  'balance': 900, 'cash_in_hands': 250, 'total_earning': 1000, 'pending_withdraw': 0, 'total_withdrawn': 100,
  'payable_balance': 0, 'withdraw_able_balance': 900, 'adjust_able': true, 'show_pay_now_button': false,
  'dynamic_balance': 900, 'dynamic_balance_type': 'Balance Unadjusted', 'over_flow_warning': false, 'over_flow_block_warning': false,
};

void main() {
  test('all 13 keys of the wallet object are read', () {
    final wallet = VendorWalletModel.fromJson(_wallet);
    expect(wallet.balance, 900);
    expect(wallet.cashInHands, 250);
    expect(wallet.totalEarning, 1000);
    expect(wallet.totalWithdrawn, 100);
    expect(wallet.withdrawAbleBalance, 900);
    expect(wallet.payableBalance, 0);
    expect(wallet.adjustable, isTrue);
    expect(wallet.showPayNowButton, isFalse);
    expect(wallet.dynamicBalance, 900);
    expect(wallet.dynamicBalanceType, 'Balance Unadjusted');
    expect(wallet.overFlowWarning, isFalse);
    expect(wallet.overFlowBlockWarning, isFalse);
  });

  test('a missing or empty wallet is a zero wallet, never null', () {
    final wallet = VendorWalletModel.fromJson({});
    expect(wallet.balance, 0);
    expect(wallet.adjustable, isFalse);
    expect(wallet.dynamicBalanceType, isNull);
  });

  test('amounts sent as strings or as ints are read as numbers', () {
    expect(VendorWalletModel.fromJson({'balance': '12.5', 'cash_in_hands': 3}).balance, 12.5);
    expect(VendorWalletModel.fromJson({'balance': '12.5', 'cash_in_hands': 3}).cashInHands, 3);
  });

  test('business profile carries the whole wallet, including the flags it used to lack', () {
    final profile = ProviderProfileModel.fromJson({'id': 1, 'wallet': _wallet});
    expect(profile.wallet.adjustable, isTrue);
    expect(profile.wallet.dynamicBalanceType, 'Balance Unadjusted');
    expect(profile.balance, 900);
  });

  test('business profile with no wallet gives a zero wallet', () {
    expect(ProviderProfileModel.fromJson({'id': 1}).wallet.balance, 0);
  });
}
