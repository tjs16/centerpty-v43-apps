import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:sixam_mart_store/features/order/domain/models/order_details_model.dart';
import 'package:sixam_mart_store/features/order/domain/models/order_model.dart';
import 'package:sixam_mart_store/features/order/domain/models/repeat_log_model.dart';
import 'package:sixam_mart_store/features/order/helper/eta_helper.dart';
import 'package:sixam_mart_store/features/order/helper/repeat_order_helper.dart';
import 'package:sixam_mart_store/features/order/widgets/edit_history_log_bottom_sheet_widget.dart';
import 'package:sixam_mart_store/features/order/widgets/pharmacy_order_billing_widget.dart';
import 'package:sixam_mart_store/features/order/widgets/pharmacy_order_contact_widget.dart';
import 'package:sixam_mart_store/features/order/widgets/pharmacy_order_items_widget.dart';
import 'package:sixam_mart_store/features/order/widgets/pharmacy_prescription_images_widget.dart';
import 'package:sixam_mart_store/features/order/widgets/pharmacy_repeat_activity_log_widget.dart';
import 'package:sixam_mart_store/features/order/widgets/pharmacy_repeat_summary_widget.dart';
import 'package:sixam_mart_store/features/order/widgets/pharmacy_section_card_widget.dart';
import 'package:sixam_mart_store/helper/date_converter_helper.dart';
import 'package:sixam_mart_store/helper/route_helper.dart';
import 'package:sixam_mart_store/util/dimensions.dart';
import 'package:sixam_mart_store/util/styles.dart';

enum _GeneralInfoMode { normal, parent, child }

class PharmacyOrderDetailsBodyWidget extends StatelessWidget {
  final OrderModel order;
  final List<OrderDetailsModel> orderDetails;
  final PharmacyBillingAmounts amounts;
  final int tabIndex;
  final ValueChanged<int> onTabChanged;
  final Future<void> Function(String route) onPushRoute;
  final VoidCallback? onInvoiceTap;
  final ValueChanged<int>? onDownloadInvoice;
  /// Opens another order of the series from the Activity Log; a push when not given.
  final ValueChanged<int>? onOpenOrder;
  const PharmacyOrderDetailsBodyWidget({super.key, required this.order, required this.orderDetails, required this.amounts,
    required this.tabIndex, required this.onTabChanged, required this.onPushRoute, this.onInvoiceTap, this.onDownloadInvoice, this.onOpenOrder});

  @override
  Widget build(BuildContext context) {
    final RepeatLogModel? repeatLog = order.repeatLog;
    final bool isParent = repeatLog != null && (order.isRepeatParent ?? false);

    final List<Widget> sections;
    if(repeatLog == null) {
      sections = [
        if(order.edited ?? false) Align(
          alignment: Alignment.centerRight,
          child: Padding(
            padding: const EdgeInsets.only(right: Dimensions.paddingSizeDefault),
            child: InkWell(
              onTap: () => Get.bottomSheet(
                EditHistoryLogBottomSheetWidget(orderId: order.id!),
                isScrollControlled: true, backgroundColor: Colors.transparent,
              ),
              child: Text('(${'edit_history_log'.tr})', style: robotoMedium.copyWith(
                color: Theme.of(context).colorScheme.tertiary, decoration: TextDecoration.underline,
                decorationColor: Theme.of(context).colorScheme.tertiary,
              )),
            ),
          ),
        ),
        _GeneralInfo(order: order, mode: _GeneralInfoMode.normal),
        ..._orderSections(),
      ];
    }else if(tabIndex == 1) {
      sections = [
        PharmacyRepeatHeaderWidget(order: order, onInvoiceTap: onInvoiceTap),
        _GeneralInfo(order: order, mode: _GeneralInfoMode.child),
        PharmacyRepeatActivityLogWidget(
          repeatLog: repeatLog, currentOrderId: order.id,
          onOpenOrder: onOpenOrder ?? (id) => onPushRoute(RouteHelper.getOrderDetailsRoute(id)),
          onDownloadInvoice: onDownloadInvoice,
        ),
      ];
    }else if(isParent) {
      sections = [
        PharmacyRepeatHeaderWidget(order: order, onInvoiceTap: onInvoiceTap),
        _GeneralInfo(order: order, mode: _GeneralInfoMode.parent),
        if(repeatLog.nextUpcoming != null) PharmacyNextUpcomingWidget(
          next: repeatLog.nextUpcoming!,
          onViewDetails: () => onPushRoute(RouteHelper.getOrderDetailsRoute(repeatLog.nextUpcoming!.id)),
        ),
        PharmacyAllOrderSummaryWidget(repeatLog: repeatLog, onViewAll: () => onTabChanged(1)),
        ..._orderSections(),
      ];
    }else {
      sections = [
        PharmacyRepeatHeaderWidget(order: order, onInvoiceTap: onInvoiceTap),
        _GeneralInfo(order: order, mode: _GeneralInfoMode.child),
        ..._orderSections(showDeliveryMan: true),
      ];
    }

    return ColoredBox(
      color: Theme.of(context).scaffoldBackgroundColor,
      child: Column(children: [
        if(repeatLog != null) _RepeatTabBar(tabIndex: tabIndex, onTabChanged: onTabChanged),

        Expanded(child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.only(top: Dimensions.paddingSizeSmall, bottom: Dimensions.paddingSizeSmall),
          child: Center(child: SizedBox(width: Dimensions.webMaxWidth, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            for(int index = 0; index < sections.length; index++) ...[
              if(index > 0) const SizedBox(height: Dimensions.paddingSizeSmall),
              sections[index],
            ],
          ]))),
        )),
      ]),
    );
  }

  List<Widget> _orderSections({bool showDeliveryMan = false}) {
    final List<String> attachments = order.orderAttachmentFullUrl ?? [];
    return [
      PharmacyOrderItemsWidget(orderDetails: orderDetails),
      if(attachments.isNotEmpty) PharmacyPrescriptionImagesWidget(images: attachments),
      if(order.deliveryAddress != null) PharmacyDeliveryInfoWidget(address: order.deliveryAddress!),
      // shortcut: assign-delivery-man endpoint not provided yet, wire when the user sends it
      if(showDeliveryMan && order.deliveryMan != null) PharmacyDeliveryManWidget(deliveryMan: order.deliveryMan!),
      if(order.deliveryAddress != null || order.customer != null) PharmacyCustomerWidget(order: order, onPushRoute: onPushRoute),
      PharmacyPaymentDetailsWidget(order: order, total: amounts.total),
      PharmacyBillingSummaryWidget(order: order, amounts: amounts),
    ];
  }
}

class _RepeatTabBar extends StatelessWidget {
  final int tabIndex;
  final ValueChanged<int> onTabChanged;
  const _RepeatTabBar({required this.tabIndex, required this.onTabChanged});

  @override
  Widget build(BuildContext context) {
    final Color? textColor = Theme.of(context).textTheme.bodyLarge!.color;
    final List<String> labels = ['order_details'.tr, 'activity_log'.tr];

    return Container(
      color: Theme.of(context).cardColor,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(children: [
        for(int index = 0; index < labels.length; index++) ...[
          if(index > 0) const SizedBox(width: Dimensions.paddingSizeExtremeLarge),
          Expanded(child: InkWell(
            onTap: () => onTabChanged(index),
            child: SizedBox(height: 31 + 12, child: Stack(clipBehavior: Clip.hardEdge, alignment: Alignment.topCenter, children: [
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Text(labels[index], style: index == tabIndex
                    ? robotoBold.copyWith(fontSize: Dimensions.fontSizeDefault, color: textColor)
                    : robotoRegular.copyWith(fontSize: Dimensions.fontSizeDefault, color: textColor?.withValues(alpha: 0.7))),
              ),
              if(index == tabIndex) Positioned(
                left: 0, right: 0, bottom: -3,
                child: Container(height: 6, decoration: BoxDecoration(
                  color: Theme.of(context).primaryColor,
                  borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
                )),
              ),
            ])),
          )),
        ],
      ]),
    );
  }
}

class _GeneralInfo extends StatelessWidget {
  final OrderModel order;
  final _GeneralInfoMode mode;
  const _GeneralInfo({required this.order, required this.mode});

  @override
  Widget build(BuildContext context) {
    final Color? textColor = Theme.of(context).textTheme.bodyLarge!.color;
    final TextStyle labelStyle = robotoRegular.copyWith(fontSize: Dimensions.fontSizeDefault, color: textColor?.withValues(alpha: 0.7));
    final TextStyle valueStyle = robotoRegular.copyWith(fontSize: Dimensions.fontSizeDefault, color: textColor);
    final ({String? day, String window, bool overdue})? etaWindow = mode == _GeneralInfoMode.normal ? EtaHelper.windowLabel(order) : null;

    Widget row(String label, Widget value) => Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(label, style: labelStyle),
      const SizedBox(width: Dimensions.paddingSizeSmall),
      Expanded(child: Align(alignment: Alignment.centerRight, child: value)),
    ]);
    Widget text(String value, {TextStyle? style}) => Text(value, style: style ?? valueStyle, textAlign: TextAlign.end);

    final List<Widget> rows = [
      if(order.createdAt != null) row('order_date'.tr, text(DateConverterHelper.dateTimeToDayMonthAndTime(order.createdAt!))),
      if(mode == _GeneralInfoMode.child && RepeatOrderHelper.parseDate(order.scheduleAt) != null)
        row('schedule_date'.tr, text(RepeatOrderHelper.dayMonthAndTime(order.scheduleAt!))),
      if(mode == _GeneralInfoMode.normal) ...[
        if(order.scheduled == 1 && RepeatOrderHelper.parseDate(order.scheduleAt) != null)
          row('scheduled_at'.tr, text(RepeatOrderHelper.dayMonthAndTime(order.scheduleAt!))),
        if(etaWindow != null) row('estimated_delivery_time'.tr, Text(
          etaWindow.day != null ? '${etaWindow.day}, ${etaWindow.window}' : etaWindow.window,
          textAlign: TextAlign.end, textDirection: TextDirection.ltr,
          style: robotoMedium.copyWith(fontSize: Dimensions.fontSizeDefault, color: etaWindow.overdue ? Theme.of(context).colorScheme.tertiaryContainer : Theme.of(context).primaryColor),
        )),
        row('order_type'.tr, text(
          order.orderType == 'delivery' ? 'home_delivery'.tr : (order.orderType ?? '').tr,
          style: robotoMedium.copyWith(fontSize: Dimensions.fontSizeDefault, color: Theme.of(context).colorScheme.tertiary),
        )),
      ],
    ];

    return PharmacySectionCardWidget(title: 'general_info'.tr, children: [
      for(int index = 0; index < rows.length; index++) ...[
        if(index > 0) const PharmacyDividerWidget(),
        rows[index],
      ],
      if(mode == _GeneralInfoMode.normal) ...[
        if(order.orderNote?.isNotEmpty ?? false) _NoteBox(title: 'additional_note'.tr, note: order.orderNote!),
        if(order.unavailableItemNote?.isNotEmpty ?? false) _NoteBox(title: 'unavailable_item_note'.tr, note: order.unavailableItemNote!),
        if(order.deliveryInstruction?.isNotEmpty ?? false) _NoteBox(title: 'delivery_instruction'.tr, note: order.deliveryInstruction!.tr),
      ],
    ]);
  }
}

class _NoteBox extends StatelessWidget {
  final String title;
  final String note;
  const _NoteBox({required this.title, required this.note});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(Dimensions.paddingSizeSmall),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(Dimensions.radiusSmall),
        color: Theme.of(context).hintColor.withValues(alpha: 0.06),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title, style: robotoMedium),
        const SizedBox(height: Dimensions.paddingSizeExtraSmall),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(Dimensions.paddingSizeSmall),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(Dimensions.radiusSmall),
            color: Theme.of(context).cardColor,
          ),
          child: Text(note, style: robotoRegular),
        ),
      ]),
    );
  }
}
