import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:sixam_mart_delivery/api/api_checker.dart';
import 'package:sixam_mart_delivery/common/models/config_model.dart';
import 'package:sixam_mart_delivery/features/auth/controllers/auth_controller.dart';
import 'package:sixam_mart_delivery/features/auth/domain/services/auth_service_interface.dart';
import 'package:sixam_mart_delivery/features/profile/controllers/profile_controller.dart';
import 'package:sixam_mart_delivery/features/profile/domain/services/profile_service_interface.dart';
import 'package:sixam_mart_delivery/features/splash/controllers/splash_controller.dart';
import 'package:sixam_mart_delivery/features/splash/domain/services/splash_service_interface.dart';
import 'package:sixam_mart_delivery/helper/route_helper.dart';

class _FakeAuthService extends Fake implements AuthServiceInterface {
  @override
  bool isNotificationActive() => true;
}

class _FakeProfileService extends Fake implements ProfileServiceInterface {}

class _FakeSplashService extends Fake implements SplashServiceInterface {}

class _TestAuthController extends AuthController {
  _TestAuthController() : super(authServiceInterface: _FakeAuthService());

  int clearCount = 0;

  @override
  Future<bool> clearSharedData() async {
    clearCount++;
    return true;
  }
}

class _TestProfileController extends ProfileController {
  _TestProfileController() : super(profileServiceInterface: _FakeProfileService());

  @override
  void stopLocationRecord() {}
}

class _TestSplashController extends SplashController {
  _TestSplashController() : super(splashServiceInterface: _FakeSplashService());

  ConfigModel? loadedConfig;

  @override
  ConfigModel? get configModel => loadedConfig;
}

void main() {
  late _TestAuthController auth;
  late _TestSplashController splash;

  setUp(() {
    auth = Get.put<AuthController>(_TestAuthController()) as _TestAuthController;
    Get.put<ProfileController>(_TestProfileController());
    splash = Get.put<SplashController>(_TestSplashController()) as _TestSplashController;
  });

  tearDown(Get.reset);

  Future<void> openSplash(WidgetTester tester) async {
    await tester.pumpWidget(GetMaterialApp(
      initialRoute: '/test-splash',
      getPages: [
        GetPage(name: '/test-splash', page: () => const Text('splash')),
        GetPage(name: RouteHelper.signIn, page: () => const Text('sign in')),
      ],
    ));
    await tester.pumpAndSettle();
  }

  testWidgets('a 401 before config has loaded clears the session and stays on the splash screen', (tester) async {
    await openSplash(tester);

    ApiChecker.checkApi(const Response(statusCode: 401));
    await tester.pumpAndSettle();

    expect(auth.clearCount, 1);
    expect(find.text('splash'), findsOneWidget);
    expect(find.text('sign in'), findsNothing);
  });

  testWidgets('a 401 after config has loaded clears the session and opens sign-in', (tester) async {
    splash.loadedConfig = ConfigModel();
    await openSplash(tester);

    ApiChecker.checkApi(const Response(statusCode: 401));
    await tester.pumpAndSettle();

    expect(auth.clearCount, 1);
    expect(find.text('sign in'), findsOneWidget);
    expect(find.text('splash'), findsNothing);
  });
}
