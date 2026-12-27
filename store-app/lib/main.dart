import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:get/get.dart';
import 'package:sixam_mart_store/common/controllers/theme_controller.dart';
import 'package:sixam_mart_store/features/home/widgets/trial_widget.dart';
import 'package:sixam_mart_store/features/language/controllers/language_controller.dart';
import 'package:sixam_mart_store/features/notification/domain/models/notification_body_model.dart';
import 'package:sixam_mart_store/features/profile/controllers/profile_controller.dart';
import 'package:sixam_mart_store/helper/notification_helper.dart';
import 'package:sixam_mart_store/helper/pusher_helper.dart';
import 'package:sixam_mart_store/helper/route_helper.dart';
import 'package:sixam_mart_store/theme/dark_theme.dart';
import 'package:sixam_mart_store/theme/light_theme.dart';
import 'package:sixam_mart_store/util/app_constants.dart';
import 'package:sixam_mart_store/util/messages.dart';

import 'helper/get_di.dart' as di;

final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin = FlutterLocalNotificationsPlugin();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  /// DI setup and the language files are Dart work, Firebase is native work, and neither
  /// needs the other, so they run side by side instead of one after the other.
  final Future<Map<String, Map<String, String>>> languagesFuture = di.init();

  await Firebase.initializeApp();
  final Map<String, Map<String, String>> languages = await languagesFuture;

  NotificationBodyModel? body;
  try {
    if (GetPlatform.isMobile) {
      final RemoteMessage? remoteMessage = await FirebaseMessaging.instance.getInitialMessage();
      if (remoteMessage != null) {
        debugPrint('====> Launch notification data: ${remoteMessage.data}');
        body = NotificationHelper.convertNotification(remoteMessage.data, fallbackId: remoteMessage.messageId);
      }
      await NotificationHelper.initialize(flutterLocalNotificationsPlugin);
      FirebaseMessaging.onBackgroundMessage(myBackgroundMessageHandler);

      body ??= await NotificationHelper.getLaunchNotification(flutterLocalNotificationsPlugin);
      if (body != null && !await NotificationHelper.markNotificationOpened(body)) {
        debugPrint('====> Launch notification already handled: ${body.notificationId}');
        body = null;
      }
      if (body != null) {
        debugPrint('====> Launch notification resolved to: ${body.notificationType}');
      }
    }
  }catch(e) {
    debugPrint('====> Launch notification failed: $e');
  }

  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.dark,
    statusBarBrightness: Brightness.dark,
    systemNavigationBarColor: Colors.transparent,
    systemNavigationBarIconBrightness: Brightness.dark,
  ));

  runApp(MyApp(languages: languages, body: body));
}

class MyApp extends StatefulWidget {
  final Map<String, Map<String, String>>? languages;
  final NotificationBodyModel? body;
  const MyApp({super.key, required this.languages, required this.body});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> with WidgetsBindingObserver {

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// The socket lives only while the app is on screen. Closing it when the app leaves
  /// the foreground empties the vendor's channel, so the server falls back to FCM and
  /// the background new-order alarm keeps working.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if(state == AppLifecycleState.resumed) {
      // The vendor is back on screen to see the order, so a background new-order
      // ring left running by an earlier push is no longer needed.
      stopService();
      PusherHelper.connectNotificationSocket();
    } else if(state == AppLifecycleState.paused || state == AppLifecycleState.detached) {
      PusherHelper.disconnectNotificationSocket();
    }
  }

  @override
  Widget build(BuildContext context) {
    return GetBuilder<ThemeController>(
      builder: (themeController) {
        return GetBuilder<LocalizationController>(
          builder: (localizeController) {
            return GetMaterialApp(
              title: AppConstants.appName,
              debugShowCheckedModeBanner: false,
              navigatorKey: Get.key,
              theme: themeController.darkTheme ? dark : light,
              locale: localizeController.locale,
              translations: Messages(languages: widget.languages),
              fallbackLocale: Locale(AppConstants.languages[0].languageCode!, AppConstants.languages[0].countryCode),
              initialRoute: RouteHelper.getSplashRoute(widget.body),
              getPages: RouteHelper.routes,
              defaultTransition: Transition.topLevel,
              transitionDuration: const Duration(milliseconds: 300),
              builder: (BuildContext context, Widget? child) {
                return MediaQuery(
                  data: MediaQuery.of(context).copyWith(textScaler: const TextScaler.linear(1)),
                  child: Material(child: SafeArea(top: false, bottom: GetPlatform.isAndroid,
                    child: Stack(children: [
                      ?child,
                      GetBuilder<ProfileController>(
                        builder: (profileController) {
                          if (profileController.isTrialActive && !profileController.trialWidgetNotShow) {
                            return Align(alignment: Alignment.bottomRight,
                              child: Padding(padding: const EdgeInsets.only(bottom: 90),
                                child: TrialWidget(subscription: profileController.profileModel!.subscription!),
                              ),
                            );
                          }
                          return const SizedBox.shrink();
                        },
                      ),
                    ]),
                  ),
                ));
              },
            );
          },
        );
      },
    );
  }
}