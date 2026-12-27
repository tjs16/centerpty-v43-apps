import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:sixam_mart_store/common/widgets/custom_app_bar_widget.dart';
import 'package:sixam_mart_store/common/widgets/custom_button_widget.dart';
import 'package:sixam_mart_store/common/widgets/custom_image_widget.dart';
import 'package:sixam_mart_store/common/widgets/custom_snackbar_widget.dart';
import 'package:sixam_mart_store/features/auth/controllers/auth_controller.dart';
import 'package:sixam_mart_store/features/provider_profile/controllers/store_management_controller.dart';
import 'package:sixam_mart_store/features/provider_profile/domain/models/managed_store_details_model.dart';
import 'package:sixam_mart_store/features/provider_profile/widgets/managed_store_card_widget.dart';
import 'package:sixam_mart_store/features/provider_profile/widgets/provider_shimmer_widgets.dart';
import 'package:sixam_mart_store/util/dimensions.dart';
import 'package:sixam_mart_store/util/images.dart';
import 'package:sixam_mart_store/util/styles.dart';
import 'package:url_launcher/url_launcher_string.dart';

/// One store from Store Management, drawn from `GET business/stores/details?store_id=` (tracker 3.2).
/// The same screen serves the three approval states; only the banner on top changes.
class ProviderStoreDetailsScreen extends StatefulWidget {
  final int storeId;
  const ProviderStoreDetailsScreen({super.key, required this.storeId});

  @override
  State<ProviderStoreDetailsScreen> createState() => _ProviderStoreDetailsScreenState();
}

class _ProviderStoreDetailsScreenState extends State<ProviderStoreDetailsScreen> {

  @override
  void initState() {
    super.initState();
    // After the first frame: the fetch notifies at once, and Store Management's list underneath
    // listens to the same controller, which must not be marked dirty while this route builds.
    WidgetsBinding.instance.addPostFrameCallback((_) => Get.find<StoreManagementController>().getStoreDetails(widget.storeId));
  }

  @override
  Widget build(BuildContext context) {
    return GetBuilder<StoreManagementController>(builder: (controller) {
      final ManagedStoreDetailsModel? store = controller.storeDetails?.id == widget.storeId ? controller.storeDetails : null;

      return Scaffold(
        backgroundColor: Theme.of(context).cardColor,
        appBar: CustomAppBarWidget(
          title: 'store_details'.tr,
          menuWidget: store == null ? null : Padding(
            padding: const EdgeInsets.only(right: Dimensions.paddingSizeDefault),
            child: StoreActionMenuWidget(
              store: store,
              type: store.approvalStatus == 'approved' ? StoreManagementController.approved : StoreManagementController.requested,
              // Pops this page itself: Get.back() would only close the success snackbar shown just before.
              onDeleted: () {
                if(mounted) {
                  Navigator.of(context).pop();
                }
              },
            ),
          ),
        ),
        body: RefreshIndicator(
          onRefresh: () => controller.getStoreDetails(widget.storeId),
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(Dimensions.paddingSizeDefault),
            child: store == null ? const _DetailsShimmer() : _DetailsBody(store: store),
          ),
        ),
      );
    });
  }
}

class _DetailsBody extends StatelessWidget {
  final ManagedStoreDetailsModel store;
  const _DetailsBody({required this.store});

  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      if(store.showsStatusBanner) ...[
        _StatusBanner(store: store),
        const SizedBox(height: Dimensions.paddingSizeLarge),
      ],

      _StoreCard(store: store),
      const SizedBox(height: Dimensions.paddingSizeLarge),

      Text('business_information'.tr, style: robotoMedium.copyWith(fontSize: Dimensions.fontSizeDefault)),
      const SizedBox(height: Dimensions.paddingSizeSmall),
      _GreyBox(child: Column(children: [
        _LabelValueRow(label: 'business_zone'.tr, value: store.zoneName),
        _LabelValueRow(label: 'business_type'.tr, value: store.moduleName != null ? '${store.moduleName} ${'module'.tr}' : null),
        _LabelValueRow(label: 'apx_delivery_time'.tr, value: store.deliveryTime),
        _LabelValueRow(label: 'business_plan'.tr, value: _businessPlan(store)),
      ])),
      const SizedBox(height: Dimensions.paddingSizeLarge),

      Text('business_tin'.tr, style: robotoMedium.copyWith(fontSize: Dimensions.fontSizeDefault)),
      const SizedBox(height: Dimensions.paddingSizeSmall),
      _GreyBox(child: Column(children: [
        _SpacedRow(label: 'tin_number'.tr, value: store.tin),
        _SpacedRow(label: 'expiry_date'.tr, value: _formatDate(store.tinExpireDate)),
        if(store.tinCertificateImageFullUrl != null && store.tinCertificateImageFullUrl!.isNotEmpty) ...[
          const SizedBox(height: Dimensions.paddingSizeSmall),
          _CertificateTile(url: store.tinCertificateImageFullUrl!),
        ],
      ])),
    ]);
  }

  /// "Commission Base (10%)" or "Subscription Base (Standard)", as the design prints it.
  static String? _businessPlan(ManagedStoreDetailsModel store) {
    switch(store.businessModel) {
      case 'commission':
        final double? commission = store.planCommission;
        return commission != null ? '${'commission_base'.tr} (${_trim(commission)}%)' : 'commission_base'.tr;
      case 'subscription':
        final String? package = store.planPackageName;
        return (package != null && package.isNotEmpty) ? '${'subscription_base'.tr} ($package)' : 'subscription_base'.tr;
      default:
        return store.businessPlan;
    }
  }

  static String _trim(double value) => value == value.roundToDouble() ? value.toStringAsFixed(0) : value.toString();

  /// "2030-06-20" → "20 June 2030", as the design prints it.
  static String? _formatDate(String? date) {
    final DateTime? parsed = DateTime.tryParse(date ?? '');
    return parsed != null ? DateFormat('dd MMMM yyyy').format(parsed) : date;
  }
}

/// Pending: we're reviewing it. Denied: the admin's note. Approved (updated within a day): it is live, go manage it.
class _StatusBanner extends StatelessWidget {
  final ManagedStoreDetailsModel store;
  const _StatusBanner({required this.store});

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final Color warm = theme.colorScheme.tertiaryContainer;

    switch(store.approvalStatus) {
      case 'denied':
        return _BannerBox(
          color: theme.colorScheme.error,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('denied_note'.tr, style: robotoBold.copyWith(fontSize: Dimensions.fontSizeSmall)),
            const SizedBox(height: Dimensions.paddingSizeExtraSmall),
            Text(
              (store.rejectionNote != null && store.rejectionNote!.isNotEmpty) ? store.rejectionNote! : 'your_store_request_was_denied'.tr,
              style: robotoRegular.copyWith(fontSize: Dimensions.fontSizeSmall, color: theme.textTheme.bodyLarge?.color?.withValues(alpha: 0.7)),
            ),
          ]),
        );

      case 'approved':
        return _BannerBox(
          color: warm,
          child: Row(children: [
            SvgPicture.asset(Images.createStore, height: 36, width: 36),
            const SizedBox(width: Dimensions.paddingSizeSmall),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('your_store_is_active_now'.tr, style: robotoSemiBold.copyWith(fontSize: Dimensions.fontSizeSmall)),
              const SizedBox(height: 2),
              Text('ensure_setup_is_complete_before_taking_orders'.tr, style: robotoRegular.copyWith(fontSize: Dimensions.fontSizeExtraSmall, color: theme.hintColor)),
            ])),
            const SizedBox(width: Dimensions.paddingSizeSmall),
            CustomButtonWidget(
              buttonText: 'manage_store'.tr, height: 36, takeMinimumWidth: true, fontSize: Dimensions.fontSizeSmall,
              fontWeight: FontWeight.w400,
              padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeDefault),
              onPressed: () => Get.find<AuthController>().switchToStore(storeId: store.id!, moduleId: store.moduleId, moduleType: store.moduleType),
            ),
          ]),
        );

      default:
        return _BannerBox(
          color: warm,
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(Icons.info, size: 20, color: warm),
            const SizedBox(width: Dimensions.paddingSizeSmall),
            Expanded(child: Text(
              'we_are_reviewing_your_store_request'.tr,
              style: robotoRegular.copyWith(fontSize: Dimensions.fontSizeSmall, color: theme.textTheme.bodyLarge?.color?.withValues(alpha: 0.7)),
            )),
          ]),
        );
    }
  }
}

class _BannerBox extends StatelessWidget {
  final Color color;
  final Widget child;
  const _BannerBox({required this.color, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(Dimensions.paddingSizeDefault),
      decoration: BoxDecoration(color: color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(Dimensions.radiusDefault)),
      child: child,
    );
  }
}

/// Cover, the logo resting on it, name / contact / address, then the Items · Orders · Ratings tiles.
class _StoreCard extends StatelessWidget {
  final ManagedStoreDetailsModel store;
  const _StoreCard({required this.store});

  static const double _coverHeight = 110;
  static const double _logoSize = 110;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final TextStyle detailStyle = robotoRegular.copyWith(fontSize: Dimensions.fontSizeSmall, color: theme.hintColor);
    final bool showChip = store.approvalStatus == 'pending' || store.approvalStatus == 'denied';
    final Color chipColor = store.approvalStatus == 'denied' ? theme.colorScheme.error : theme.colorScheme.tertiary;
    final bool isRental = store.moduleType == 'rental';
    final bool isService = store.moduleType == 'service';
    final String itemsTitle = isRental ? 'vehicles'.tr.capitalizeFirst! : isService ? 'services'.tr : 'items'.tr;
    final String ordersTitle = isRental ? 'trips'.tr : isService ? 'bookings'.tr : 'orders'.tr;

    return Container(
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
        boxShadow: [BoxShadow(color: Colors.grey.withValues(alpha: 0.1), spreadRadius: 1, blurRadius: 10, offset: const Offset(0, 1))],
      ),
      child: Column(children: [
        Stack(clipBehavior: Clip.none, children: [
          ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(Dimensions.radiusDefault)),
            child: CustomImageWidget(image: store.coverPhotoFullUrl ?? '', height: _coverHeight, width: double.infinity, fit: BoxFit.cover),
          ),
          Positioned(
            left: Dimensions.paddingSizeLarge, top: _coverHeight - 40,
            child: Container(
              height: _logoSize, width: _logoSize,
              decoration: BoxDecoration(
                color: theme.cardColor,
                borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
                boxShadow: [BoxShadow(color: Colors.grey.withValues(alpha: 0.15), blurRadius: 10, offset: const Offset(0, 2))],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(Dimensions.radiusSmall),
                child: CustomImageWidget(image: store.logoFullUrl ?? '', height: _logoSize, width: _logoSize, fit: BoxFit.cover),
              ),
            ),
          ),
        ]),

        Padding(
          padding: const EdgeInsets.only(left: Dimensions.paddingSizeDefault + _logoSize + Dimensions.paddingSizeDefault, right: Dimensions.paddingSizeSmall, top: Dimensions.paddingSizeSmall),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Flexible(child: Text(store.name ?? '', maxLines: 1, overflow: TextOverflow.ellipsis, style: robotoBold.copyWith(fontSize: Dimensions.fontSizeDefault))),
              if(store.verifiedSeller ?? false) ...[
                const SizedBox(width: Dimensions.paddingSizeExtraSmall),
                Image.asset(Images.verifyedBadge, width: Dimensions.fontSizeLarge, height: Dimensions.fontSizeLarge),
              ],
              if(showChip) ...[
                const SizedBox(width: Dimensions.paddingSizeExtraSmall),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeSmall, vertical: 2),
                  decoration: BoxDecoration(color: chipColor.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(Dimensions.radiusSmall)),
                  child: Text(store.approvalStatus!.tr, style: robotoMedium.copyWith(fontSize: Dimensions.fontSizeExtraSmall, color: chipColor)),
                ),
              ],
            ]),
            const SizedBox(height: Dimensions.paddingSizeExtraSmall),

            Wrap(crossAxisAlignment: WrapCrossAlignment.center, children: [
              if(store.phone != null) Text(store.phone!, style: detailStyle),
              if(store.phone != null && store.email != null) Container(
                height: 12, width: 1, margin: const EdgeInsets.symmetric(horizontal: 2),
                color: theme.disabledColor.withValues(alpha: 0.5),
              ),
              if(store.email != null) Text(store.email!, style: detailStyle),
            ]),
            const SizedBox(height: 2),
            Text(store.address ?? '', maxLines: 2, overflow: TextOverflow.ellipsis, style: detailStyle),
          ]),
        ),
        const SizedBox(height: Dimensions.paddingSizeLarge),

        Padding(
          padding: const EdgeInsets.fromLTRB(Dimensions.paddingSizeDefault, 0, Dimensions.paddingSizeDefault, Dimensions.paddingSizeDefault),
          child: Row(children: [
            Expanded(child: _StatTile(title: itemsTitle, value: '${store.statItems ?? 0}', icon: Icons.volunteer_activism, color: theme.primaryColor)),
            const SizedBox(width: Dimensions.paddingSizeSmall),
            Expanded(child: _StatTile(title: ordersTitle, value: '${store.statOrders ?? 0}', icon: Icons.shopping_bag, color: theme.colorScheme.tertiary)),
            const SizedBox(width: Dimensions.paddingSizeSmall),
            Expanded(child: _StatTile(
              title: 'ratings'.tr, value: _rating(store.statRating), suffix: '(${store.statRatingCount ?? 0})',
              icon: Icons.stars, color: theme.colorScheme.tertiaryContainer,
            )),
          ]),
        ),
      ]),
    );
  }

  static String _rating(double? rating) {
    final double value = rating ?? 0;
    return value == value.roundToDouble() ? value.toStringAsFixed(0) : value.toStringAsFixed(1);
  }
}

class _StatTile extends StatelessWidget {
  final String title;
  final String value;
  final String? suffix;
  final IconData icon;
  final Color color;
  const _StatTile({required this.title, required this.value, this.suffix, required this.icon, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(Dimensions.paddingSizeSmall),
      decoration: BoxDecoration(
        color: Theme.of(context).disabledColor.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: robotoRegular.copyWith(fontSize: Dimensions.fontSizeSmall))),
          Container(
            height: 24, width: 24,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            child: Icon(icon, size: 14, color: Theme.of(context).cardColor),
          ),
        ]),
        const SizedBox(height: Dimensions.paddingSizeSmall),
        FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Text(value, style: robotoBold.copyWith(fontSize: Dimensions.fontSizeExtraLarge, color: color)),
          if(suffix != null) ...[
            const SizedBox(width: Dimensions.paddingSizeExtraSmall),
            Padding(
              padding: const EdgeInsets.only(bottom: 2),
              child: Text(suffix!, style: robotoRegular.copyWith(fontSize: Dimensions.fontSizeSmall, color: Theme.of(context).hintColor)),
            ),
          ],
        ])),
      ]),
    );
  }
}

class _GreyBox extends StatelessWidget {
  final Widget child;
  const _GreyBox({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeLarge, vertical: Dimensions.paddingSizeDefault),
      decoration: BoxDecoration(
        color: Theme.of(context).disabledColor.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
      ),
      child: child,
    );
  }
}

/// "Label  :  value", the Business Information layout.
class _LabelValueRow extends StatelessWidget {
  final String label;
  final String? value;
  const _LabelValueRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: Dimensions.paddingSizeExtraSmall),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        SizedBox(width: 130, child: Text(label, style: robotoRegular.copyWith(color: Theme.of(context).hintColor, fontSize: Dimensions.fontSizeSmall))),
        Text(':  ', style: robotoRegular.copyWith(color: Theme.of(context).hintColor)),
        Expanded(child: Text((value == null || value!.isEmpty) ? '-' : value!, style: robotoRegular.copyWith(color: Theme.of(context).hintColor, fontSize: Dimensions.fontSizeSmall))),
      ]),
    );
  }
}

/// Label on the left, value on the right, the Business TIN layout.
class _SpacedRow extends StatelessWidget {
  final String label;
  final String? value;
  const _SpacedRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: Dimensions.paddingSizeExtraSmall),
      // The value takes what the label leaves and wraps, so a long TIN cannot push past the edge.
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label, style: robotoRegular.copyWith(color: Theme.of(context).hintColor, fontSize: Dimensions.fontSizeSmall)),
        const SizedBox(width: Dimensions.paddingSizeDefault),
        Expanded(child: Text(
          (value == null || value!.isEmpty) ? '-' : value!,
          textAlign: TextAlign.end,
          style: robotoRegular.copyWith(color: Theme.of(context).hintColor, fontSize: Dimensions.fontSizeSmall),
        )),
      ]),
    );
  }
}

/// The TIN certificate; the download button opens the file outside the app.
class _CertificateTile extends StatelessWidget {
  final String url;
  const _CertificateTile({required this.url});

  @override
  Widget build(BuildContext context) {
    final String fileName = Uri.tryParse(url)?.pathSegments.lastOrNull ?? url.split('/').last;
    final bool isPdf = fileName.toLowerCase().endsWith('.pdf');

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeDefault, vertical: Dimensions.paddingSizeSmall),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
        border: Border.all(color: Theme.of(context).disabledColor.withValues(alpha: 0.2)),
      ),
      child: Row(children: [
        Icon(isPdf ? Icons.picture_as_pdf : Icons.insert_drive_file, size: 30, color: Theme.of(context).colorScheme.error),
        const SizedBox(width: Dimensions.paddingSizeSmall),
        Expanded(child: Text(fileName, maxLines: 1, overflow: TextOverflow.ellipsis, style: robotoRegular)),
        InkWell(
          onTap: () async {
            if(!await launchUrlString(url, mode: LaunchMode.externalApplication)) {
              showCustomSnackBar('unable_to_open_file'.tr);
            }
          },
          customBorder: const CircleBorder(),
          child: Container(
            height: 30, width: 30,
            decoration: BoxDecoration(color: Theme.of(context).disabledColor.withValues(alpha: 0.6), shape: BoxShape.circle),
            child: Icon(Icons.download, size: 18, color: Theme.of(context).cardColor),
          ),
        ),
      ]),
    );
  }
}

class _DetailsShimmer extends StatelessWidget {
  const _DetailsShimmer();

  @override
  Widget build(BuildContext context) {
    return const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      ShimmerBox(height: 70, width: double.infinity, radius: Dimensions.radiusDefault),
      SizedBox(height: Dimensions.paddingSizeDefault),
      ShimmerBox(height: 300, width: double.infinity, radius: Dimensions.radiusDefault),
      SizedBox(height: Dimensions.paddingSizeLarge),
      ShimmerBox(height: 18, width: 170),
      SizedBox(height: Dimensions.paddingSizeSmall),
      ShimmerBox(height: 150, width: double.infinity, radius: Dimensions.radiusDefault),
      SizedBox(height: Dimensions.paddingSizeLarge),
      ShimmerBox(height: 18, width: 120),
      SizedBox(height: Dimensions.paddingSizeSmall),
      ShimmerBox(height: 140, width: double.infinity, radius: Dimensions.radiusDefault),
    ]);
  }
}
