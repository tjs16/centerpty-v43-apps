import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:sixam_mart_store/features/home/widgets/provider/cash_limit_banner_widget.dart';
import 'package:sixam_mart_store/features/provider_profile/controllers/provider_profile_controller.dart';
import 'package:sixam_mart_store/features/provider_profile/domain/models/provider_profile_model.dart';
import 'package:sixam_mart_store/features/provider_profile/domain/services/provider_profile_service_interface.dart';
import 'package:sixam_mart_store/helper/route_helper.dart';

class _NoService implements ProviderProfileServiceInterface {
  @override
  Future<ProviderProfileModel?> getProviderProfile() async => null;
}

class _FakeProfileController extends ProviderProfileController {
  final ProviderProfileModel? model;
  _FakeProfileController(this.model) : super(providerProfileServiceInterface: _NoService());

  @override
  ProviderProfileModel? get providerProfile => model;
}

ProviderProfileModel _profile({bool warn = false, bool block = false}) =>
    ProviderProfileModel.fromJson({'id': 1, 'wallet': {'over_flow_warning': warn, 'over_flow_block_warning': block}});

Future<void> _show(WidgetTester tester, ProviderProfileModel? model, {bool canViewWallet = true}) async {
  Get.put<ProviderProfileController>(_FakeProfileController(model));
  await tester.pumpWidget(GetMaterialApp(
    home: Scaffold(body: CashLimitBannerWidget(canViewWallet: canViewWallet)),
    getPages: [GetPage(name: RouteHelper.wallet, page: () => const Scaffold(body: Text('wallet screen')))],
  ));
}

void main() {
  tearDown(Get.reset);

  testWidgets('no flag draws nothing', (tester) async {
    await _show(tester, _profile());
    expect(find.text('view_wallet'), findsNothing);
    expect(find.text('cash_in_hand_limit_exceed'), findsNothing);
  });

  testWidgets('no business profile yet draws nothing', (tester) async {
    await _show(tester, null);
    expect(find.text('view_wallet'), findsNothing);
  });

  testWidgets('the 90% flag says the limit is almost reached', (tester) async {
    await _show(tester, _profile(warn: true));
    expect(find.text('cash_in_hand_limit_almost_reached'), findsOneWidget);
    expect(find.text('cash_in_hand_limit_almost_reached_description'), findsOneWidget);
    expect(find.text('cash_in_hand_limit_exceed'), findsNothing);
  });

  testWidgets('the block flag says the limit is exceeded, even with the 90% flag on too', (tester) async {
    await _show(tester, _profile(warn: true, block: true));
    expect(find.text('cash_in_hand_limit_exceed'), findsOneWidget);
    expect(find.text('cash_in_hand_limit_exceed_description'), findsOneWidget);
    expect(find.text('cash_in_hand_limit_almost_reached'), findsNothing);
  });

  testWidgets('View Wallet opens the wallet', (tester) async {
    await _show(tester, _profile(block: true));
    await tester.tap(find.text('view_wallet'));
    await tester.pumpAndSettle();
    expect(find.text('wallet screen'), findsOneWidget);
  });

  testWidgets('a role without wallet access sees the notice but no button', (tester) async {
    await _show(tester, _profile(block: true), canViewWallet: false);
    expect(find.text('cash_in_hand_limit_exceed'), findsOneWidget);
    expect(find.text('view_wallet'), findsNothing);
  });
}
