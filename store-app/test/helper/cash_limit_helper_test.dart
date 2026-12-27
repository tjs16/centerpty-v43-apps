import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:sixam_mart_store/features/provider_profile/controllers/provider_profile_controller.dart';
import 'package:sixam_mart_store/features/provider_profile/domain/models/provider_profile_model.dart';
import 'package:sixam_mart_store/features/provider_profile/domain/services/provider_profile_service_interface.dart';
import 'package:sixam_mart_store/helper/cash_limit_helper.dart';

class _NoService implements ProviderProfileServiceInterface {
  @override
  Future<ProviderProfileModel?> getProviderProfile() async => null;
}

/// Holds a ready business profile, so the helper never has to fetch one.
class _FakeProfileController extends ProviderProfileController {
  final ProviderProfileModel? model;
  _FakeProfileController(this.model) : super(providerProfileServiceInterface: _NoService());

  @override
  ProviderProfileModel? get providerProfile => model;
}

ProviderProfileModel _profile({required bool block, bool warn = false}) =>
    ProviderProfileModel.fromJson({'id': 1, 'wallet': {'over_flow_warning': warn, 'over_flow_block_warning': block}});

void main() {
  tearDown(Get.reset);

  testWidgets('a reached limit blocks new work and shows the warning snackbar', (tester) async {
    Get.put<ProviderProfileController>(_FakeProfileController(_profile(block: true, warn: true)));
    await tester.pumpWidget(const GetMaterialApp(home: Scaffold()));

    bool? blocked;
    CashLimitHelper.blocksNewWork().then((value) => blocked = value);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(blocked, isTrue);
    expect(find.text('cash_limit_reached_cannot_accept_new'), findsOneWidget);
    await tester.pumpAndSettle(const Duration(seconds: 4));
  });

  testWidgets('the 90% warning alone does not block anything', (tester) async {
    Get.put<ProviderProfileController>(_FakeProfileController(_profile(block: false, warn: true)));
    await tester.pumpWidget(const GetMaterialApp(home: Scaffold()));

    bool? blocked;
    CashLimitHelper.blocksNewWork().then((value) => blocked = value);
    await tester.pump();

    expect(blocked, isFalse);
    expect(find.text('cash_limit_reached_cannot_accept_new'), findsNothing);
  });

  testWidgets('with no business profile controller nothing is blocked', (tester) async {
    await tester.pumpWidget(const GetMaterialApp(home: Scaffold()));
    expect(await CashLimitHelper.blocksNewWork(), isFalse);
  });
}
