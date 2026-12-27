import 'package:dotted_border/dotted_border.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:sixam_mart_store/common/widgets/repeat_order_badge_widget.dart';
import 'package:sixam_mart_store/common/widgets/custom_button_widget.dart';
import 'package:sixam_mart_store/features/order/domain/models/order_model.dart';
import 'package:sixam_mart_store/features/order/domain/models/repeat_log_model.dart';
import 'package:sixam_mart_store/features/order/helper/repeat_order_helper.dart';
import 'package:sixam_mart_store/features/order/widgets/pharmacy_section_card_widget.dart';
import 'package:sixam_mart_store/helper/price_converter_helper.dart';
import 'package:sixam_mart_store/util/dimensions.dart';
import 'package:sixam_mart_store/util/styles.dart';

/// Chip colour of a repeat-series order, by its activity-log group.
Color pharmacyRepeatGroupColor(BuildContext context, String? group) {
  switch(group) {
    case 'ongoing': return Theme.of(context).colorScheme.tertiaryContainer;
    case 'completed': return Theme.of(context).primaryColor;
    case 'canceled': return Theme.of(context).colorScheme.error;
    default: return Theme.of(context).colorScheme.tertiary;
  }
}

/// Colour of an order status line ("Order is …") on pharmacy order screens: pending blue, failed/canceled red, rest green.
Color pharmacyOrderStatusColor(BuildContext context, String? status) {
  switch(status) {
    case 'pending': return Theme.of(context).colorScheme.tertiary;
    case 'canceled': case 'failed': case 'refunded': case 'refund_requested': case 'refund_request_canceled':
      return Theme.of(context).colorScheme.error;
    default: return Theme.of(context).primaryColor;
  }
}

class PharmacyRepeatStatusChipWidget extends StatelessWidget {
  final String text;
  final Color color;
  const PharmacyRepeatStatusChipWidget({super.key, required this.text, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(color: color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(3)),
      child: Text(text, style: robotoRegular.copyWith(fontSize: Dimensions.fontSizeExtraSmall, color: color)),
    );
  }
}

/// "Order # {id}" with the repeat badge, and the "Invoice" button when [onInvoiceTap] is given.
class PharmacyRepeatHeaderWidget extends StatelessWidget {
  final OrderModel order;
  final VoidCallback? onInvoiceTap;
  const PharmacyRepeatHeaderWidget({super.key, required this.order, this.onInvoiceTap});

  @override
  Widget build(BuildContext context) {
    final bool isChild = order.parentOrderId != null;
    return PharmacySectionCardWidget(
      padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeDefault, vertical: 16),
      children: [
        Row(children: [
          Flexible(child: Row(
            children: [
              Text(
                '${'order'.tr} # ${isChild ? (order.displayId ?? order.id) : order.id}',
                maxLines: 1, overflow: TextOverflow.ellipsis,
                style: robotoMedium.copyWith(fontSize: Dimensions.fontSizeDefault, color: Theme.of(context).textTheme.bodyLarge!.color),
              ),
              const SizedBox(width: Dimensions.paddingSizeExtraSmall),
              const RepeatOrderBadgeWidget(),
              const Spacer(),
            ],
          )),
          if(onInvoiceTap != null) CustomButtonWidget(
            buttonText: 'invoice'.tr, onPressed: onInvoiceTap, takeMinimumWidth: true, height: 30,
            radius: Dimensions.radiusSmall, fontSize: Dimensions.fontSizeExtraSmall, fontWeight: FontWeight.w400,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          ),
        ]),
      ],
    );
  }
}

/// The next unfinished order of the series. Not shown when `next_upcoming` is null.
class PharmacyNextUpcomingWidget extends StatelessWidget {
  final RepeatLogOrderModel next;
  final VoidCallback onViewDetails;
  const PharmacyNextUpcomingWidget({super.key, required this.next, required this.onViewDetails});

  @override
  Widget build(BuildContext context) {
    final Color? textColor = Theme.of(context).textTheme.bodyLarge!.color;
    final TextStyle labelStyle = robotoRegular.copyWith(fontSize: 11, color: Theme.of(context).hintColor);
    final bool hasDate = RepeatOrderHelper.parseDate(next.scheduleAt) != null;
    final bool isPaid = next.paymentStatus == 'paid';

    return PharmacySectionCardWidget(children: [
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('${'next_upcoming'.tr} # ${next.displayId ?? next.id}', style: robotoSemiBold.copyWith(fontSize: Dimensions.fontSizeDefault, color: textColor)),
          const SizedBox(height: 4),
          PharmacyRepeatStatusChipWidget(text: (next.orderStatus ?? '').tr, color: pharmacyRepeatGroupColor(context, next.group)),
        ])),
        InkWell(
          onTap: onViewDetails,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            child: Text('view_details'.tr, style: robotoMedium.copyWith(fontSize: Dimensions.fontSizeSmall, color: Theme.of(context).primaryColor)),
          ),
        ),
      ]),
      const PharmacyDividerWidget(),

      Row(children: [
        if(hasDate) DottedBorder(
          options: RoundedRectDottedBorderOptions(
            color: Theme.of(context).hintColor.withValues(alpha: 0.2),
            strokeWidth: 1,
            dashPattern: const [4, 3],
            padding: EdgeInsets.zero,
            radius: const Radius.circular(Dimensions.radiusSmall),
          ),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 18),
            decoration: BoxDecoration(
              color: Theme.of(context).hintColor.withValues(alpha: 0.06),
              borderRadius: BorderRadius.circular(Dimensions.radiusSmall),
            ),
            child: Column(children: [
              Text(RepeatOrderHelper.dayDate(next.scheduleAt!), style: robotoRegular.copyWith(fontSize: Dimensions.fontSizeSmall, color: Theme.of(context).hintColor)),
              const SizedBox(height: 12),
              Text(RepeatOrderHelper.time([next.scheduleAt!]), style: robotoRegular.copyWith(fontSize: Dimensions.fontSizeSmall, color: Theme.of(context).hintColor)),
            ]),
          ),
        ),
        const Spacer(),

        Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Row(mainAxisSize: MainAxisSize.min, children: [
            Text('order_amount'.tr, style: labelStyle),
            const SizedBox(width: 8),
            Text(PriceConverterHelper.convertPrice(next.orderAmount), style: robotoBold.copyWith(fontSize: Dimensions.fontSizeSmall, color: textColor)),
          ]),
          const SizedBox(height: 16),
          Row(mainAxisSize: MainAxisSize.min, children: [
            Text('${'payment_status'.tr}:', style: labelStyle),
            const SizedBox(width: 8),
            Text((next.paymentStatus ?? '').tr, style: robotoBold.copyWith(
              fontSize: Dimensions.fontSizeSmall, color: isPaid ? Theme.of(context).primaryColor : Theme.of(context).colorScheme.error,
            )),
          ]),
        ]),
      ]),
    ]);
  }
}

/// "All Order Summary" of a repeat parent, in its weekly, monthly or custom variant.
class PharmacyAllOrderSummaryWidget extends StatelessWidget {
  final RepeatLogModel repeatLog;
  final VoidCallback onViewAll;
  const PharmacyAllOrderSummaryWidget({super.key, required this.repeatLog, required this.onViewAll});

  @override
  Widget build(BuildContext context) {
    final List<String> dates = RepeatOrderHelper.sortedScheduleDates(repeatLog.orders);
    final String? type = repeatLog.repeatType;
    final TextStyle labelStyle = robotoRegular.copyWith(fontSize: Dimensions.fontSizeSmall, color: Theme.of(context).hintColor);
    final TextStyle valueStyle = robotoSemiBold.copyWith(fontSize: Dimensions.fontSizeSmall, color: Theme.of(context).textTheme.bodyLarge!.color?.withValues(alpha: 0.7));

    Widget row(String label, String value) => Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      SizedBox(width: 118, child: Text(label, style: labelStyle)),
      Text(':', style: labelStyle),
      const SizedBox(width: Dimensions.paddingSizeExtraSmall),
      Expanded(child: Text(value, style: valueStyle)),
    ]);

    return PharmacySectionCardWidget(
      title: 'all_order_summary'.tr,
      trailing: InkWell(
        onTap: onViewAll,
        child: Text('view_all_order'.tr, style: robotoMedium.copyWith(fontSize: Dimensions.fontSizeSmall, color: Theme.of(context).primaryColor)),
      ),
      children: [
        row('order_type'.tr, (type ?? '').tr),
        row('total_order'.tr, RepeatOrderHelper.padCount(repeatLog.totalOrders)),
        row('completed'.tr, RepeatOrderHelper.padCount(repeatLog.completed)),
        row('canceled'.tr, RepeatOrderHelper.padCount(repeatLog.canceled)),
        row('total_amount'.tr, PriceConverterHelper.convertPrice(repeatLog.totalAmount)),
        row('payment'.tr, (repeatLog.paymentMethod ?? '').tr),
        if(type == 'weekly') row('week_days'.tr, RepeatOrderHelper.weekDays(dates)),
        if(type == 'monthly') row('selected_month'.tr, RepeatOrderHelper.months(dates)),
        if(type == 'custom') ...[
          Text('order_date_and_time'.tr, style: labelStyle),
          LayoutBuilder(builder: (context, constraints) {
            final double width = (constraints.maxWidth - Dimensions.paddingSizeSmall) / 2;
            return Wrap(spacing: Dimensions.paddingSizeSmall, runSpacing: Dimensions.paddingSizeExtraSmall, children: [
              for(final String label in RepeatOrderHelper.customDateLabels(dates))
                SizedBox(width: width, child: Text(label, style: valueStyle)),
            ]);
          }),
        ],
        if(type == 'weekly' || type == 'monthly') row('time'.tr, RepeatOrderHelper.time(dates)),
      ],
    );
  }
}
