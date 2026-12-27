import 'package:sixam_mart_store/common/widgets/custom_bottom_sheet_widget.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:sixam_mart_store/common/widgets/confirmation_bottom_sheet_widget.dart';
import 'package:sixam_mart_store/common/widgets/custom_card.dart';
import 'package:sixam_mart_store/common/widgets/custom_image_widget.dart';
import 'package:sixam_mart_store/features/provider_profile/controllers/store_management_controller.dart';
import 'package:sixam_mart_store/features/provider_profile/domain/models/managed_store_model.dart';
import 'package:sixam_mart_store/helper/route_helper.dart';
import 'package:sixam_mart_store/util/dimensions.dart';
import 'package:sixam_mart_store/util/images.dart';
import 'package:sixam_mart_store/util/styles.dart';

class ManagedStoreCardWidget extends StatelessWidget {
  final ManagedStoreModel store;
  final String type;
  const ManagedStoreCardWidget({super.key, required this.store, required this.type});

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    return InkWell(
      onTap: store.id == null ? null : () => Get.toNamed(RouteHelper.getProviderStoreDetailsRoute(store.id!)),
      borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
      child: CustomCard(
        padding: const EdgeInsets.all(Dimensions.paddingSizeDefault),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              height: 80,
              width: 80,
              padding: const EdgeInsets.all(Dimensions.paddingSizeExtraSmall),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
                border: Border.all(color: theme.disabledColor.withValues(alpha: 0.2)),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(Dimensions.radiusSmall),
                child: CustomImageWidget(image: store.logoFullUrl ?? '', height: 70, width: 70, fit: BoxFit.cover),
              ),
            ),
            const SizedBox(width: Dimensions.paddingSizeDefault),

            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.only(top: Dimensions.paddingSizeExtraSmall),
                          child: Row(
                            children: [
                              Flexible(
                                child: Text(
                                  store.name ?? '',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: robotoMedium.copyWith(fontSize: Dimensions.fontSizeSmall),
                                ),
                              ),

                              if (store.verifiedSeller ?? false) ...[
                                const SizedBox(width: Dimensions.paddingSizeExtraSmall),
                                Image.asset(Images.verifyedBadge, width: Dimensions.fontSizeLarge, height: Dimensions.fontSizeLarge),
                              ],

                              // `approval_status` is the Pending / Denied chip; approved stores carry none.
                              if (store.approvalStatus == 'pending' || store.approvalStatus == 'denied') ...[
                                const SizedBox(width: Dimensions.paddingSizeExtraSmall),
                                ApprovalStatusChipWidget(status: store.approvalStatus!),
                              ],
                            ],
                          ),
                        ),
                      ),
                      StoreActionMenuWidget(store: store, type: type),
                    ],
                  ),

                  Row(
                    children: [
                      Icon(Icons.location_on_outlined, size: 16, color: theme.hintColor),
                      const SizedBox(width: Dimensions.paddingSizeExtraSmall),
                      Expanded(
                        child: Text(
                          store.address ?? '',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: robotoRegular.copyWith(fontSize: Dimensions.fontSizeSmall, color: theme.hintColor),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: Dimensions.paddingSizeSmall),

                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      if (store.moduleName != null && store.moduleName!.isNotEmpty)
                        Flexible(
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeSmall, vertical: 3),
                            decoration: BoxDecoration(color: theme.disabledColor.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(Dimensions.radiusSmall)),
                            child: Text(
                              store.moduleName!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: robotoMedium.copyWith(fontSize: Dimensions.fontSizeSmall, color: theme.textTheme.bodyLarge!.color?.withValues(alpha: 0.7)),
                            ),
                          ),
                        ),
                      const SizedBox(width: Dimensions.paddingSizeSmall),

                      Text(
                        '${store.moduleType == 'rental' ? 'vehicles'.tr.capitalizeFirst : 'items'.tr} : ${store.itemsCount ?? 0}',
                        style: robotoMedium.copyWith(fontSize: Dimensions.fontSizeSmall, color: theme.textTheme.bodyLarge!.color?.withValues(alpha: 0.7)),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class ApprovalStatusChipWidget extends StatelessWidget {
  final String status;
  const ApprovalStatusChipWidget({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    final Color color = status == 'denied' ? Theme.of(context).colorScheme.error : Theme.of(context).colorScheme.tertiary;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeExtraSmall + 2, vertical: 2),
      decoration: BoxDecoration(color: color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(Dimensions.radiusSmall)),
      child: Text(
        status.tr,
        style: robotoMedium.copyWith(fontSize: Dimensions.fontSizeExtraSmall, color: color),
      ),
    );
  }
}

class StoreActionMenuWidget extends StatelessWidget {
  final ManagedStoreModel store;
  final String type;
  /// Called once the store is gone, e.g. to leave its details screen.
  final VoidCallback? onDeleted;
  const StoreActionMenuWidget({super.key, required this.store, required this.type, this.onDeleted});

  static const int _status = 0;
  static const int _edit = 1;
  static const int _delete = 2;

  void _confirmStatusChange(StoreManagementController controller) {
    final bool isActive = store.active ?? false;
    final bool isRestaurant = store.moduleType == 'food';

    if(isActive && (store.activeOrdersCount ?? 0) > 0) {
      showCustomBottomSheet(child: ConfirmationBottomSheetWidget(
        icon: Images.warning,
        isOnNoPressedShow: false,
        onYesButtonText: 'ok'.tr,
        description: 'you_can_not_close_the_store_because_you_already_have_running_orders'.tr,
        onYesPressed: () => Get.back(),
      ));
      return;
    }

    showCustomBottomSheet(child: ConfirmationBottomSheetWidget(
      icon: Images.warning,
      description: isActive
          ? (isRestaurant ? 'are_you_sure_to_close_restaurant' : 'are_you_sure_to_close_store').tr
          : (isRestaurant ? 'are_you_sure_to_open_restaurant' : 'are_you_sure_to_open_store').tr,
      onYesPressed: () {
        Get.back();
        controller.toggleStoreActive(store);
      },
    ));
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final StoreManagementController controller = Get.find<StoreManagementController>();
    final bool canToggle = store.canToggleActive ?? false;

    return PopupMenuButton<int>(
      enabled: !controller.isBusy(store.id),
      padding: EdgeInsets.zero,
      position: PopupMenuPosition.under,
      color: theme.cardColor,
      surfaceTintColor: theme.cardColor,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Dimensions.radiusDefault)),
      onSelected: (int value) {
        switch (value) {
          case _status:
            _confirmStatusChange(controller);
          case _edit:
            Get.toNamed(RouteHelper.getRestaurantRegistrationRoute(storeId: store.id));
          case _delete:
            showCustomBottomSheet(child: ConfirmationBottomSheetWidget(
                icon: Images.warning,
                description: 'are_you_sure_want_to_delete_this_store'.tr,
                onYesPressed: () {
                  Get.back();
                  controller.deleteStore(store, type).then((isSuccess) {
                    if(isSuccess) {
                      onDeleted?.call();
                    }
                  });
                },
              ),
            );
        }
      },
      itemBuilder: (context) => [
        // A store under review cannot be opened or closed, so the row is shown but disabled.
        PopupMenuItem<int>(
          value: _status,
          enabled: canToggle,
          child: Row(
            children: [
              Expanded(
                child: Text('status'.tr, style: robotoRegular.copyWith(color: theme.textTheme.bodyLarge!.color)),
              ),
              IgnorePointer(
                child: Transform.scale(
                  scale: 0.8,
                  child: Switch(value: store.active ?? false, activeTrackColor: theme.primaryColor, onChanged: canToggle ? (_) {} : null),
                ),
              ),
            ],
          ),
        ),
        const PopupMenuDivider(height: 1),
        PopupMenuItem<int>(
          value: _edit,
          child: Row(
            children: [
              Expanded(child: Text('edit'.tr, style: robotoRegular)),
              Icon(Icons.edit, size: 20, color: theme.colorScheme.tertiary),
            ],
          ),
        ),
        const PopupMenuDivider(height: 1),
        PopupMenuItem<int>(
          value: _delete,
          child: Row(
            children: [
              Expanded(child: Text('delete'.tr, style: robotoRegular)),
              Icon(Icons.delete_outline, size: 20, color: theme.colorScheme.error),
            ],
          ),
        ),
      ],
      child: Container(
        height: 32,
        width: 32,
        decoration: BoxDecoration(color: theme.disabledColor.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(Dimensions.radiusSmall)),
        child: controller.isBusy(store.id)
            ? const Padding(padding: EdgeInsets.all(8), child: CircularProgressIndicator(strokeWidth: 2))
            : Icon(Icons.more_vert, size: 20, color: theme.textTheme.bodyLarge!.color),
      ),
    );
  }
}
