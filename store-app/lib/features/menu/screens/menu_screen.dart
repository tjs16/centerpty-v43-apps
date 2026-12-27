import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:sixam_mart_store/features/auth/controllers/auth_controller.dart';
import 'package:sixam_mart_store/features/auth/domain/models/module_permission_model.dart';
import 'package:sixam_mart_store/features/bundle_item/controllers/bundle_item_controller.dart';
import 'package:sixam_mart_store/features/menu/domain/models/menu_model.dart';
import 'package:sixam_mart_store/features/menu/widgets/menu_button_widget.dart';
import 'package:sixam_mart_store/features/profile/controllers/profile_controller.dart';
import 'package:sixam_mart_store/features/profile/domain/models/profile_model.dart';
import 'package:sixam_mart_store/features/splash/controllers/splash_controller.dart';
import 'package:sixam_mart_store/helper/responsive_helper.dart';
import 'package:sixam_mart_store/helper/route_helper.dart';
import 'package:sixam_mart_store/util/app_constants.dart';
import 'package:sixam_mart_store/util/dimensions.dart';
import 'package:sixam_mart_store/util/images.dart';

class MenuScreen extends StatelessWidget {
  const MenuScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return GetBuilder<ProfileController>(initState: (_) => Get.find<ProfileController>().getProfile(), builder: (profileController) {

      Store? store = profileController.profileModel?.stores;
      ModulePermissionModel? modulePermission = profileController.modulePermission;

      if(store == null || modulePermission == null) {
        return Container(
          height: 200,
          decoration: BoxDecoration(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(Dimensions.radiusExtraLarge)),
            color: Theme.of(context).cardColor,
          ),
          child: const Center(child: CircularProgressIndicator()),
        );
      }

      final List<MenuModel> menuList = [];

      if(modulePermission.item!) {
        menuList.add(MenuModel(
          icon: Images.pendingItemIcon, title: 'pending_item'.tr, route: RouteHelper.getPendingItemRoute(),
        ));
        if(store.module?.moduleType == 'pharmacy' && (store.itemSection ?? false)) {
          menuList.add(MenuModel(icon: '', iconData: Icons.photo_library_outlined, title: 'item_gallery'.tr, route: RouteHelper.getItemGalleryRoute()));
        }
      }

      if(store.module?.moduleType == 'pharmacy' && (store.prescriptionStatus ?? false) && (modulePermission.order ?? false)) {
        menuList.add(MenuModel(icon: '', iconData: Icons.receipt_long_outlined, title: 'prescription_request_list'.tr, route: RouteHelper.getPrescriptionRequestsRoute()));
      }

      if(modulePermission.storeSetup!) {
        menuList.add(MenuModel(icon: Images.settingIcon, title: Get.find<SplashController>().configModel!.moduleConfig!.module!.showRestaurantText! ? 'restaurant_config'.tr : 'store_config'.tr, route: RouteHelper.getStoreSettingsRoute(store)));
      }

    if((modulePermission.category ?? false) || (modulePermission.myCategory ?? false)) {
      menuList.add(MenuModel(icon: Images.categories, title: 'categories'.tr, route: RouteHelper.getCategoriesRoute()));
    }

      if(modulePermission.banner!) {
        menuList.add(MenuModel(icon: Images.bannerIcon, title: 'banner'.tr, route: RouteHelper.getBannerListRoute()));
      }

      if(modulePermission.advertisementList!){
        menuList.add(MenuModel(icon: Images.adsMenu, title: 'advertisements'.tr, route: RouteHelper.getAdvertisementListRoute()));
      }

      if(modulePermission.campaign!) {
        menuList.add(MenuModel(icon: Images.campaign, title: 'campaign'.tr, route: RouteHelper.getCampaignRoute()));
      }

      final String? moduleType = store.module?.moduleType;
      final bool supportsOfferCampaigns = moduleType != null && moduleType != 'rental' && moduleType != AppConstants.service;

    if(supportsOfferCampaigns && (modulePermission.coupon ?? false)) {
      menuList.add(MenuModel(icon: Images.bogo, title: 'bogo_offer'.tr, route: RouteHelper.getBogoOfferRoute()));
      menuList.add(MenuModel(icon: Images.happyHour, iconColor: Colors.white, title: 'happy_hour'.tr, route: RouteHelper.getHappyHourRoute()));
    }

    final bool bundleFeatureEnabled = moduleType != null && BundleItemController.supportedModuleTypes.contains(moduleType)
        && (Get.find<SplashController>().configModel!.productBundleStatus ?? false)
        && (Get.find<SplashController>().configModel!.productBundleModuleTypes?.contains(moduleType) ?? false)
        && (modulePermission.coupon ?? false);
    if(bundleFeatureEnabled) {
      menuList.add(MenuModel(icon: Images.bundleIcon, iconColor: Colors.white, title: 'bundle_item'.tr, route: RouteHelper.getBundlePackageListRoute()));
    }

    if(store.module!.moduleType != 'food' && (modulePermission.item ?? false)) {
      menuList.add(MenuModel(icon: Images.warning, iconColor: Colors.white, title: 'low_stock'.tr, route: RouteHelper.getLowStockRoute()));
    }

      if(modulePermission.reviews! && (store.reviewsSection ?? false)){
        menuList.add(MenuModel(
          icon: Images.review, title: 'reviews'.tr, route: RouteHelper.getCustomerReviewRoute(),
          isNotSubscribe: store.storeBusinessModel == 'subscription' && Get.find<ProfileController>().profileModel!.subscription!.review == 0,
        ));
      }

      if(modulePermission.businessPlan!){
        menuList.add(MenuModel(icon: Images.mySubscriptionIcon, title: 'my_business_plan'.tr, route: RouteHelper.getMySubscriptionRoute()));
      }

      if(store.module!.moduleType == 'food' && modulePermission.addon!) {
        menuList.add(MenuModel(icon: Images.addon, title: 'addons'.tr, route: RouteHelper.getAddonsRoute()));
      }

      if(modulePermission.chat!) {
        menuList.add(
          MenuModel(
            icon: Images.chat, title: 'conversation'.tr, route: RouteHelper.getConversationListRoute(),
            isNotSubscribe: (store.storeBusinessModel == 'subscription' && Get.find<ProfileController>().profileModel!.subscription!.chat == 0),
          ),
        );
      }

      if(modulePermission.reels! && Get.find<SplashController>().configModel!.reelsModule?.vendorCanUploadReels == true) {
        menuList.add(MenuModel(icon: Images.reels, title: 'reels'.tr, route: RouteHelper.getReelsRoute()));
      }
      menuList.add(MenuModel(icon: Images.language, title: 'language'.tr, route: '', isLanguage: true));

      if(modulePermission.coupon!) {
        menuList.add(MenuModel(icon: Images.coupon, title: 'coupon'.tr, route: RouteHelper.getCouponRoute()));
      }

    if((modulePermission.reportSection ?? false) || (modulePermission.storeEarningReport ?? false) || (modulePermission.expenseReport ?? false) || (modulePermission.vatReport ?? false)) {
      menuList.add(MenuModel(icon: Images.expense, title: 'reports'.tr, route: RouteHelper.getReportsRoute()));
    }

      if(modulePermission.disbursementReport! || modulePermission.walletMethod!){
        if(Get.find<SplashController>().configModel!.disbursementType == 'automated') {
          menuList.add(MenuModel(icon: Images.disbursementIcon, title: 'disbursement'.tr, route: RouteHelper.getDisbursementMenuRoute()));
        }
      }
      menuList.add(MenuModel(icon: Images.settingIcon, title: 'settings'.tr, route: RouteHelper.getSettingRoute()));

      // Inside a store the last entry leads back to the provider home rather than signing out.
      menuList.add(MenuModel(icon: Images.mainDashboard, title: 'main_dashboard'.tr, route: '', isBackToBusiness: true));

      // A store under review can only prepare its items and categories, or go back to the main dashboard.
      if(Get.find<AuthController>().isStorePending) {
        for(final MenuModel menu in menuList) {
          menu.isDisabled = !menu.isBackToBusiness && menu.route != RouteHelper.getPendingItemRoute() && menu.route != RouteHelper.getCategoriesRoute();
        }
      }

      return Container(
        padding: const EdgeInsets.all(Dimensions.paddingSizeDefault),
        decoration: BoxDecoration(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(Dimensions.radiusExtraLarge)),
          color: Theme.of(context).cardColor,
        ),
        child: Column(mainAxisSize: MainAxisSize.min, children: [

          InkWell(
            onTap: () => Get.back(),
            child: const Icon(Icons.keyboard_arrow_down_rounded, size: 30),
          ),
          const SizedBox(height: Dimensions.paddingSizeExtraSmall),

          GridView.builder(
            physics: const NeverScrollableScrollPhysics(),
            shrinkWrap: true,
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 4, childAspectRatio: ResponsiveHelper.isTab(context) ? 1/1.5 : (1/1.22),
              crossAxisSpacing: Dimensions.paddingSizeExtraSmall, mainAxisSpacing: Dimensions.paddingSizeExtraSmall,
            ),
            itemCount: menuList.length,
            itemBuilder: (context, index) {
              return MenuButtonWidget(menu: menuList[index], isLogout: false);
            },
          ),
          const SizedBox(height: Dimensions.paddingSizeSmall),

        ]),
      );
    });
  }
}
