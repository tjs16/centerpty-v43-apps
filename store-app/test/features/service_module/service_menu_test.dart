import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:sixam_mart_store/common/models/config_model.dart';
import 'package:sixam_mart_store/features/auth/controllers/auth_controller.dart';
import 'package:sixam_mart_store/features/auth/domain/models/module_permission_model.dart';
import 'package:sixam_mart_store/features/menu/widgets/menu_button_widget.dart';
import 'package:sixam_mart_store/features/profile/controllers/profile_controller.dart';
import 'package:sixam_mart_store/features/profile/domain/models/profile_model.dart';
import 'package:sixam_mart_store/features/service_module/menu/screens/service_menu_screen.dart';
import 'package:sixam_mart_store/features/service_module/serviceman/controllers/service_man_controller.dart';
import 'package:sixam_mart_store/features/service_module/serviceman/domain/models/service_man_model.dart';
import 'package:sixam_mart_store/features/service_module/serviceman/screens/service_man_screen.dart';
import 'package:sixam_mart_store/features/splash/controllers/splash_controller.dart';

class _FakeAuth extends GetxController implements AuthController {
  _FakeAuth(this.isStorePending);
  @override
  final bool isStorePending;
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeProfile extends GetxController implements ProfileController {
  _FakeProfile(this.modulePermission);
  @override
  final ModulePermissionModel? modulePermission;
  @override
  ProfileModel? get profileModel => null;
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeSplash extends GetxController implements SplashController {
  @override
  ConfigModel? get configModel => ConfigModel();
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeServiceMen extends GetxController implements ServiceManController {
  @override
  Future<void> getServiceManList({required String offset}) async {}
  @override
  List<ServiceManModel>? get serviceManList => null;
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  tearDown(Get.reset);

  testWidgets('store menu drops the profile entries and has no logout tile', (tester) async {
    Get.put<AuthController>(_FakeAuth(false));
    Get.put<ProfileController>(_FakeProfile(ModulePermissionModel(
      item: false, storeSetup: false, category: false, banner: false, advertisementList: false, campaign: false,
      serviceman: true, servicemanList: true, reviews: false, businessPlan: false, addon: false, chat: false, reels: false,
      coupon: false, expenseReport: false, vatReport: false, disbursementReport: false, walletMethod: false,
    )));
    await tester.pumpWidget(const GetMaterialApp(home: Scaffold(body: SingleChildScrollView(child: ServiceMenuScreen()))));

    final Iterable<MenuButtonWidget> buttons = tester.widgetList<MenuButtonWidget>(find.byType(MenuButtonWidget));
    final List<String> titles = buttons.map((button) => button.menu.title).toList();
    expect(titles, containsAll(['service_man', 'settings']));
    expect(titles, isNot(contains('edit_profile')));
    expect(titles, isNot(contains('privacy_policy')));
    expect(titles, isNot(contains('terms_condition')));
    expect(titles, isNot(contains('logout')));
    expect(buttons.any((button) => button.isLogout), isFalse);
  });

  testWidgets('a pending store can only open all services, pending services and the main dashboard', (tester) async {
    Get.put<AuthController>(_FakeAuth(true));
    Get.put<ProfileController>(_FakeProfile(null));
    Get.put<SplashController>(_FakeSplash());
    await tester.pumpWidget(const GetMaterialApp(home: Scaffold(body: SingleChildScrollView(child: ServiceMenuScreen()))));

    final Iterable<MenuButtonWidget> buttons = tester.widgetList<MenuButtonWidget>(find.byType(MenuButtonWidget));
    expect(buttons.where((button) => !button.menu.isDisabled).map((button) => button.menu.title), unorderedEquals(['all_services', 'pending_services', 'main_dashboard']));
    expect(buttons.where((button) => button.menu.isDisabled), isNotEmpty);
  });

  testWidgets('service man screen opens at business level, where no permissions are loaded', (tester) async {
    Get.put<ProfileController>(_FakeProfile(null));
    Get.put<ServiceManController>(_FakeServiceMen());
    await tester.pumpWidget(GetMaterialApp(home: const ServiceManScreen()));

    expect(tester.takeException(), isNull);
    expect(find.byType(FloatingActionButton), findsOneWidget);
  });
}
