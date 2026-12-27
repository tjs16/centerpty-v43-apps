
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:get/get.dart';
import 'package:sixam_mart_store/common/widgets/custom_bottom_sheet_widget.dart';
import 'package:sixam_mart_store/features/auth/controllers/auth_controller.dart';
import 'package:sixam_mart_store/features/service_module/store/screens/all_service_screen.dart';
import 'package:sixam_mart_store/helper/route_helper.dart';
import 'package:sixam_mart_store/features/dashboard/widgets/bottom_nav_item_widget.dart';
import 'package:sixam_mart_store/features/dashboard/widgets/out_of_stock_warning_bottom_sheet.dart';
import 'package:sixam_mart_store/features/disbursement/helper/disbursement_helper.dart';
import 'package:sixam_mart_store/features/home/screens/home_screen.dart';
import 'package:sixam_mart_store/features/home/widgets/provider/store_under_review_bottom_sheet_widget.dart';
import 'package:sixam_mart_store/features/menu/screens/menu_screen.dart';
import 'package:sixam_mart_store/features/order/screens/order_history_screen.dart';
import 'package:sixam_mart_store/features/profile/controllers/profile_controller.dart';
import 'package:sixam_mart_store/features/provider_profile/controllers/store_management_controller.dart';
import 'package:sixam_mart_store/features/rental_module/home/screens/taxi_home_screen.dart';
import 'package:sixam_mart_store/features/rental_module/menu/screens/taxi_menu_screen.dart';
import 'package:sixam_mart_store/features/rental_module/profile/controllers/taxi_profile_controller.dart';
import 'package:sixam_mart_store/features/rental_module/provider/screens/provider_screen.dart';
import 'package:sixam_mart_store/features/rental_module/provider/screens/vehicle_list_screen.dart';
import 'package:sixam_mart_store/features/rental_module/trips/screens/trip_history_screen.dart';
import 'package:sixam_mart_store/features/service_module/home/screens/service_home_screen.dart';
import 'package:sixam_mart_store/features/service_module/menu/screens/service_menu_screen.dart';
import 'package:sixam_mart_store/features/service_module/order/screens/service_booking_history_screen.dart';
import 'package:sixam_mart_store/features/service_module/store/screens/service_store_screen.dart';
import 'package:sixam_mart_store/features/store/screens/all_items_screen.dart';
import 'package:sixam_mart_store/features/store/screens/store_screen.dart';
import 'package:sixam_mart_store/features/subscription/controllers/subscription_controller.dart';
import 'package:sixam_mart_store/util/app_constants.dart';
import 'package:sixam_mart_store/util/dimensions.dart';
import 'package:sixam_mart_store/util/images.dart';

class DashboardScreen extends StatefulWidget {
  final int pageIndex;
  const DashboardScreen({super.key, required this.pageIndex});

  @override
  DashboardScreenState createState() => DashboardScreenState();
}

class DashboardScreenState extends State<DashboardScreen> {
  PageController? _pageController;
  int _pageIndex = 0;
  late List<Widget> _screens;
  FlutterLocalNotificationsPlugin? flutterLocalNotificationsPlugin;
  DisbursementHelper disbursementHelper = DisbursementHelper();

  bool _canAccessOrdersTab(String? moduleType, ProfileController profileController) {
    if (Get.find<AuthController>().isStorePending || profileController.profileModel == null) return false;
    final bool isOwner = Get.find<AuthController>().getUserType() == 'owner';
    if (isOwner) return true;
    if (moduleType == 'rental') {
      return Get.isRegistered<TaxiProfileController>() && (Get.find<TaxiProfileController>().taxiModulePermission?.trip ?? true);
    } else if (moduleType == 'service') {
      return (profileController.modulePermission?.serviceBooking ?? profileController.modulePermission?.order ?? true);
    } else {
      return (profileController.modulePermission?.order ?? true);
    }
  }

  bool _canAccessItemsTab(String? moduleType, ProfileController profileController) {
    // A store under review can still add items, so only the missing profile blocks this tab.
    if (profileController.profileModel == null) return false;
    final bool isOwner = Get.find<AuthController>().getUserType() == 'owner';
    if (isOwner) return true;
    if (moduleType == 'rental') {
      return Get.isRegistered<TaxiProfileController>() && (Get.find<TaxiProfileController>().taxiModulePermission?.vehicle ?? true);
    } else if (moduleType == 'service') {
      return (profileController.modulePermission?.serviceManagement ?? profileController.modulePermission?.item ?? true);
    } else {
      return (profileController.modulePermission?.item ?? true);
    }
  }

  @override
  void initState() {
    super.initState();
    AuthController authController = Get.find<AuthController>();

    _pageIndex = widget.pageIndex;
    _pageController = PageController(initialPage: widget.pageIndex);

    final String moduleType = authController.getModuleType();
    _screens = [
      _homeScreen(moduleType),
      _orderScreen(moduleType),
      _storeScreen(moduleType),
      _allItemsScreen(moduleType),
      Container(),
    ];

    Future.delayed(const Duration(seconds: 1), () {
      setState(() {});
    });

    showDisbursementWarningMessage();

    if(Get.find<SubscriptionController>().isTrialEndModalShown){
      Get.find<SubscriptionController>().trialEndBottomSheet();
    }

    outOfStockBottomSheet();

    final int? pendingStoreId = authController.selectedStoreId;
    if(authController.isStorePending && pendingStoreId != null) {
      // Lets the store's home finish its route transition before the sheet slides up.
      Future.delayed(const Duration(milliseconds: 1200), () => showCustomBottomSheet(child: StoreUnderReviewBottomSheetWidget(storeId: pendingStoreId, showRequest: Get.find<StoreManagementController>().canViewStoreDetails)));
    }
  }

  @override
  void dispose() {
    _pageController?.dispose();
    super.dispose();
  }

  Widget _homeScreen(String moduleType) {
    switch (moduleType) {
      case 'rental':
        return const TaxiHomeScreen();
      case AppConstants.service:
        return const ServiceHomeScreen();
      default:
        return const HomeScreen();
    }
  }

  Widget _orderScreen(String moduleType) {
    switch (moduleType) {
      case 'rental':
        return const TripHistoryScreen();
      case AppConstants.service:
        return const ServiceBookingHistoryScreen();
      default:
        return const OrderHistoryScreen();
    }
  }

  Widget _storeScreen(String moduleType) {
    switch (moduleType) {
      case 'rental':
        return const ProviderScreen();
      case AppConstants.service:
        return const ServiceStoreScreen();
      default:
        return const StoreScreen();
    }
  }

  Widget _allItemsScreen(String moduleType) {
    switch (moduleType) {
      case 'rental':
        return const VehicleListScreen();
      case AppConstants.service:
        return const AllServiceScreen(isTab: true);
      default:
        return AllItemsScreen(isTab: true);
    }
  }

  /// The fourth tab's label and icons follow the store's module.
  ({String title, String selectedIcon, String unselectedIcon}) _allItemsTab(String moduleType) {
    switch (moduleType) {
      case 'rental':
        return (title: 'all_vehicles', selectedIcon: Images.selectedVehicles, unselectedIcon: Images.unselectedVehicles);
      case AppConstants.service:
        return (title: 'all_services', selectedIcon: Images.selectedServices, unselectedIcon: Images.unselectedServices);
      case AppConstants.food:
        return (title: 'all_foods', selectedIcon: Images.selectedFood, unselectedIcon: Images.unselectedFood);
      default:
        return (title: 'all_items', selectedIcon: Images.selectedItems, unselectedIcon: Images.unselectedItems);
    }
  }

  Widget _menuScreen(String moduleType) {
    switch (moduleType) {
      case 'rental':
        return const TaxiMenuScreen();
      case AppConstants.service:
        return const ServiceMenuScreen();
      default:
        return const MenuScreen();
    }
  }

  Future<void> showDisbursementWarningMessage() async{
    disbursementHelper.enableDisbursementWarningMessage(true);
  }

  Future<void> outOfStockBottomSheet() async {
    Future.delayed(const Duration(seconds: 1), () {
      if(Get.find<ProfileController>().profileModel != null && Get.find<ProfileController>().profileModel!.outOfStockCount! > 0 && Get.find<ProfileController>().showLowStockWarning) {
        showModalBottomSheet(
          context: Get.context!, isScrollControlled: true, backgroundColor: Colors.transparent,
          builder: (con) => const OutOfStockWarningBottomSheet(),
        ).then((v) {
          Get.find<ProfileController>().hideLowStockWarning();
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {

    bool keyboardVisible = MediaQuery.viewInsetsOf(context).bottom != 0;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async{
        if(_pageIndex != 0) {
          _setPage(0);
        }else {
          // Every store's back leads out to the provider home.
          Get.find<AuthController>().switchToBusiness();
        }
      },
      child: SafeArea(
        top: false,
        child: Scaffold(

          floatingActionButton: !GetPlatform.isMobile || keyboardVisible ? null : GetBuilder<ProfileController>(
            builder: (profileController) {
              // A store under review opens its store request instead of the store page, which needs a profile it may not get.
              final int? pendingStoreId = Get.find<AuthController>().isStorePending ? Get.find<AuthController>().selectedStoreId : null;
              // The store request is `business/stores/details`, which an employee needs business and store management for.
              bool isDisabled = pendingStoreId != null ? !Get.find<StoreManagementController>().canViewStoreDetails
                  : (Get.find<AuthController>().isStorePending || profileController.profileModel == null || profileController.modulePermission == null);
              bool isSelected = _pageIndex == 2;
              return Container(
                decoration: BoxDecoration(
                  border: Border.all(color: Theme.of(context).cardColor, width: 5),
                  shape: BoxShape.circle,
                  boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 5, spreadRadius: 1)],
                ),
                child: Opacity(
                  opacity: isDisabled ? 0.5 : 1.0,
                  child: FloatingActionButton(
                    // No hero: two dashboards can be alive during a switch (offAll), which made the tag clash.
                    heroTag: null,
                    // Primary only while its page is open, like the other nav items.
                    backgroundColor: isDisabled ? Theme.of(context).disabledColor
                        : isSelected ? Theme.of(context).primaryColor : Theme.of(context).cardColor,
                    elevation: isSelected ? 4 : 0,
                    onPressed: isDisabled ? null : () {
                      if(pendingStoreId != null) {
                        Get.toNamed(RouteHelper.getProviderStoreDetailsRoute(pendingStoreId));
                      } else {
                        _setPage(2);
                      }
                    },
                    child: Image.asset(
                      Get.find<AuthController>().getModuleType() == 'rental' ? Images.taxiHome : Images.restaurant,
                      height: 20, width: 20,
                      color: isDisabled || isSelected ? Theme.of(context).cardColor : Theme.of(context).textTheme.bodyMedium!.color,
                    ),
                  ),
                ),
              );
            }
          ),
          floatingActionButtonLocation: !GetPlatform.isMobile ? null : FloatingActionButtonLocation.centerDocked,

          bottomNavigationBar: !GetPlatform.isMobile ? const SizedBox() : GetBuilder<ProfileController>(
            builder: (profileController) {
              final allItemsTab = _allItemsTab(Get.find<AuthController>().getModuleType());
              return Container(
                height: 65,
                decoration: BoxDecoration(
                  color: Theme.of(context).cardColor,
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(Dimensions.radiusLarge)),
                  boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 5, spreadRadius: 1)],
                ),
                child: Padding(
                  padding: const EdgeInsets.all(Dimensions.paddingSizeExtraSmall),
                  child: Row(children: [
                    BottomNavItemWidget(
                      title: 'home'.tr,
                      selectedIcon: Images.homeSelect,
                      unSelectedIcon: Images.homeUnselect,
                      isSelected: _pageIndex == 0,
                      onTap: () => _setPage(0),
                    ),
                    BottomNavItemWidget(
                      title: Get.find<AuthController>().getModuleType() == 'rental' ? 'trips'.tr
                          : Get.find<AuthController>().getModuleType() == 'service' ? 'bookings'.tr
                          : 'orders'.tr,
                      selectedIcon: Images.orderSelect,
                      unSelectedIcon: Images.orderUnselect,
                      isSelected: _pageIndex == 1,
                      onTap: !_canAccessOrdersTab(Get.find<AuthController>().getModuleType(), profileController) ? null : () => _setPage(1),
                    ),
                    const Expanded(child: SizedBox()),
                    BottomNavItemWidget(
                      title: allItemsTab.title.tr,
                      selectedIcon: allItemsTab.selectedIcon,
                      unSelectedIcon: allItemsTab.unselectedIcon,
                      isSelected: _pageIndex == 3,
                      onTap: !_canAccessItemsTab(Get.find<AuthController>().getModuleType(), profileController) ? null : () => _setPage(3),
                    ),
                    BottomNavItemWidget(
                        title: 'menu'.tr,
                        selectedIcon: Images.menu,
                        unSelectedIcon: Images.menu,
                        isSelected: _pageIndex == 4,
                        // Like Orders and Wallet: the menu waits for the store's profile.
                        onTap: (profileController.profileModel == null || profileController.modulePermission == null) ? null : () {
                          Get.bottomSheet(_menuScreen(Get.find<AuthController>().getModuleType()), backgroundColor: Colors.transparent, isScrollControlled: true);
                        }
                    ),
                  ]),
                ),
              );
            }
          ),
          body: PageView.builder(
            controller: _pageController,
            itemCount: _screens.length,
            physics: const NeverScrollableScrollPhysics(),
            itemBuilder: (context, index) {
              return _screens[index];
            },
          ),
        ),
      ),
    );
  }

  void _setPage(int pageIndex) {
    if (!Get.find<SubscriptionController>().isTrialEndModalShown) {
      Get.find<SubscriptionController>().trialEndBottomSheet().then((trialEnd) {
        if (trialEnd) {
          setState(() {
            _pageController!.jumpToPage(pageIndex);
            _pageIndex = pageIndex;
          });
        } else {
          Get.find<SubscriptionController>().setTrialEndModalShown(true);
        }
      });
    }
  }
}
