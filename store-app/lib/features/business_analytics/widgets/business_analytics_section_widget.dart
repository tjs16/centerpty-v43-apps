import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:get/get.dart';
import 'package:shimmer_animation/shimmer_animation.dart';
import 'package:sixam_mart_store/common/widgets/custom_popup_menu_button.dart';
import 'package:sixam_mart_store/features/business_analytics/controllers/business_analytics_controller.dart';
import 'package:sixam_mart_store/helper/price_converter_helper.dart';
import 'package:sixam_mart_store/util/dimensions.dart';
import 'package:sixam_mart_store/util/images.dart';
import 'package:sixam_mart_store/util/styles.dart';

/// Business-level analytics, drawn from `GET business/analytics?period=`.
class BusinessAnalyticsSectionWidget extends StatelessWidget {
  const BusinessAnalyticsSectionWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return GetBuilder<BusinessAnalyticsController>(builder: (analyticsController) {
      final List<String> periods = BusinessAnalyticsController.periods;
      final List<MenuItem> items = [
        for(int i = 0; i < periods.length; i++) MenuItem(periods[i].tr, null, i, Theme.of(context).primaryColor),
      ];
      final analytics = analyticsController.businessAnalytics;
      final ColorScheme colors = Theme.of(context).colorScheme;

      return Column(children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text('business_analytics'.tr, style: robotoMedium.copyWith(fontSize: Dimensions.fontSizeLarge)),

          CustomPopupMenuButton(
            items: items,
            onSelected: (int value) => analyticsController.getBusinessAnalytics(period: periods[value]),
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(Dimensions.radiusSmall),
                color: Theme.of(context).cardColor,
                border: Border.all(color: Theme.of(context).disabledColor.withValues(alpha: 0.3)),
              ),
              padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeSmall, vertical: Dimensions.paddingSizeExtraSmall),
              child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                Text(analyticsController.period.tr, style: robotoRegular.copyWith(fontSize: Dimensions.fontSizeSmall)),
                const SizedBox(width: Dimensions.paddingSizeExtraSmall),
                Icon(Icons.keyboard_arrow_down_rounded, size: 18, color: Theme.of(context).disabledColor),
              ]),
            ),
          ),
        ]),
        const SizedBox(height: Dimensions.paddingSizeDefault),

        Row(children: [
          Expanded(child: _AnalyticsCard(
            icon: Images.totalStore, title: 'total_store'.tr, color: colors.primary,
            value: analytics?.totalStores.toString(), isLoading: analytics == null,
          )),
          const SizedBox(width: Dimensions.paddingSizeDefault),
          Expanded(child: _AnalyticsCard(
            icon: Images.totalItems, title: 'total_items'.tr, color: colors.error,
            value: analytics?.allItems.toString(), isLoading: analytics == null,
          )),
        ]),
        const SizedBox(height: Dimensions.paddingSizeDefault),

        Row(children: [
          Expanded(child: _AnalyticsCard(
            icon: Images.totalOrder, title: 'total_order'.tr, color: colors.tertiary,
            value: analytics?.totalOrders.toString(), isLoading: analytics == null,
          )),
          const SizedBox(width: Dimensions.paddingSizeDefault),
          Expanded(child: _AnalyticsCard(
            icon: Images.totalEarnings, title: 'total_earning'.tr, color: colors.tertiaryContainer,
            value: analytics != null ? PriceConverterHelper.convertPrice(analytics.totalEarning) : null, isLoading: analytics == null,
          )),
        ]),
      ]);
    });
  }
}

class _AnalyticsCard extends StatelessWidget {
  final String icon;
  final String title;
  final String? value;
  final Color color;
  final bool isLoading;
  const _AnalyticsCard({required this.icon, required this.title, required this.value, required this.color, required this.isLoading});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeDefault, vertical: Dimensions.paddingSizeLarge),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(Dimensions.radiusMedium),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Row(children: [
        SvgPicture.asset(icon, height: 40, width: 40),
        const SizedBox(width: Dimensions.paddingSizeSmall),

        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(
            title, maxLines: 1, overflow: TextOverflow.ellipsis,
            style: robotoRegular.copyWith(fontSize: Dimensions.fontSizeSmall, color: Theme.of(context).textTheme.bodyLarge!.color?.withValues(alpha: 0.7)),
          ),
          const SizedBox(height: Dimensions.paddingSizeExtraSmall),

          isLoading ? Shimmer(
            child: Container(
              height: 20, width: 50,
              decoration: BoxDecoration(color: Theme.of(context).shadowColor, borderRadius: BorderRadius.circular(Dimensions.radiusSmall)),
            ),
          ) : FittedBox(
            fit: BoxFit.scaleDown, alignment: Alignment.centerLeft,
            child: Text(value ?? '0', style: robotoBold.copyWith(fontSize: Dimensions.fontSizeDefault)),
          ),
        ])),
      ]),
    );
  }
}
