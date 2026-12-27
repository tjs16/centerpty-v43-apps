import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:sixam_mart_store/common/widgets/custom_image_widget.dart';
import 'package:sixam_mart_store/features/auth/controllers/auth_controller.dart';
import 'package:sixam_mart_store/features/business_analytics/controllers/business_analytics_controller.dart';
import 'package:sixam_mart_store/features/business_analytics/widgets/business_analytics_section_widget.dart';
import 'package:sixam_mart_store/features/business_analytics/widgets/business_gross_sales_widget.dart';
import 'package:sixam_mart_store/features/business_analytics/widgets/business_top_items_widget.dart';
import 'package:sixam_mart_store/features/home/widgets/greeting_card_widget.dart';
import 'package:sixam_mart_store/features/home/widgets/welcome_bottom_sheet_widget.dart';
import 'package:sixam_mart_store/features/home/controllers/provider_my_stores_controller.dart';
import 'package:sixam_mart_store/features/home/widgets/provider/cash_limit_banner_widget.dart';
import 'package:sixam_mart_store/features/home/widgets/provider/my_stores_section_widget.dart';
import 'package:sixam_mart_store/features/notification/controllers/notification_controller.dart';
import 'package:sixam_mart_store/features/profile/controllers/profile_controller.dart';
import 'package:sixam_mart_store/features/provider_profile/domain/models/provider_profile_model.dart';
import 'package:sixam_mart_store/features/provider_profile/controllers/provider_profile_controller.dart';
import 'package:sixam_mart_store/features/provider_profile/widgets/provider_shimmer_widgets.dart';
import 'package:sixam_mart_store/helper/route_helper.dart';
import 'package:sixam_mart_store/util/dimensions.dart';
import 'package:sixam_mart_store/util/images.dart';


class ProviderHomeScreen extends StatefulWidget {
  const ProviderHomeScreen({super.key});

  @override
  State<ProviderHomeScreen> createState() => _ProviderHomeScreenState();
}

class _ProviderHomeScreenState extends State<ProviderHomeScreen> {
  late final AppLifecycleListener _listener;
  bool _canExit = false;

  @override
  void initState() {
    super.initState();

    _checkSystemNotification();

    _listener = AppLifecycleListener(
      onStateChange: _onStateChanged,
    );

    _loadData();

    Future.delayed(const Duration(milliseconds: 200), () {
      checkPermission();
    });
  }

  Future<void> _loadData() async {
    await Get.find<ProfileController>().getProfile();
    final ProfileController profileController = Get.find<ProfileController>();
    final AuthController authController = Get.find<AuthController>();
    final bool isOwner = authController.getUserType() == 'owner';
    final bool hasBusinessAccess = isOwner || (profileController.modulePermission?.businessManagement ?? false);

    if (!hasBusinessAccess) {
      final store = profileController.profileModel?.stores;
      if (store != null && store.id != null) {
        authController.switchToStore(storeId: store.id!, moduleId: store.module?.id, moduleType: store.module?.moduleType);
        return;
      }
    }

    final bool canBusinessOverview = isOwner || (profileController.modulePermission?.businessOverview ?? false);
    if (canBusinessOverview) {
      Get.find<BusinessAnalyticsController>().getBusinessAnalytics();
      Get.find<BusinessAnalyticsController>().getEarningChart();
      Get.find<BusinessAnalyticsController>().getTopItems();
    }
    Get.find<ProviderMyStoresController>().getMyStores().then((_) => _showWelcomeOnce());
    await Get.find<NotificationController>().getNotificationList();
    // No happy hour / BOGO admin-request prompts here: both are a store's offers, and at business
    // level there is no store for them to read (403 "You can not access this store"). They run
    // on the store home, inside a store.
  }

  /// The welcome sheet: only on the first visit, and only while the provider has no store.
  /// Marked seen as it opens, so it never comes back, even after a re-login.
  void _showWelcomeOnce() {
    final AuthController authController = Get.find<AuthController>();
    final List? storeList = Get.find<ProviderMyStoresController>().storeList;
    if(!mounted || authController.isProviderGreetingShown() || storeList == null || storeList.isNotEmpty) {
      return;
    }
    authController.saveProviderGreetingShown();
    // `business/profile` is whoever is signed in, owner or staff.
    final ProviderProfileModel? profile = Get.find<ProviderProfileController>().providerProfile;
    showModalBottomSheet(
      context: context, isScrollControlled: true, backgroundColor: Colors.transparent,
      builder: (_) => WelcomeBottomSheetWidget(name: profile?.fName, image: profile?.imageFullUrl),
    );
  }

  Future<void> _checkSystemNotification() async {
    if(await Permission.notification.status.isDenied || await Permission.notification.status.isPermanentlyDenied) {
      await Get.find<AuthController>().setNotificationActive(false);
    }
  }

  void _onStateChanged(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.detached:
        break;
      case AppLifecycleState.resumed:
        Future.delayed(const Duration(milliseconds: 200), () {
          checkPermission();
        });
        break;
      case AppLifecycleState.inactive:
        break;
      case AppLifecycleState.hidden:
        break;
      case AppLifecycleState.paused:
        break;
    }
  }

  Future<void> checkPermission() async {
    var notificationStatus = await Permission.notification.status;
    var batteryStatus = await Permission.ignoreBatteryOptimizations.status;

    if(notificationStatus.isDenied || notificationStatus.isPermanentlyDenied) {
      await Get.find<AuthController>().setNotificationActive(!notificationStatus.isDenied);
    } else if(!batteryStatus.isDenied) {
      Get.find<ProfileController>().setBackgroundNotificationActive(true);
    }

    if(batteryStatus.isDenied) {
      Get.find<ProfileController>().setBackgroundNotificationActive(false);
    }
  }

  Future<void> requestNotificationPermission() async {

    if (await Permission.notification.request().isGranted) {
      return;
    } else {
      await openAppSettings();
    }

    checkPermission();
  }

  void requestBatteryOptimization() async {
    var status = await Permission.ignoreBatteryOptimizations.status;

    if (status.isGranted) {
      return;
    } else if(status.isDenied) {
      await Permission.ignoreBatteryOptimizations.request();
    } else {
      openAppSettings();
    }

    checkPermission();
  }

  @override
  void dispose() {
    _listener.dispose();
    super.dispose();
  }

  /// The provider home is the root now, so back works as the dashboard home did: twice to leave.
  void _onBackPressed() {
    if(_canExit) {
      if(GetPlatform.isAndroid) {
        SystemNavigator.pop();
      }else if(GetPlatform.isIOS) {
        exit(0);
      }
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text('back_press_again_to_exit'.tr, style: const TextStyle(color: Colors.white)),
      behavior: SnackBarBehavior.floating,
      backgroundColor: const Color(0xFF004AB3),
      duration: const Duration(seconds: 2),
      margin: const EdgeInsets.all(Dimensions.paddingSizeSmall),
    ));
    _canExit = true;
    Timer(const Duration(seconds: 2), () => _canExit = false);
  }

  @override
  Widget build(BuildContext context) {

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if(!didPop) {
          _onBackPressed();
        }
      },
      child: Scaffold(

      appBar: AppBar(
        backgroundColor: Theme.of(context).cardColor,
        titleSpacing: 0,
        surfaceTintColor: Theme.of(context).cardColor,
        shadowColor: Theme.of(context).disabledColor.withValues(alpha: 0.5),
        elevation: 2,
        title: Padding(
          padding: const EdgeInsets.only(left: Dimensions.paddingSizeDefault),
          child: Image.asset(Images.logo, height: 30,),
        ),
        actions: [IconButton(
          icon: GetBuilder<NotificationController>(builder: (notificationController) {
            return Stack(children: [
              Icon(Icons.notifications, size: 25, color: Theme.of(context).textTheme.bodyLarge!.color),
              notificationController.hasNotification ? Positioned(top: 0, right: 0, child: Container(
                height: 10, width: 10, decoration: BoxDecoration(
                color: Theme.of(context).primaryColor, shape: BoxShape.circle,
                border: Border.all(width: 1, color: Theme.of(context).cardColor),
              ),
              )) : const SizedBox(),
            ]);
          }),
          onPressed: () => Get.toNamed(RouteHelper.getNotificationRoute()),
        ),

        GetBuilder<ProviderProfileController>(builder: (providerProfileController) {
          final String image = providerProfileController.providerProfile?.imageFullUrl ?? '';
          return InkWell(
            onTap: () => Get.toNamed(RouteHelper.getProviderProfileRoute()),
            customBorder: const CircleBorder(),
            child: Padding(
              padding: const EdgeInsets.only(left: Dimensions.paddingSizeExtraSmall, right: Dimensions.paddingSizeDefault),
              child: providerProfileController.providerProfile == null
                  ? const SizedBox(height: 32, width: 32, child: ShimmerBox(shape: BoxShape.circle))
                  : ClipOval(child: CustomImageWidget(image: image, height: 32, width: 32, fit: BoxFit.cover)),
            ),
          );
        }),
        ],
      ),

      body: RefreshIndicator(
        onRefresh: () async {
          await _loadData();
        },
        child: GetBuilder<ProfileController>(builder: (profileController) {
          return CustomScrollView(
              slivers: [
                SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.only(left: Dimensions.paddingSizeDefault, right: Dimensions.paddingSizeDefault, top: GetPlatform.isAndroid ? 0 : Dimensions.paddingSizeDefault),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const SizedBox(height: Dimensions.paddingSizeLarge),

                      // Until the provider has an approved store. `my-stores` lists approved stores
                      // only, so an empty list means none yet; hidden while it loads to avoid a flash.
                      GetBuilder<ProviderMyStoresController>(builder: (myStoresController) {
                        if(myStoresController.storeList == null || myStoresController.storeList!.isNotEmpty) {
                          return const SizedBox();
                        }
                        final bool canManageStores = profileController.modulePermission?.storeManagement ?? true;
                        if (!canManageStores) return const SizedBox();
                        return Padding(
                          padding: const EdgeInsets.only(bottom: Dimensions.paddingSizeExtraLarge),
                          child: GreetingCardWidget(
                            name: Get.find<ProviderProfileController>().providerProfile?.fName,
                            onCreateStore: () => Get.toNamed(RouteHelper.getRestaurantRegistrationRoute()),
                          ),
                        );
                      }),

                      // Shown while permissions load (it has its own shimmer); hidden only when not allowed.
                      (profileController.modulePermission?.businessOverview ?? profileController.modulePermission?.wallet ?? true)
                          ? const BusinessAnalyticsSectionWidget()
                          : const SizedBox(),

                      // Cash in hand at its limit, from the wallet flags: it says what that means and leads to the wallet.
                      CashLimitBannerWidget(canViewWallet: profileController.modulePermission?.wallet ?? true),
                      const SizedBox(height: Dimensions.paddingSizeExtraLarge),

                      const MyStoresSectionWidget(),
                      const SizedBox(height: Dimensions.paddingSizeExtraLarge),

                      // The design's "if has store" dashboard: a vendor with no store has nothing to chart.
                      GetBuilder<ProviderMyStoresController>(builder: (myStoresController) {
                        if(myStoresController.storeList?.isEmpty ?? false) {
                          return const SizedBox();
                        }
                        return GetBuilder<BusinessAnalyticsController>(builder: (analyticsController) {
                          return Column(children: [
                            if(profileController.modulePermission?.businessOverview ?? profileController.modulePermission?.wallet ?? true) const BusinessGrossSalesWidget(),
                            if(profileController.modulePermission?.businessOverview ?? profileController.modulePermission?.item ?? true) ...[
                              BusinessTopItemsWidget(title: 'top_selling_product'.tr, items: analyticsController.topSellingItems),
                              BusinessTopItemsWidget(title: 'most_rated_product'.tr, items: analyticsController.topRatedItems, showRating: true),
                            ],
                          ]);
                        });
                      }),
                    ]),
                  ),
                ),
              ],
          );
        }),
      ),

    ));
  }

}
