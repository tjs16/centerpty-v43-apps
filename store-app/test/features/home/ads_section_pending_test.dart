import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:sixam_mart_store/features/auth/controllers/auth_controller.dart';
import 'package:sixam_mart_store/features/home/widgets/ads_section_widget.dart';

class _FakeAuth extends GetxController implements AuthController {
  _FakeAuth(this.isStorePending);
  @override
  final bool isStorePending;
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  tearDown(Get.reset);

  Future<TextButton> pumpButton(WidgetTester tester, {required bool isPending}) async {
    Get.put<AuthController>(_FakeAuth(isPending));
    await tester.pumpWidget(const GetMaterialApp(home: Scaffold(body: AdsSectionWidget())));
    // The test font is wider than real text, so the label overflows its 120px button here.
    tester.takeException();
    return tester.widget<TextButton>(find.byType(TextButton));
  }

  testWidgets('create ads is disabled for a pending store', (tester) async {
    expect((await pumpButton(tester, isPending: true)).onPressed, isNull);
  });

  testWidgets('create ads stays enabled for an approved store', (tester) async {
    expect((await pumpButton(tester, isPending: false)).onPressed, isNotNull);
  });
}
