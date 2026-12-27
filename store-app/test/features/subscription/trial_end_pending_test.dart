import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:sixam_mart_store/features/auth/controllers/auth_controller.dart';
import 'package:sixam_mart_store/features/profile/controllers/profile_controller.dart';
import 'package:sixam_mart_store/features/profile/domain/models/profile_model.dart';
import 'package:sixam_mart_store/features/subscription/controllers/subscription_controller.dart';
import 'package:sixam_mart_store/features/subscription/domain/services/subscription_service_interface.dart';
import 'package:sixam_mart_store/features/subscription/widgets/trial_end_bottom_sheet.dart';

class _FakeAuth extends GetxController implements AuthController {
  _FakeAuth(this.isStorePending);
  @override
  final bool isStorePending;
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeProfile extends GetxController implements ProfileController {
  _FakeProfile(this.profileModel);
  @override
  final ProfileModel? profileModel;
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeService implements SubscriptionServiceInterface {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  tearDown(Get.reset);

  // Runs the real check on an inactive plan and reports whether access was allowed and whether the sheet appeared.
  Future<void> expectCheck(WidgetTester tester, {required bool isPending, required String businessModel, required bool allowed}) async {
    Get.put<AuthController>(_FakeAuth(isPending));
    Get.put<ProfileController>(_FakeProfile(ProfileModel(
      stores: Store(storeBusinessModel: businessModel),
      subscription: Subscription(status: 0),
    )));
    await tester.pumpWidget(const GetMaterialApp(home: Scaffold()));

    final bool result = await SubscriptionController(subscriptionServiceInterface: _FakeService()).trialEndBottomSheet();
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(milliseconds: 500));

    expect(result, allowed);
    expect(find.byType(TrialEndBottomSheet), allowed ? findsNothing : findsOneWidget);
  }

  testWidgets('pending subscription store is not told its package expired', (tester) async {
    await expectCheck(tester, isPending: true, businessModel: 'subscription', allowed: true);
  });

  testWidgets('approved subscription store with an inactive plan is still blocked', (tester) async {
    await expectCheck(tester, isPending: false, businessModel: 'subscription', allowed: false);
  });

  testWidgets('pending commission store is not told its package expired', (tester) async {
    await expectCheck(tester, isPending: true, businessModel: 'commission', allowed: true);
  });

  testWidgets('approved commission store is not told its package expired', (tester) async {
    await expectCheck(tester, isPending: false, businessModel: 'commission', allowed: true);
  });

  testWidgets('pending store on another plan keeps the existing check', (tester) async {
    await expectCheck(tester, isPending: true, businessModel: 'unsubscribed', allowed: false);
  });
}
