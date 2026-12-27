import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:get/get.dart';
import 'package:shimmer_animation/shimmer_animation.dart';
import 'package:sixam_mart_store/common/widgets/custom_bottom_sheet_widget.dart';
import 'package:sixam_mart_store/common/widgets/custom_image_widget.dart';
import 'package:sixam_mart_store/features/auth/controllers/auth_controller.dart';
import 'package:sixam_mart_store/features/home/controllers/provider_my_stores_controller.dart';
import 'package:sixam_mart_store/features/home/domain/models/provider_my_store_model.dart';
import 'package:sixam_mart_store/features/home/widgets/provider/all_stores_bottom_sheet_widget.dart';
import 'package:sixam_mart_store/features/provider_profile/widgets/managed_store_card_widget.dart';
import 'package:sixam_mart_store/helper/string_extensions.dart';
import 'package:sixam_mart_store/util/dimensions.dart';
import 'package:sixam_mart_store/util/images.dart';
import 'package:sixam_mart_store/util/styles.dart';

/// The vendor's approved stores, drawn from `GET business/my-stores?sort=`.
class MyStoresSectionWidget extends StatelessWidget {
  const MyStoresSectionWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return GetBuilder<ProviderMyStoresController>(builder: (myStoresController) {
      final List<ProviderMyStoreModel>? storeList = myStoresController.storeList;
      if(storeList != null && storeList.isEmpty) {
        return const SizedBox();
      }

      return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Text('my_stores'.tr, style: robotoMedium.copyWith(fontSize: Dimensions.fontSizeLarge))),

          InkWell(
            onTap: storeList == null ? null : () => showCustomBottomSheet(child: const AllStoresBottomSheetWidget()),
            child: Row(children: [
              Text('see_all'.tr, style: robotoSemiBold.copyWith(fontSize: Dimensions.fontSizeDefault, color: Theme.of(context).colorScheme.tertiary)),
              Icon(Icons.chevron_right_rounded, size: 20, color: Theme.of(context).colorScheme.tertiary),
            ]),
          ),
        ]),
        const SizedBox(height: Dimensions.paddingSizeDefault),

        SizedBox(
          // The card is fixed-size content (logo row + stats strip), so a screen-relative height overflowed on short phones.
          height: 126,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            clipBehavior: Clip.none,
            itemCount: storeList?.length ?? 2,
            separatorBuilder: (context, index) => const SizedBox(width: Dimensions.paddingSizeDefault),
            itemBuilder: (context, index) {
              return SizedBox(
                width: MediaQuery.sizeOf(context).width * 0.75,
                child: storeList == null ? const _StoreCardShimmer() : InkWell(
                  onTap: () => openStore(storeList[index]),
                  borderRadius: BorderRadius.circular(Dimensions.radiusMedium),
                  child: _StoreCard(store: storeList[index]),
                ),
              );
            },
          ),
        ),
      ]);
    });
  }
}

class _StoreCard extends StatelessWidget {
  final ProviderMyStoreModel store;
  const _StoreCard({required this.store});

  @override
  Widget build(BuildContext context) {
    final bool hasStats = store.itemsCount != null || store.activeOrdersCount != null;
    final bool isRental = store.moduleType == 'rental';
    return Container(
      padding: const EdgeInsets.all(Dimensions.paddingSizeDefault),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(Dimensions.radiusMedium),
        boxShadow: [BoxShadow(color: Colors.grey.withValues(alpha: 0.15), spreadRadius: 1, blurRadius: 5, offset: const Offset(0, 3))],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        StoreTitleWidget(store: store),

        if(hasStats) ...[
          const Spacer(),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeSmall, vertical: Dimensions.paddingSizeSmall),
            decoration: BoxDecoration(
              color: Theme.of(context).disabledColor.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
            ),
            child: Row(children: [
              Expanded(child: _StoreStat(icon: Images.analyticsItems, text: '${store.itemsCount ?? 0} ${isRental ? 'vehicles'.tr.capitalizeFirst : 'items'.tr}')),
              Expanded(child: _StoreStat(icon: Images.analyticsOrder, text: '${store.activeOrdersCount ?? 0} ${isRental ? 'active_trips'.tr : 'active_orders'.tr}')),
            ]),
          ),
        ],
      ]),
    );
  }
}

/// Logo, name and module line — shared by the home card and the "All Stores" sheet.
class StoreTitleWidget extends StatelessWidget {
  final ProviderMyStoreModel store;
  const StoreTitleWidget({super.key, required this.store});

  @override
  Widget build(BuildContext context) {
    return Row(children: [
      ClipRRect(
        borderRadius: BorderRadius.circular(Dimensions.radiusSmall),
        child: CustomImageWidget(image: store.logoFullUrl ?? '', height: 46, width: 46, fit: BoxFit.cover),
      ),
      const SizedBox(width: Dimensions.paddingSizeSmall),

      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Flexible(child: Text(store.name ?? '', maxLines: 1, overflow: TextOverflow.ellipsis, style: robotoMedium.copyWith(fontSize: Dimensions.fontSizeDefault))),

          if(store.verifiedSeller ?? false) ...[
            const SizedBox(width: Dimensions.paddingSizeExtraSmall),
            Image.asset(Images.verifyedBadge, width: Dimensions.fontSizeLarge, height: Dimensions.fontSizeLarge),
          ],

          // Approved stores carry no chip.
          if(store.approvalStatus == 'pending' || store.approvalStatus == 'denied') ...[
            const SizedBox(width: Dimensions.paddingSizeExtraSmall),
            ApprovalStatusChipWidget(status: store.approvalStatus!),
          ],
        ]),
        const SizedBox(height: 2),

        Text(
          (store.moduleName ?? '').toCapitalized(), maxLines: 1, overflow: TextOverflow.ellipsis,
          style: robotoRegular.copyWith(fontSize: Dimensions.fontSizeSmall, color: Theme.of(context).disabledColor),
        ),
      ])),
    ]);
  }
}

class _StoreStat extends StatelessWidget {
  final String icon;
  final String text;
  const _StoreStat({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(children: [
      SvgPicture.asset(icon, height: 20, width: 20),
      const SizedBox(width: Dimensions.paddingSizeExtraSmall),
      Flexible(child: Text(text, maxLines: 1, overflow: TextOverflow.ellipsis, style: robotoMedium.copyWith(fontSize: Dimensions.fontSizeSmall))),
    ]);
  }
}

class _StoreCardShimmer extends StatelessWidget {
  const _StoreCardShimmer();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(Dimensions.paddingSizeDefault),
      decoration: BoxDecoration(color: Theme.of(context).cardColor, borderRadius: BorderRadius.circular(Dimensions.radiusDefault)),
      child: Shimmer(
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(height: 45, width: 45, decoration: BoxDecoration(color: Theme.of(context).shadowColor, borderRadius: BorderRadius.circular(Dimensions.radiusSmall))),
          const SizedBox(width: Dimensions.paddingSizeSmall),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(height: 15, width: 120, color: Theme.of(context).shadowColor),
            const SizedBox(height: Dimensions.paddingSizeExtraSmall),
            Container(height: 12, width: 80, color: Theme.of(context).shadowColor),
          ])),
        ]),
      ),
    );
  }
}

/// A pending store opens with the "under review" sheet on its home.
void openStore(ProviderMyStoreModel store) {
  if(store.id != null) {
    Get.find<AuthController>().switchToStore(
      storeId: store.id!, moduleId: store.moduleId, moduleType: store.moduleType, isPending: store.approvalStatus == 'pending',
    );
  }
}
