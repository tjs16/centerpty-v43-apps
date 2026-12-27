import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shimmer_animation/shimmer_animation.dart';
import 'package:sixam_mart_store/common/widgets/custom_popup_menu_button.dart';
import 'package:sixam_mart_store/features/business_analytics/controllers/business_analytics_controller.dart';
import 'package:sixam_mart_store/features/business_analytics/domain/models/business_overview_model.dart';
import 'package:sixam_mart_store/helper/price_converter_helper.dart';
import 'package:sixam_mart_store/util/dimensions.dart';
import 'package:sixam_mart_store/util/styles.dart';
import 'package:syncfusion_flutter_charts/charts.dart';

/// Earnings across every store, drawn from `GET business/earning-chart?period=`.
class BusinessGrossSalesWidget extends StatelessWidget {
  const BusinessGrossSalesWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return GetBuilder<BusinessAnalyticsController>(builder: (analyticsController) {
      final BusinessEarningChartModel? chart = analyticsController.earningChart;
      if(chart != null && chart.labels.isEmpty) {
        return const SizedBox();
      }
      final List<String> periods = BusinessAnalyticsController.periods;
      final Color primaryColor = Theme.of(context).primaryColor;
      final Color commissionColor = Theme.of(context).colorScheme.tertiaryContainer;

      return Padding(
        padding: const EdgeInsets.only(bottom: Dimensions.paddingSizeExtraLarge),
        child: Column(children: [
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Text('gross_sales'.tr, style: robotoMedium.copyWith(fontSize: Dimensions.fontSizeLarge)),

            CustomPopupMenuButton(
              items: [for(int i = 0; i < periods.length; i++) MenuItem(periods[i].tr, null, i, primaryColor)],
              onSelected: (int value) => analyticsController.getEarningChart(period: periods[value]),
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(Dimensions.radiusSmall),
                  color: Theme.of(context).cardColor,
                  border: Border.all(color: Theme.of(context).disabledColor.withValues(alpha: 0.3)),
                ),
                padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeSmall, vertical: Dimensions.paddingSizeExtraSmall),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Text(analyticsController.chartPeriod.tr, style: robotoRegular.copyWith(fontSize: Dimensions.fontSizeSmall)),
                  const SizedBox(width: Dimensions.paddingSizeExtraSmall),
                  Icon(Icons.keyboard_arrow_down_rounded, size: 18, color: Theme.of(context).disabledColor),
                ]),
              ),
            ),
          ]),
          const SizedBox(height: Dimensions.paddingSizeSmall),

          // The period's totals; the chart below shows how they build up. An older reply has no commission.
          if(chart != null) ...[
            Row(children: [
              Expanded(child: _SummaryTile(color: primaryColor, title: 'gross_earning'.tr, value: chart.total ?? 0, valueColor: primaryColor)),
              if(chart.commissionValues.isNotEmpty) ...[
                const SizedBox(width: Dimensions.paddingSizeSmall),
                Expanded(child: _SummaryTile(color: commissionColor, title: 'commission_given'.tr, value: chart.commissionTotal ?? 0, valueColor: Theme.of(context).textTheme.bodyLarge!.color!)),
              ],
            ]),
            const SizedBox(height: Dimensions.paddingSizeDefault),
          ],

          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            _LegendItem(color: primaryColor, title: 'earnings'.tr),
            // An older reply has no commission series, so it has no legend entry either.
            if(chart == null || chart.commissionValues.isNotEmpty) ...[
              const SizedBox(width: Dimensions.paddingSizeLarge),
              _LegendItem(color: commissionColor, title: 'commission_given'.tr),
            ],
          ]),
          const SizedBox(height: Dimensions.paddingSizeDefault),

          SizedBox(
            height: 214,
            child: chart == null ? Shimmer(
              child: Container(decoration: BoxDecoration(color: Theme.of(context).shadowColor, borderRadius: BorderRadius.circular(Dimensions.radiusDefault))),
            ) : _chart(context, chart, primaryColor, commissionColor),
          ),
        ]),
      );
    });
  }

  Widget _chart(BuildContext context, BusinessEarningChartModel chart, Color primaryColor, Color commissionColor) {
    final Color hintColor = Theme.of(context).hintColor;
    final MajorGridLines gridLines = MajorGridLines(width: 1, color: Theme.of(context).disabledColor.withValues(alpha: 0.3), dashArray: const <double>[4, 4]);
    final bool hasCommission = chart.commissionValues.isNotEmpty;
    // A malformed reply must not push a series past the end of its values.
    int count = chart.labels.length < chart.values.length ? chart.labels.length : chart.values.length;
    if(hasCommission && chart.commissionValues.length < count) {
      count = chart.commissionValues.length;
    }

    return SfCartesianChart(
      margin: EdgeInsets.zero,
      plotAreaBorderWidth: 0,
      primaryXAxis: CategoryAxis(
        labelStyle: robotoMedium.copyWith(fontSize: Dimensions.fontSizeExtraSmall, color: hintColor),
        majorGridLines: const MajorGridLines(width: 0),
        majorTickLines: const MajorTickLines(size: 0),
        axisLine: AxisLine(color: hintColor.withValues(alpha: 0.5)),
      ),
      primaryYAxis: NumericAxis(
        minimum: 0,
        labelStyle: robotoMedium.copyWith(fontSize: Dimensions.fontSizeSmall),
        majorGridLines: gridLines,
        majorTickLines: const MajorTickLines(size: 0),
        axisLine: const AxisLine(width: 0),
        axisLabelFormatter: (AxisLabelRenderDetails details) => ChartAxisLabel(_compact(details.value), details.textStyle),
      ),
      tooltipBehavior: TooltipBehavior(
        enable: true,
        activationMode: ActivationMode.singleTap,
        builder: (dynamic data, dynamic point, dynamic series, int pointIndex, int seriesIndex) {
          final int index = data as int;
          return Container(
            padding: const EdgeInsets.all(Dimensions.paddingSizeSmall),
            decoration: BoxDecoration(
              color: Theme.of(context).cardColor,
              borderRadius: BorderRadius.circular(Dimensions.radiusSmall),
              boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.12), blurRadius: 8)],
            ),
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(chart.labels[index], style: robotoMedium.copyWith(fontSize: Dimensions.fontSizeExtraSmall)),
              const SizedBox(height: Dimensions.paddingSizeExtraSmall),
              _TooltipLine(color: primaryColor, title: 'earnings'.tr, value: PriceConverterHelper.convertPrice(chart.values[index])),
              if(hasCommission) _TooltipLine(color: commissionColor, title: 'commission_given'.tr, value: PriceConverterHelper.convertPrice(chart.commissionValues[index])),
            ]),
          );
        },
      ),
      // The commission is drawn first so the earnings line stays on top of it.
      series: <CartesianSeries<int, String>>[
        if(hasCommission) _series(chart, count, chart.commissionValues, commissionColor),
        _series(chart, count, chart.values, primaryColor),
      ],
    );
  }

  SplineAreaSeries<int, String> _series(BusinessEarningChartModel chart, int count, List<double> values, Color color) {
    return SplineAreaSeries<int, String>(
      dataSource: List<int>.generate(count, (index) => index),
      xValueMapper: (index, _) => chart.labels[index],
      yValueMapper: (index, _) => values[index],
      splineType: SplineType.monotonic,
      borderColor: color,
      borderWidth: 2,
      gradient: LinearGradient(
        begin: Alignment.topCenter, end: Alignment.bottomCenter,
        colors: [color.withValues(alpha: 0.4), color.withValues(alpha: 0)],
      ),
    );
  }

  /// The axis reads 0, 05k, 10k … so the labels keep an even width.
  static String _compact(num value) {
    if(value >= 1000000) return '${_trim(value / 1000000)}m';
    if(value >= 1000) {
      final String thousands = _trim(value / 1000);
      return '${thousands.length == 1 ? '0$thousands' : thousands}k';
    }
    return _trim(value.toDouble());
  }

  static String _trim(double value) => value == value.roundToDouble() ? value.toInt().toString() : value.toStringAsFixed(1);
}

/// A period total: an accent strip, a dot and title, and the amount.
class _SummaryTile extends StatelessWidget {
  final Color color;
  final String title;
  final double value;
  final Color valueColor;
  const _SummaryTile({required this.color, required this.title, required this.value, required this.valueColor});

  @override
  Widget build(BuildContext context) {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: Theme.of(context).disabledColor.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
      ),
      // A strip, not a left Border: Flutter can't round a border whose sides differ.
      child: IntrinsicHeight(child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Container(width: 3, color: color),
        Expanded(child: Padding(
          padding: const EdgeInsets.all(Dimensions.paddingSizeSmall),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Container(height: 10, width: 10, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
              const SizedBox(width: Dimensions.paddingSizeExtraSmall),
              Expanded(child: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: robotoRegular.copyWith(fontSize: Dimensions.fontSizeSmall, color: Theme.of(context).hintColor))),
            ]),
            const SizedBox(height: Dimensions.paddingSizeExtraSmall),
            Text(
              PriceConverterHelper.convertPrice(value),
              maxLines: 1, overflow: TextOverflow.ellipsis,
              style: robotoBold.copyWith(fontSize: Dimensions.fontSizeLarge, color: valueColor), textDirection: TextDirection.ltr,
            ),
          ]),
        )),
      ])),
    );
  }
}

class _LegendItem extends StatelessWidget {
  final Color color;
  final String title;
  const _LegendItem({required this.color, required this.title});

  @override
  Widget build(BuildContext context) {
    return Row(mainAxisSize: MainAxisSize.min, children: [
      Container(height: 13, width: 13, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
      const SizedBox(width: Dimensions.paddingSizeExtraSmall),
      Text(title, style: robotoRegular.copyWith(fontSize: Dimensions.fontSizeSmall, color: Theme.of(context).hintColor)),
    ]);
  }
}

class _TooltipLine extends StatelessWidget {
  final Color color;
  final String title;
  final String value;
  const _TooltipLine({required this.color, required this.title, required this.value});

  @override
  Widget build(BuildContext context) {
    return Row(mainAxisSize: MainAxisSize.min, children: [
      Container(height: 8, width: 8, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
      const SizedBox(width: Dimensions.paddingSizeExtraSmall),
      Text('$title : $value', style: robotoRegular.copyWith(fontSize: Dimensions.fontSizeExtraSmall)),
    ]);
  }
}
