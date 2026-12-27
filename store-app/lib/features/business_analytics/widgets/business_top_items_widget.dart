import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shimmer_animation/shimmer_animation.dart';
import 'package:sixam_mart_store/common/widgets/custom_image_widget.dart';
import 'package:sixam_mart_store/features/business_analytics/domain/models/business_overview_model.dart';
import 'package:sixam_mart_store/features/auth/controllers/auth_controller.dart';
import 'package:sixam_mart_store/features/home/controllers/provider_my_stores_controller.dart';
import 'package:sixam_mart_store/features/profile/controllers/profile_controller.dart';
import 'package:sixam_mart_store/features/rental_module/provider/screens/vehicle_details_screen.dart';
import 'package:sixam_mart_store/helper/notification_helper.dart';
import 'package:sixam_mart_store/helper/route_helper.dart';
import 'package:sixam_mart_store/util/app_constants.dart';
import 'package:sixam_mart_store/util/dimensions.dart';
import 'package:sixam_mart_store/util/styles.dart';

/// A two-column item section: `null` shimmers while loading, an empty list shows an empty-state card.
class BusinessTopItemsWidget extends StatelessWidget {
  final String title;
  final List<BusinessTopItemModel>? items;
  final bool showRating;
  const BusinessTopItemsWidget({super.key, required this.title, required this.items, this.showRating = false});

  /// The API sends ten, the design has room for four and no "View All".
  static const int _visibleItems = 4;

  @override
  Widget build(BuildContext context) {
    if(items != null && items!.isEmpty) {
      return Padding(
        padding: const EdgeInsets.only(bottom: Dimensions.paddingSizeExtraLarge),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: robotoMedium.copyWith(fontSize: Dimensions.fontSizeLarge)),
          const SizedBox(height: Dimensions.paddingSizeSmall),

          _EmptyCard(
            icon: showRating ? Icons.star_rounded : Icons.shopping_cart_rounded,
            title: (showRating ? 'no_top_rated_items_yet' : 'no_top_selling_items_yet').tr,
            hint: (showRating ? 'top_rated_items_empty_hint' : 'top_selling_items_empty_hint').tr,
          ),
        ]),
      );
    }
    final int itemCount = items == null ? _visibleItems : items!.length.clamp(0, _visibleItems);

    return Padding(
      padding: const EdgeInsets.only(bottom: Dimensions.paddingSizeExtraLarge),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title, style: robotoMedium.copyWith(fontSize: Dimensions.fontSizeLarge)),
        const SizedBox(height: Dimensions.paddingSizeSmall),

        GridView.builder(
          shrinkWrap: true,
          padding: EdgeInsets.zero,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2, crossAxisSpacing: Dimensions.paddingSizeSmall, mainAxisSpacing: Dimensions.paddingSizeSmall, childAspectRatio: 158.5 / 194.5,
          ),
          itemCount: itemCount,
          itemBuilder: (context, index) => items == null ? const _ItemShimmer() : _ItemCard(item: items![index], showRating: showRating),
        ),
      ]),
    );
  }
}

/// Shown in place of the grid when a section has no items yet.
class _EmptyCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String hint;
  const _EmptyCard({required this.icon, required this.title, required this.hint});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 200, width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeLarge),
      decoration: BoxDecoration(
        color: Theme.of(context).disabledColor.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(Dimensions.radiusExtraLarge),
      ),
      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        Icon(icon, size: 50, color: Theme.of(context).disabledColor),
        const SizedBox(height: Dimensions.paddingSizeDefault),

        Text(title, textAlign: TextAlign.center, style: robotoMedium.copyWith(fontSize: Dimensions.fontSizeLarge)),
        const SizedBox(height: Dimensions.paddingSizeExtraSmall),

        Text(
          hint, textAlign: TextAlign.center,
          style: robotoRegular.copyWith(fontSize: Dimensions.fontSizeSmall, color: Theme.of(context).hintColor),
        ),
      ]),
    );
  }
}

class _ItemCard extends StatelessWidget {
  final BusinessTopItemModel item;
  final bool showRating;
  const _ItemCard({required this.item, required this.showRating});

  static const Color _ratingColor = Color(0xFFE6A832);

  /// Item details belong to a store, so the item's store opens first, as it does for a notification.
  void _openDetails() {
    debugPrint('======clicked: ${item.name}======');
    NotificationHelper.openInStore(item.storeId, () {
      final AuthController authController = Get.find<AuthController>();
      // A store missing from the vendor's list stays closed, and the details screen can't build without one.
      if(authController.selectedStoreId != item.storeId) {
        return;
      }
      final String moduleType = authController.getModuleType();
      if(moduleType == 'rental') {
        Get.to(() => VehicleDetailsScreen(vehicleId: item.id!));
      }else if(moduleType == AppConstants.service) {
        Get.toNamed(RouteHelper.getServiceDetailsRoute(item.id!));
      // The details screen reads the store's profile as it builds, so a failed load opens nothing.
      }else if(Get.find<ProfileController>().profileModel != null) {
        Get.toNamed(RouteHelper.getItemDetailsRoute(itemId: item.id!));
      }
    });
  }

  /// A vehicle belongs to a rental store, whose count is rentals, not sales. The dashboard mixes every
  /// store's items, so the module comes from the item's store in the vendor's list.
  bool get _isRental {
    final AuthController authController = Get.find<AuthController>();
    final String moduleType = item.storeId == null || item.storeId == authController.selectedStoreId
        ? authController.getModuleType()
        : Get.find<ProviderMyStoresController>().storeList?.firstWhereOrNull((store) => store.id == item.storeId)?.moduleType ?? '';
    return moduleType == 'rental';
  }

  @override
  Widget build(BuildContext context) {
    final TextStyle badgeStyle = robotoMedium.copyWith(fontSize: Dimensions.fontSizeSmall, color: Colors.white);

    return InkWell(
      // Without both ids there is no details screen to open.
      onTap: item.id != null && item.storeId != null ? _openDetails : null,
      borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
          border: Border.all(color: Theme.of(context).disabledColor.withValues(alpha: 0.2)),
        ),
        // Stretch: otherwise the Stack shrinks to its only sized child, the badge, and the image with it.
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Expanded(child: Stack(alignment: Alignment.bottomCenter, children: [
            Positioned.fill(child: ClipRRect(
              borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
              child: CustomImageWidget(image: item.imageFullUrl ?? '', height: double.infinity, width: double.infinity, fit: BoxFit.cover),
            )),
  
            Container(
              margin: const EdgeInsets.only(bottom: Dimensions.paddingSizeSmall),
              padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeSmall, vertical: Dimensions.paddingSizeExtraSmall),
              decoration: BoxDecoration(
                color: showRating ? _ratingColor : Theme.of(context).primaryColor,
                borderRadius: BorderRadius.circular(19),
                boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.1), blurRadius: 8, offset: const Offset(0, 5))],
              ),
              child: showRating ? Row(mainAxisSize: MainAxisSize.min, children: [
                const Icon(Icons.star_rounded, size: 14, color: Colors.white),
                const SizedBox(width: 3),
                Text((item.avgRating ?? 0).toStringAsFixed(1), style: badgeStyle),
              ]) : Text('${item.orderCount ?? 0} ${(_isRental ? 'rented' : 'sold').tr}', style: badgeStyle),
            ),
          ])),
  
          Padding(
            padding: const EdgeInsets.all(Dimensions.paddingSizeSmall),
            child: Text(item.name ?? '', maxLines: 1, overflow: TextOverflow.ellipsis, style: robotoRegular.copyWith(fontSize: Dimensions.fontSizeDefault)),
          ),
        ]),
      ),
    );
  }
}

class _ItemShimmer extends StatelessWidget {
  const _ItemShimmer();

  @override
  Widget build(BuildContext context) {
    return Shimmer(
      child: Container(decoration: BoxDecoration(color: Theme.of(context).shadowColor, borderRadius: BorderRadius.circular(Dimensions.radiusDefault))),
    );
  }
}
