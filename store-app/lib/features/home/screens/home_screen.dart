import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:get/get.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:sixam_mart_store/common/widgets/custom_asset_image_widget.dart';
import 'package:sixam_mart_store/common/widgets/custom_ink_well_widget.dart';
import 'package:sixam_mart_store/common/widgets/order_shimmer_widget.dart';
import 'package:sixam_mart_store/common/widgets/order_widget.dart';
import 'package:sixam_mart_store/features/auth/controllers/auth_controller.dart';
import 'package:sixam_mart_store/features/home/widgets/ads_section_widget.dart';
import 'package:sixam_mart_store/features/home/widgets/business_analytics_widget.dart';
import 'package:sixam_mart_store/features/home/widgets/order_button_widget.dart';
import 'package:sixam_mart_store/features/notification/controllers/notification_controller.dart';
import 'package:sixam_mart_store/features/order/controllers/order_controller.dart';
import 'package:sixam_mart_store/features/order/domain/models/order_model.dart';
import 'package:sixam_mart_store/features/profile/controllers/profile_controller.dart';
import 'package:sixam_mart_store/features/provider_profile/widgets/provider_shimmer_widgets.dart';
import 'package:sixam_mart_store/helper/bogo_offer_action_helper.dart';
import 'package:sixam_mart_store/helper/happy_hour_action_helper.dart';
import 'package:sixam_mart_store/helper/route_helper.dart';
import 'package:sixam_mart_store/util/dimensions.dart';
import 'package:sixam_mart_store/util/images.dart';
import 'package:sixam_mart_store/util/styles.dart';

part '../widgets/bogo_offer_card.dart';
part '../widgets/permission_warning_widget.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late final AppLifecycleListener _listener;
  bool _isNotificationPermissionGranted = true;
  bool _isBatteryOptimizationGranted = true;
  /// The "your store is active" banner, decided once the store's profile is in.
  bool _showStoreWelcome = false;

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
    _decideStoreWelcome();
    await Get.find<OrderController>().getCurrentOrders();
    await Get.find<NotificationController>().getNotificationList();
    HappyHourActionHelper.showAdminRequest();
    BogoOfferActionHelper.showAdminRequest();
  }

  /// Shown on the first visit to a newly activated store: one with no items yet, so its setup is
  /// not complete. Marked seen per store on that visit, so it never returns; older stores already
  /// carry items and never see it.
  void _decideStoreWelcome() {
    final AuthController authController = Get.find<AuthController>();
    final int? storeId = Get.find<ProfileController>().profileModel?.stores?.id;
    final int totalItems = Get.find<ProfileController>().profileModel?.stores?.totalItems ?? 0;
    if(!mounted || storeId == null || authController.selectedStoreId == null || authController.isStoreWelcomeShown(storeId)) {
      return;
    }
    if(totalItems == 0) {
      authController.saveStoreWelcomeShown(storeId);
      setState(() => _showStoreWelcome = true);
    }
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
      setState(() {
        _isNotificationPermissionGranted = false;
        _isBatteryOptimizationGranted = true;
      });

      await Get.find<AuthController>().setNotificationActive(!notificationStatus.isDenied);

    } else if(batteryStatus.isDenied) {
      setState(() {
        _isBatteryOptimizationGranted = false;
        _isNotificationPermissionGranted = true;
      });
    } else {
      setState(() {
        _isNotificationPermissionGranted = true;
        _isBatteryOptimizationGranted = true;
      });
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

  @override
  Widget build(BuildContext context) {

    return Scaffold(

      appBar: AppBar(
        backgroundColor: Theme.of(context).cardColor,
        titleSpacing: 0,
        surfaceTintColor: Theme.of(context).cardColor,
        shadowColor: Theme.of(context).disabledColor.withValues(alpha: 0.5),
        elevation: 2,
        centerTitle: true,
        // Inside a store, back leads out to the provider home, the same as the device back button.
        automaticallyImplyLeading: false,
        leading: Get.find<AuthController>().selectedStoreId != null ? IconButton(
          tooltip: 'switch_to_business'.tr,
          icon: Icon(Icons.arrow_back_ios, color: Theme.of(context).textTheme.bodyLarge!.color),
          onPressed: () => Get.find<AuthController>().switchToBusiness(),
        ) : null,
        title: Padding(
          padding: EdgeInsets.only(left: Get.find<AuthController>().selectedStoreId != null ? 0 : Dimensions.paddingSizeDefault),
          child: Image.asset(Images.logo, height: 30,),
        ),
        actions: [
          IconButton(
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
        )],
      ),

      body: RefreshIndicator(
        onRefresh: () async {
          await _loadData();
        },
        child: GetBuilder<ProfileController>(builder: (profileController) {
          /// OrderController notifies the running orders with ids only, so this
          /// builder has to carry one or it never sees the loaded orders.
          return GetBuilder<OrderController>(id: 'running_header', builder: (orderController) {
            final bool isPending = Get.find<AuthController>().isStorePending;

            List<OrderModel> orderList = [];
            if(orderController.runningOrders != null) {
              orderList = orderController.runningOrders![orderController.orderIndex].orderList;
            }

            return CustomScrollView(
              slivers: [
                GetPlatform.isAndroid ? SliverToBoxAdapter(
                  child: Column(children: [
                    if(!_isNotificationPermissionGranted)
                      _PermissionWarningWidget(isBatteryPermission: false, onTap: requestNotificationPermission, closeOnTap: () {
                        setState(() {
                          _isNotificationPermissionGranted = true;
                        });
                      }),

                    if(!_isBatteryOptimizationGranted)
                      _PermissionWarningWidget(isBatteryPermission: true, onTap: requestBatteryOptimization, closeOnTap: () {
                        setState(() {
                          _isBatteryOptimizationGranted = true;
                        });
                      }),

                  ]),
                ) : const SliverToBoxAdapter(),

                SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.only(left: Dimensions.paddingSizeDefault, right: Dimensions.paddingSizeDefault, top: GetPlatform.isAndroid ? 0 : Dimensions.paddingSizeDefault),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const SizedBox(height: Dimensions.paddingSizeLarge),

                      // Always on a pending store; otherwise hidden again as soon as the store has items, i.e. its setup is complete.
                      if(isPending || (_showStoreWelcome && (profileController.profileModel?.stores?.totalItems ?? 0) == 0)) ...[
                        StoreActiveBanner(isPending: isPending),
                        const SizedBox(height: Dimensions.paddingSizeExtraLarge),
                      ],

                      // Until this store's profile arrives, a shimmer holds the analytics' place.
                      profileController.modulePermission == null ? const _AnalyticsShimmer()
                          : profileController.modulePermission!.wallet! ? BusinessAnalyticsWidget(profileController: profileController)
                          : const SizedBox(),
                      SizedBox(height: (profileController.modulePermission?.wallet ?? true) ? Dimensions.paddingSizeExtraLarge : 0),

                      profileController.modulePermission != null && profileController.modulePermission!.advertisement! ? const AdsSectionWidget() : const SizedBox(),
                      const SizedBox(height: Dimensions.paddingSizeSmall),

                      /// Hidden for rental and service stores, where buy-one-get-one
                      /// has no meaning — the same rule the menu entry uses.
                      BogoOfferActionHelper.isSupportedModule ? const _BogoOfferCard() : const SizedBox(),
                      SizedBox(height: BogoOfferActionHelper.isSupportedModule ? Dimensions.paddingSizeSmall : 0),

                    ]),
                  ),
                ),


                // A pending store can't take orders yet, and its orders API refuses it.
                if(isPending) ...[
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeDefault),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('ongoing_orders'.tr, style: robotoBold.copyWith(fontSize: Dimensions.fontSizeLarge)),
                        Padding(
                          padding: const EdgeInsets.only(top: 50, bottom: 100),
                          child: Center(child: Text('no_order_is_going'.tr)),
                        ),
                      ]),
                    ),
                  ),
                ] else if(profileController.modulePermission != null && profileController.modulePermission!.order!) ...[
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeDefault),
                      child: Column(children: [

                        Row(children: [
                          Text('ongoing_orders'.tr, style: robotoBold.copyWith(fontSize: Dimensions.fontSizeLarge)),
                          const Spacer(),

                          orderController.runningOrders != null ? Padding(
                            padding: const EdgeInsets.only(top: Dimensions.paddingSizeDefault, bottom: Dimensions.paddingSizeSmall),
                            child: InkWell(
                              onTap: () => orderController.toggleCampaignOnly(),
                              child: Row(children: [
                                SizedBox(
                                  height: 24, width: 24,
                                  child: Checkbox(
                                    side: BorderSide(color: Theme.of(context).disabledColor, width: 1),
                                    activeColor: Theme.of(context).primaryColor,
                                    value: orderController.campaignOnly,
                                    onChanged: (isActive) => orderController.toggleCampaignOnly(),
                                  ),
                                ),
                                const SizedBox(width: Dimensions.paddingSizeSmall),

                                Text(
                                  'campaign_orders_only'.tr,
                                  style: robotoRegular.copyWith(fontSize: Dimensions.fontSizeSmall, color: Theme.of(context).disabledColor),
                                ),
                              ]),
                            ),
                          ) : const SizedBox(),

                        ]),
                        const SizedBox(height: Dimensions.paddingSizeExtraSmall),

                        orderController.runningOrders != null ? SizedBox(
                          height: 40,
                          child: ListView.builder(
                            scrollDirection: Axis.horizontal,
                            itemCount: orderController.runningOrders!.length,
                            itemBuilder: (context, index) {
                              return OrderButtonWidget(
                                title: orderController.runningOrders![index].status.tr, index: index,
                                orderController: orderController, fromHistory: false,
                              );
                            },
                          ),
                        ) : const SizedBox(),

                        const SizedBox(height: Dimensions.paddingSizeDefault),
                      ]),
                    ),
                  ),

                  if(orderController.runningOrders == null)
                    SliverPadding(
                      padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeDefault),
                      sliver: SliverList.builder(
                        itemCount: 10,
                        itemBuilder: (context, index) {
                          return OrderShimmerWidget(isEnabled: orderController.runningOrders == null);
                        },
                      ),
                    )
                  else if(orderList.isEmpty)
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeDefault),
                        child: Padding(
                          padding: const EdgeInsets.only(top: 50, bottom: 100),
                          child: Center(child: Text('no_order_found'.tr)),
                        ),
                      ),
                    )
                  else
                    SliverPadding(
                      padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeDefault),
                      sliver: SliverList.builder(
                        itemCount: orderList.length,
                        itemBuilder: (context, index) {
                          return OrderWidget(orderModel: orderList[index], hasDivider: index != orderList.length-1, isRunning: true);
                        },
                      ),
                    ),
                ] else if(profileController.modulePermission != null) ...[
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeDefault),
                      child: const SizedBox.shrink(),
                    ),
                  ),
                ] else ...[
                  SliverPadding(
                    padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeDefault),
                    sliver: SliverList.builder(
                      itemCount: 10,
                      itemBuilder: (context, index) {
                        return OrderShimmerWidget(isEnabled: orderController.runningOrders == null);
                      },
                    ),
                  ),
                ],

              ],
            );
          });
        }),
      ),

    );
  }

}

/// Stands in for the analytics header and its two cards while the store's profile loads.
class _AnalyticsShimmer extends StatelessWidget {
  const _AnalyticsShimmer();

  @override
  Widget build(BuildContext context) {
    return const Column(children: [
      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        ShimmerBox(height: 18, width: 140),
        ShimmerBox(height: 22, width: 70),
      ]),
      SizedBox(height: Dimensions.paddingSizeLarge),
      Row(children: [
        Expanded(child: ShimmerBox(height: 110, radius: Dimensions.radiusDefault)),
        SizedBox(width: Dimensions.paddingSizeLarge),
        Expanded(child: ShimmerBox(height: 110, radius: Dimensions.radiusDefault)),
      ]),
    ]);
  }
}

/// "Welcome! Your Store is Active Now." — the newly activated store's banner, or "under review" for a pending one.
class StoreActiveBanner extends StatelessWidget {
  final bool isPending;
  const StoreActiveBanner({super.key, this.isPending = false});

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeLarge, vertical: Dimensions.paddingSizeLarge),
      decoration: BoxDecoration(
        color: theme.colorScheme.primaryContainer,
        borderRadius: BorderRadius.circular(Dimensions.radiusLarge),
        boxShadow: [BoxShadow(color: Colors.grey.withValues(alpha: 0.15), spreadRadius: 1, blurRadius: 5, offset: const Offset(0, 3))],
      ),
      child: Row(children: [
        SvgPicture.asset(Images.createStore, height: 36, width: 36),
        const SizedBox(width: Dimensions.paddingSizeSmall),

        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(
            (isPending ? 'welcome_your_store_is_under_review' : 'welcome_your_store_is_active_now').tr,
            style: robotoBold.copyWith(fontSize: Dimensions.fontSizeDefault, color: theme.textTheme.bodyLarge!.color?.withValues(alpha: 0.8)),
          ),
          const SizedBox(height: Dimensions.paddingSizeExtraSmall),
          Text(
            isPending ? 'admin_will_review_and_approve_your_request_asap'.tr : 'ensure_setup_is_complete_before_taking_orders'.tr,
            style: robotoRegular.copyWith(fontSize: Dimensions.fontSizeSmall, color: theme.hintColor),
          ),
        ])),
      ]),
    );
  }
}
