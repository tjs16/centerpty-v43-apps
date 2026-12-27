import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:sixam_mart_store/features/auth/controllers/auth_controller.dart';
import 'package:sixam_mart_store/features/profile/controllers/profile_controller.dart';
import 'package:sixam_mart_store/features/splash/controllers/splash_controller.dart';
import 'package:sixam_mart_store/features/notification/domain/models/notification_body_model.dart';
import 'package:sixam_mart_store/features/rental_module/profile/controllers/taxi_profile_controller.dart';
import 'package:sixam_mart_store/helper/notification_helper.dart';
import 'package:sixam_mart_store/helper/route_helper.dart';
import 'package:sixam_mart_store/util/app_constants.dart';
import 'package:sixam_mart_store/util/images.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class SplashScreen extends StatefulWidget {
  final NotificationBodyModel? body;
  const SplashScreen({super.key, required this.body});

  @override
  SplashScreenState createState() => SplashScreenState();
}

class SplashScreenState extends State<SplashScreen> {

  final GlobalKey<ScaffoldState> _globalKey = GlobalKey();
  StreamSubscription<List<ConnectivityResult>>? _onConnectivityChanged;
  bool _isRouting = false;

  @override
  void initState() {
    super.initState();

    bool firstTime = true;
    _onConnectivityChanged = Connectivity().onConnectivityChanged.listen((List<ConnectivityResult> result) {
      bool isConnected = result.contains(ConnectivityResult.wifi) || result.contains(ConnectivityResult.mobile);

      if(!firstTime) {
        isConnected ? ScaffoldMessenger.of(Get.context!).hideCurrentSnackBar() : const SizedBox();
        ScaffoldMessenger.of(Get.context!).showSnackBar(SnackBar(
          backgroundColor: isConnected ? const Color(0xFF004AB3) : Colors.red,
          duration: Duration(seconds: isConnected ? 3 : 6000),
          content: Text(isConnected ? 'connected'.tr : 'no_connection'.tr, textAlign: TextAlign.center),
        ));
        if(isConnected) {
          _route();
        }
      }

      firstTime = false;
    });

    Get.find<SplashController>().initSharedData();
    _route();

  }

  @override
  void dispose() {
    _onConnectivityChanged?.cancel();

    super.dispose();
  }

  void _route() {
    if (_isRouting) return;
    _isRouting = true;

    /// The splash does all of its own routing below, so the config call is always told
    /// not to navigate. Left to its own devices it runs `Get.offAllNamed(initial)` the
    /// moment config lands; the routing here then replaced that screen a second time,
    /// so the home was built twice and loaded all of its data twice on every launch.
    Get.find<SplashController>().getConfigData(closeRoute: true).then((isSuccess) async {
      _isRouting = false;
      if (isSuccess) {
        double? minimumVersion = _getMinimumVersion();
        bool isMaintenanceMode = Get.find<SplashController>().configModel!.maintenanceMode!;
        bool needsUpdate = AppConstants.appVersion < minimumVersion!;
        bool inMaintenanceForApp = isMaintenanceMode && Get.find<SplashController>().configModel!.maintenanceModeData!.maintenanceSystemSetup!.contains('vendor_app');

        if (needsUpdate || inMaintenanceForApp) {
          Get.offNamed(RouteHelper.getUpdateRoute(needsUpdate));
          return;
        }

        if(widget.body != null) {
          await _handleNotificationLaunch(widget.body!);
        }else{
          await _handleDefaultRouting();
        }
      }
    });
  }

  double? _getMinimumVersion() {
    if (GetPlatform.isAndroid) {
      return Get.find<SplashController>().configModel!.appMinimumVersionAndroid;
    } else if (GetPlatform.isIOS) {
      return Get.find<SplashController>().configModel!.appMinimumVersionIos;
    }
    return 0;
  }

  /// Opening the app by tapping a notification, from terminated.
  ///
  /// This used to call [NotificationHelper.openNotification] straight away, which skipped
  /// everything [_handleDefaultRouting] does first — the signed-in check, the FCM
  /// token refresh and the profile load — and raced the navigation
  /// `getConfigData` performs on its own. The order matters: sign the vendor out
  /// if the session is gone, prepare the session if it is not, put the dashboard
  /// down as the base so the new screen has somewhere to go back to, and only
  /// then open what was tapped.
  Future<void> _handleNotificationLaunch(NotificationBodyModel notificationBody) async {
    debugPrint('====> Splash routing notification: ${notificationBody.notificationType}');

    if (!Get.find<AuthController>().isLoggedIn()) {
      Get.offAllNamed(RouteHelper.getSignInRoute());
      return;
    }

    _updateTokenInBackground();
    Get.find<AuthController>().getModuleType() == 'rental'
        ? await Get.find<TaxiProfileController>().getProfile()
        : await Get.find<ProfileController>().getProfile();

    Get.offAllNamed(RouteHelper.getInitialRoute());

    /// offAllNamed tears the whole stack down and builds a new one, and the
    /// screen the notification opens has to be pushed onto the stack that
    /// replaces it — not the one being torn down. Waiting for the frame to end
    /// is what makes the order deterministic rather than a race.
    await WidgetsBinding.instance.endOfFrame;
    await NotificationHelper.openNotification(notificationBody);
  }

  /// Registers the FCM token without holding up the launch: nothing on the first
  /// screen needs it, and `getToken()` can be slow or throw (no network, APNs token
  /// not ready yet), which used to leave the vendor stuck on the splash.
  void _updateTokenInBackground() {
    Get.find<AuthController>().updateToken().catchError((Object e) {
      debugPrint('====> Splash token update failed: $e');
    });
  }

  Future<void> _handleDefaultRouting() async {
    if (Get.find<AuthController>().isLoggedIn()) {
      _updateTokenInBackground();
      Get.find<AuthController>().getModuleType() == 'rental' ? await Get.find<TaxiProfileController>().getProfile() : await Get.find<ProfileController>().getProfile();
      Get.offNamed(RouteHelper.getInitialRoute());
    } else {
      final bool showIntro = Get.find<SplashController>().showIntro();
      if(AppConstants.languages.length > 1 && showIntro) {
        Get.offNamed(RouteHelper.getLanguageRoute('splash'));
      }else {
        Get.offNamed(RouteHelper.getSignInRoute());
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: _globalKey,
      backgroundColor: Colors.white,
      body: Image.asset(Images.splash, width: double.infinity, height: double.infinity, fit: BoxFit.cover),
    );
  }
}