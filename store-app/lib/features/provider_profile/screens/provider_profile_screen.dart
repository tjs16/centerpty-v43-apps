import 'package:sixam_mart_store/common/widgets/custom_bottom_sheet_widget.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:get/get.dart';
import 'package:sixam_mart_store/common/widgets/confirmation_bottom_sheet_widget.dart';
import 'package:sixam_mart_store/common/widgets/custom_image_widget.dart';
import 'package:sixam_mart_store/features/auth/controllers/auth_controller.dart';
import 'package:sixam_mart_store/features/home/controllers/provider_my_stores_controller.dart';
import 'package:sixam_mart_store/features/profile/controllers/profile_controller.dart';
import 'package:sixam_mart_store/features/provider_profile/controllers/provider_profile_controller.dart';
import 'package:sixam_mart_store/features/provider_profile/domain/models/provider_profile_model.dart';
import 'package:sixam_mart_store/features/provider_profile/widgets/provider_shimmer_widgets.dart';
import 'package:sixam_mart_store/features/rental_module/driver/screens/driver_list_screen.dart';
import 'package:sixam_mart_store/features/rental_module/profile/controllers/taxi_profile_controller.dart';
import 'package:sixam_mart_store/helper/price_converter_helper.dart';
import 'package:sixam_mart_store/helper/route_helper.dart';
import 'package:sixam_mart_store/util/dimensions.dart';
import 'package:sixam_mart_store/util/images.dart';
import 'package:sixam_mart_store/util/styles.dart';

/// The provider-level profile, drawn from `GET provider/profile`.
class ProviderProfileScreen extends StatefulWidget {
  const ProviderProfileScreen({super.key});

  @override
  State<ProviderProfileScreen> createState() => _ProviderProfileScreenState();
}

class _ProviderProfileScreenState extends State<ProviderProfileScreen> {
  static const double _headerHeight = 170;
  static const double _avatarSize = 110;

  final ScrollController _scrollController = ScrollController();
  bool _isToolbarFilled = false;

  @override
  void initState() {
    super.initState();
    Get.find<ProviderProfileController>().getProviderProfile();
    // Loads the store list too: Drivers and Delivery Man depend on the vendor's stores.
    Get.find<ProviderMyStoresController>().loadDeliveryManAccess();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  /// The pinned toolbar fills in as the avatar reaches it, so the two never overlap.
  void _onScroll() {
    final bool isFilled = _scrollController.offset >= _headerHeight - (_avatarSize * 0.5) - kToolbarHeight;
    if(isFilled != _isToolbarFilled) {
      setState(() => _isToolbarFilled = isFilled);
    }
  }

  @override
  Widget build(BuildContext context) {
    final double topPadding = MediaQuery.paddingOf(context).top;
    final double bgHeight = topPadding + _headerHeight + Dimensions.paddingSizeExtraOverLarge;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: _isToolbarFilled && !Get.isDarkMode ? SystemUiOverlayStyle.dark : SystemUiOverlayStyle.light,
      child: Scaffold(
        body: GetBuilder<ProviderProfileController>(builder: (profileController) {
          final ProviderProfileModel? profile = profileController.providerProfile;

          return Stack(children: [
            RefreshIndicator(
              onRefresh: () => profileController.getProviderProfile(),
              edgeOffset: topPadding + kToolbarHeight,
              child: SingleChildScrollView(
                controller: _scrollController,
                physics: const AlwaysScrollableScrollPhysics(),
                child: Column(children: [
                  Stack(clipBehavior: Clip.none, alignment: Alignment.topCenter, children: [
                    Image.asset(Images.providerProfileBg, height: bgHeight, width: double.infinity, fit: BoxFit.cover),

                    Positioned(
                      top: topPadding + _headerHeight, left: 0, right: 0,
                      child: Container(
                        height: _avatarSize,
                        decoration: BoxDecoration(
                          color: Theme.of(context).scaffoldBackgroundColor,
                          borderRadius: const BorderRadius.vertical(top: Radius.circular(Dimensions.radiusExtraLarge * 2)),
                        ),
                      ),
                    ),

                    Positioned(
                      top: topPadding + _headerHeight - (_avatarSize * 0.5),
                      child: Container(
                        decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: Theme.of(context).cardColor, width: 2)),
                        child: profile == null ? Container(
                          height: _avatarSize, width: _avatarSize,
                          decoration: BoxDecoration(shape: BoxShape.circle, color: Theme.of(context).cardColor),
                          child: const ShimmerBox(shape: BoxShape.circle),
                        ) : ClipOval(child: CustomImageWidget(
                          image: profile.imageFullUrl ?? '', height: _avatarSize, width: _avatarSize, fit: BoxFit.cover,
                        )),
                      ),
                    ),
                  ]),
                  SizedBox(height: _avatarSize * 0.4 - Dimensions.paddingSizeExtraSmall),

                  if(profile == null)
                    const ProviderProfileShimmer()
                  else ...[
                    _ProfileInfo(profile: profile),
                    const SizedBox(height: Dimensions.paddingSizeExtraLarge),

                    _ProfileStats(profile: profile),
                    const SizedBox(height: Dimensions.paddingSizeExtraLarge),

                    const _ProfileMenu(),
                  ],
                  SizedBox(height: MediaQuery.paddingOf(context).bottom + Dimensions.paddingSizeLarge),
                ]),
              ),
            ),

            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: EdgeInsets.only(top: topPadding),
              decoration: BoxDecoration(
                color: _isToolbarFilled ? Theme.of(context).cardColor : Theme.of(context).cardColor.withValues(alpha: 0),
                boxShadow: _isToolbarFilled ? [BoxShadow(color: Colors.grey.withValues(alpha: 0.15), blurRadius: 5, offset: const Offset(0, 2))] : null,
              ),
              child: _toolbar(_isToolbarFilled ? Theme.of(context).textTheme.bodyLarge!.color! : Colors.white),
            ),
          ]);
        }),
      ),
    );
  }

  Widget _toolbar(Color color) {
    return TweenAnimationBuilder<Color?>(
      tween: ColorTween(end: color),
      duration: const Duration(milliseconds: 200),
      builder: (context, animatedColor, child) => SizedBox(height: kToolbarHeight, width: double.infinity, child: Stack(alignment: Alignment.center, children: [
        Text('my_profile'.tr, style: robotoMedium.copyWith(fontSize: Dimensions.fontSizeExtraLarge, color: animatedColor)),
        Positioned(left: Dimensions.paddingSizeExtraSmall, child: IconButton(
          onPressed: () => Get.back(),
          icon: Icon(Icons.arrow_back_ios_new_rounded, color: animatedColor, size: 22),
        )),
      ])),
    );
  }
}

class _ProfileInfo extends StatelessWidget {
  final ProviderProfileModel profile;
  const _ProfileInfo({required this.profile});

  @override
  Widget build(BuildContext context) {
    final TextStyle detailStyle = robotoRegular.copyWith(fontSize: Dimensions.fontSizeSmall, color: Theme.of(context).textTheme.bodyLarge!.color?.withValues(alpha: 0.6));

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeDefault),
      child: Column(children: [
        Text(profile.fullName, textAlign: TextAlign.center, style: robotoBold.copyWith(fontSize: Dimensions.fontSizeLarge)),
        const SizedBox(height: Dimensions.paddingSizeExtraSmall),

        Wrap(alignment: WrapAlignment.center, crossAxisAlignment: WrapCrossAlignment.center, children: [
          if(profile.phone != null) Text(profile.phone!, style: detailStyle),
          if(profile.phone != null && profile.email != null) Container(
            height: 12, width: 1, margin: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeSmall),
            color: Theme.of(context).disabledColor.withValues(alpha: 0.5),
          ),
          if(profile.email != null) Text(profile.email!, style: detailStyle),
        ]),

        if(profile.address != null && profile.address!.isNotEmpty) 
          Text(profile.address!, textAlign: TextAlign.center, style: detailStyle),
      ]),
    );
  }
}

class _ProfileStats extends StatelessWidget {
  final ProviderProfileModel profile;
  const _ProfileStats({required this.profile});

  @override
  Widget build(BuildContext context) {
    final List<({String icon, String title, String value})> stats = [
      (icon: Images.totalStore, title: 'total_store'.tr, value: '${profile.totalStores ?? 0}'),
      (icon: Images.totalItems, title: 'total_items'.tr, value: '${profile.totalItems ?? 0}'),
      (icon: Images.totalOrder, title: 'total_order'.tr, value: '${profile.totalOrders ?? 0}'),
      (icon: Images.totalEarnings, title: 'total_earning'.tr, value: PriceConverterHelper.convertPrice(profile.totalEarning)),
    ];

    return SizedBox(
      height: 75,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeDefault),
        itemCount: stats.length,
        separatorBuilder: (context, index) => const SizedBox(width: Dimensions.paddingSizeDefault),
        itemBuilder: (context, index) {
          return Container(
            width: 170,
            padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeDefault),
            decoration: BoxDecoration(
              color: Theme.of(context).disabledColor.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
              border: Border.all(color: Theme.of(context).disabledColor.withValues(alpha: 0.2)),
            ),
            child: Row(children: [
              SvgPicture.asset(stats[index].icon, height: 36, width: 36),
              const SizedBox(width: Dimensions.paddingSizeSmall),

              Expanded(child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(
                  stats[index].title, maxLines: 1, overflow: TextOverflow.ellipsis,
                  style: robotoRegular.copyWith(fontSize: Dimensions.fontSizeSmall, color: Theme.of(context).textTheme.bodyLarge!.color?.withValues(alpha: 0.7)),
                ),
                const SizedBox(height: 2),
                FittedBox(
                  fit: BoxFit.scaleDown, alignment: Alignment.centerLeft,
                  child: Text(stats[index].value, style: robotoBold.copyWith(fontSize: Dimensions.fontSizeDefault)),
                ),
              ])),
            ]),
          );
        },
      ),
    );
  }
}

class _ProfileMenu extends StatelessWidget {
  const _ProfileMenu();

  @override
  Widget build(BuildContext context) {
    // Drivers belong to the vendor, not one store, so rental vendors manage them here.
    return GetBuilder<ProviderMyStoresController>(builder: (myStoresController) {
      final bool hasRentalStore = myStoresController.storeList?.any((store) => store.moduleType == 'rental') ?? false;
      final bool hasServiceStore = myStoresController.storeList?.any((store) => store.moduleType == 'service') ?? false;
      return _menuList(context, hasRentalStore, hasServiceStore, myStoresController.hasDeliveryManAccess);
    });
  }

  Widget _menuList(BuildContext context, bool hasRentalStore, bool hasServiceStore, bool hasDeliveryManAccess) {
    final bool isOwner = Get.find<AuthController>().getUserType() == 'owner';
    final permission = Get.find<ProfileController>().modulePermission;

    final bool canBusinessSettings = isOwner || (permission?.businessSettings ?? true);
    final bool canStoreManagement = isOwner || (permission?.storeManagement ?? true);
    final bool canDisbursementMethod = isOwner || (permission?.walletMethod ?? false);
    final bool canWallet = isOwner || (permission?.wallet ?? true) || (permission?.walletManagement ?? true);
    final bool canReport = isOwner || (permission?.reportSection ?? true) || (permission?.report ?? true) || (permission?.expenseReport ?? true) || (permission?.vatReport ?? true);
    final bool canDriver = isOwner || (permission?.driver ?? false) || (Get.isRegistered<TaxiProfileController>() && (Get.find<TaxiProfileController>().taxiModulePermission?.driver ?? false));
    final bool canDeliveryMan = isOwner || (permission?.deliveryman ?? true) || (permission?.deliverymanManagement ?? true);
    final bool canServiceMan = isOwner || (permission?.serviceman ?? true);

    final List<({IconData icon, String title, VoidCallback onTap})> menus = [
      // `profile` key = may edit; the profile itself is always viewable.
      if(isOwner || (permission?.profile ?? false)) (icon: Icons.account_circle_outlined, title: 'edit_profile', onTap: () => Get.toNamed(RouteHelper.getUpdateProfileRoute())),
      if(canBusinessSettings) (icon: Icons.settings_outlined, title: 'business_config', onTap: () => Get.toNamed(RouteHelper.getBusinessConfigRoute())),
      if(canStoreManagement) (icon: Icons.storefront_outlined, title: 'store_management', onTap: () => Get.toNamed(RouteHelper.getStoreManagementRoute())),
      if(canWallet) (icon: Icons.account_balance_wallet_outlined, title: 'wallet', onTap: () => Get.toNamed(RouteHelper.getWalletRoute())),
      if(canDisbursementMethod) (icon: Icons.account_balance_outlined, title: 'disbursement_method', onTap: () => Get.toNamed(RouteHelper.getWithdrawMethodRoute())),
      if(canReport) (icon: Icons.bar_chart_rounded, title: 'report', onTap: () => Get.toNamed(RouteHelper.getReportsRoute())),
      if(hasRentalStore && canDriver) (icon: Icons.drive_eta_outlined, title: 'drivers', onTap: () => Get.to(() => const DriverListScreen())),
      if(hasDeliveryManAccess && canDeliveryMan) (icon: Icons.delivery_dining_outlined, title: 'delivery_man', onTap: () => Get.toNamed(RouteHelper.getDeliveryManRoute())),
      if(hasServiceStore && canServiceMan) (icon: Icons.handyman_outlined, title: 'service_man', onTap: () => Get.toNamed(RouteHelper.getServiceManRoute())),
      (icon: Icons.tune_rounded, title: 'settings', onTap: () => Get.toNamed(RouteHelper.getSettingRoute())),
      (icon: Icons.privacy_tip_outlined, title: 'privacy_policy', onTap: () => Get.toNamed(RouteHelper.getPrivacyRoute())),
      (icon: Icons.description_outlined, title: 'terms_condition', onTap: () => Get.toNamed(RouteHelper.getTermsRoute())),
    ];

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeDefault),
      child: Column(children: [
        for(final menu in menus)
          Container(
            margin: const EdgeInsets.only(bottom: Dimensions.paddingSizeSmall),
            height: 52,
            decoration: BoxDecoration(
              color: Theme.of(context).cardColor,
              borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
              boxShadow: [BoxShadow(color: Colors.grey.withValues(alpha: 0.1), blurRadius: 5, offset: const Offset(0, 1))],
            ),
            child: InkWell(
              onTap: menu.onTap,
              borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeDefault),
                child: Row(children: [
                  Icon(menu.icon, size: 22, color: Theme.of(context).hintColor),
                  const SizedBox(width: Dimensions.paddingSizeSmall),
                  Expanded(child: Text(menu.title.tr, style: robotoRegular.copyWith(fontSize: Dimensions.fontSizeDefault, color: Theme.of(context).textTheme.bodyLarge!.color?.withValues(alpha: 0.6)))),
                  Icon(Icons.chevron_right_rounded, color: Theme.of(context).hintColor),
                ]),
              ),
            ),
          ),
        const SizedBox(height: Dimensions.paddingSizeExtraSmall),

        TextButton.icon(
          onPressed: () => showCustomBottomSheet(child: ConfirmationBottomSheetWidget(icon: Images.support, description: 'are_you_sure_to_logout'.tr, isLogOut: true, onYesPressed: () async {
            Get.find<AuthController>().clearSharedData();
            await Get.find<ProfileController>().trialWidgetShow(route: RouteHelper.payment);
            Get.offAllNamed(RouteHelper.getSignInRoute());
          })),
          icon: Icon(Icons.logout_rounded, color: Theme.of(context).colorScheme.error, size: 20),
          label: Text('logout'.tr, style: robotoRegular.copyWith(fontSize: Dimensions.fontSizeDefault, color: Theme.of(context).textTheme.bodyLarge!.color)),
        ),
      ]),
    );
  }
}
