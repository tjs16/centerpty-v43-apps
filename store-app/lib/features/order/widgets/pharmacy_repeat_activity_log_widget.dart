import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:sixam_mart_store/common/widgets/custom_ink_well_widget.dart';
import 'package:sixam_mart_store/features/order/domain/models/repeat_log_model.dart';
import 'package:sixam_mart_store/features/order/helper/repeat_order_helper.dart';
import 'package:sixam_mart_store/features/order/widgets/pharmacy_repeat_summary_widget.dart';
import 'package:sixam_mart_store/features/order/widgets/pharmacy_section_card_widget.dart';
import 'package:sixam_mart_store/util/dimensions.dart';
import 'package:sixam_mart_store/util/styles.dart';

/// "Activity Log" tab of a repeat series: one section per group (ongoing, completed, upcoming, canceled).
class PharmacyRepeatActivityLogWidget extends StatelessWidget {
  final RepeatLogModel repeatLog;
  final int? currentOrderId;
  final ValueChanged<int> onOpenOrder;
  /// Null where the invoice can not be printed, which hides "Download invoice".
  final ValueChanged<int>? onDownloadInvoice;
  const PharmacyRepeatActivityLogWidget({super.key, required this.repeatLog, required this.currentOrderId, required this.onOpenOrder, this.onDownloadInvoice});

  static const Map<String, String> _groupTitles = {
    'ongoing': 'ongoing_order', 'completed': 'completed', 'upcoming': 'upcoming', 'canceled': 'canceled',
  };

  @override
  Widget build(BuildContext context) {
    final Map<String, List<RepeatLogOrderModel>> groups = RepeatOrderHelper.groupOrders(repeatLog.orders);

    return Column(children: [
      for(final MapEntry<String, List<RepeatLogOrderModel>> group in groups.entries) ...[
        if(group.key != groups.keys.first) const SizedBox(height: Dimensions.paddingSizeSmall),
        PharmacySectionCardWidget(title: _groupTitles[group.key]!.tr, divider: false, spacing: Dimensions.paddingSizeDefault, children: [
          Column(children: [
            for(final RepeatLogOrderModel order in group.value) ...[
              if(order != group.value.first) const SizedBox(height: Dimensions.paddingSizeSmall),
              _OrderCard(
                order: order, isCurrent: order.id == currentOrderId,
                onOpenOrder: onOpenOrder, onDownloadInvoice: onDownloadInvoice,
              ),
            ],
          ]),
        ]),
      ],
    ]);
  }
}

class _OrderCard extends StatelessWidget {
  final RepeatLogOrderModel order;
  final bool isCurrent;
  final ValueChanged<int> onOpenOrder;
  final ValueChanged<int>? onDownloadInvoice;
  const _OrderCard({required this.order, required this.isCurrent, required this.onOpenOrder, this.onDownloadInvoice});

  @override
  Widget build(BuildContext context) {
    final Color? textColor = Theme.of(context).textTheme.bodyLarge!.color;
    final bool showChip = order.group == 'completed' || order.group == 'canceled';
    final bool hasDate = RepeatOrderHelper.parseDate(order.scheduleAt) != null;

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
        border: Border.all(color: Theme.of(context).hintColor.withValues(alpha: 0.2)),
      ),
      // Same as the menu's "Order Details", disabled for the order on screen.
      child: CustomInkWellWidget(
        radius: Dimensions.radiusDefault,
        onTap: isCurrent || order.id == null ? null : () => onOpenOrder(order.id!),
        child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: Dimensions.paddingSizeSmall),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Text(
            '${'order_id'.tr} #${order.displayId ?? order.id}',
            style: robotoSemiBold.copyWith(fontSize: Dimensions.fontSizeSmall, color: textColor),
          )),
          if(order.id != null) _menu(context),
        ]),
        const SizedBox(height: 12),

        Row(children: [
          Text('time'.tr, style: robotoRegular.copyWith(fontSize: 11, color: textColor?.withValues(alpha: 0.8))),
          const SizedBox(width: 3),
          Text(':', style: robotoRegular.copyWith(fontSize: Dimensions.fontSizeSmall, color: textColor)),
          const SizedBox(width: 3),
          Expanded(child: Text(
            hasDate ? RepeatOrderHelper.dayMonthAndTime(order.scheduleAt!) : '',
            style: robotoSemiBold.copyWith(fontSize: 11, color: textColor),
          )),
          if(showChip) PharmacyRepeatStatusChipWidget(text: order.group!.tr, color: pharmacyRepeatGroupColor(context, order.group)),
        ]),
      ]),
        ),
      ),
    );
  }

  // Material menu instead of CustomPopupMenuButton: the design needs a divider and a disabled item.
  Widget _menu(BuildContext context) {
    return PopupMenuButton<int>(
      padding: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      elevation: 5.0,
      offset: const Offset(0, 30),
      onSelected: (value) => value == 0 ? onOpenOrder(order.id!) : onDownloadInvoice?.call(order.id!),
      itemBuilder: (context) => [
        PopupMenuItem<int>(value: 0, enabled: !isCurrent, child: Row(children: [
          Text('order_details'.tr, style: robotoRegular),
          const Spacer(),
          const Icon(Icons.visibility_outlined, size: 20),
        ])),
        if(onDownloadInvoice != null) ...[
          const PopupMenuDivider(),
          PopupMenuItem<int>(value: 1, child: Row(children: [
            Text('download_invoice'.tr, style: robotoRegular),
            const Spacer(),
            Icon(Icons.download, size: 20, color: Theme.of(context).hintColor),
          ])),
        ],
      ],
      child: Icon(Icons.more_vert, size: 20, color: Theme.of(context).textTheme.bodyLarge!.color),
    );
  }
}
