import 'package:dotted_border/dotted_border.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:sixam_mart_store/features/order/domain/models/order_model.dart';
import 'package:sixam_mart_store/features/order/widgets/pharmacy_section_card_widget.dart';
import 'package:sixam_mart_store/features/splash/controllers/splash_controller.dart';
import 'package:sixam_mart_store/helper/price_converter_helper.dart';
import 'package:sixam_mart_store/util/dimensions.dart';
import 'package:sixam_mart_store/util/images.dart';
import 'package:sixam_mart_store/util/styles.dart';

/// The billing figures `OrderDetailsScreen` computes, handed to the pharmacy layout as they are.
typedef PharmacyBillingAmounts = ({
  double itemsPrice, double addOns, double subTotal, double discount, double couponDiscount, double referrerBonus,
  double tax, bool taxIncluded, double dmTips, double extraPackaging, double deliveryCharge, double proDiscount, double total,
});

/// "Payment Details": payment status, then one row per payment (method icon, method name, amount), like the user app.
/// An order without `payments` shows its own payment method with the total.
class PharmacyPaymentDetailsWidget extends StatelessWidget {
  final OrderModel order;
  final double total;
  const PharmacyPaymentDetailsWidget({super.key, required this.order, required this.total});

  @override
  Widget build(BuildContext context) {
    final bool isPaid = order.paymentStatus == 'paid';
    final List<({String? method, double? amount})> rows = (order.payments?.isNotEmpty ?? false)
        ? order.payments!.map((payment) => (method: payment.paymentMethod, amount: payment.amount)).toList()
        : [(method: order.paymentMethod, amount: total)];

    return PharmacySectionCardWidget(
      title: 'payment_details'.tr, divider: false,
      trailing: Text((order.paymentStatus ?? '').tr, style: robotoMedium.copyWith(
        fontSize: Dimensions.fontSizeSmall, color: isPaid ? Theme.of(context).primaryColor : Theme.of(context).colorScheme.error,
      )),
      children: [for(final row in rows) _PaymentRow(method: row.method, amount: row.amount)],
    );
  }
}

class _PaymentRow extends StatelessWidget {
  final String? method;
  final double? amount;
  const _PaymentRow({required this.method, required this.amount});

  @override
  Widget build(BuildContext context) {
    final Color? textColor = Theme.of(context).textTheme.bodyLarge!.color;
    final IconData? icon = switch(method) {
      'cash_on_delivery' => null, // the design's cash icon
      'wallet' => Icons.account_balance_wallet,
      'digital_payment' => Icons.credit_card,
      'offline_payment' => Icons.receipt_long_outlined,
      _ => Icons.payment,
    };

    return Row(children: [
      icon == null ? Image.asset(Images.mdiCashIcon, width: 24, height: 24) : Icon(icon, size: 24, color: textColor),
      const SizedBox(width: 8),
      Expanded(child: Text((method ?? '').tr, maxLines: 1, overflow: TextOverflow.ellipsis, style: robotoMedium.copyWith(
        fontSize: Dimensions.fontSizeDefault, color: textColor?.withValues(alpha: 0.7),
      ))),
      Text(
        PriceConverterHelper.convertPrice(amount ?? 0),
        style: robotoSemiBold.copyWith(fontSize: Dimensions.fontSizeDefault, color: textColor),
      ),
    ]);
  }
}

/// "Billing Summary": the same rows and conditions as the other modules' order details, without edit pencils.
class PharmacyBillingSummaryWidget extends StatelessWidget {
  final OrderModel order;
  final PharmacyBillingAmounts amounts;
  const PharmacyBillingSummaryWidget({super.key, required this.order, required this.amounts});

  @override
  Widget build(BuildContext context) {
    final Color? textColor = Theme.of(context).textTheme.bodyLarge!.color;
    final TextStyle rowStyle = robotoRegular.copyWith(fontSize: Dimensions.fontSizeDefault, color: textColor?.withValues(alpha: 0.7));
    final SplashController splashController = Get.find<SplashController>();
    final bool showAddOns = splashController.getModuleConfig(order.moduleType).addOn ?? false;
    final bool showTax = !amounts.taxIncluded && amounts.tax != 0;
    final double additionalCharge = order.additionalCharge ?? 0;
    final double deliveryTypeCharge = order.deliveryTypeCharge ?? 0;
    final bool isPartial = order.paymentMethod == 'partial_payment';

    Widget row(String label, String value, {TextStyle? style}) => Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
      Flexible(child: Text(label, style: style ?? rowStyle, maxLines: 1, overflow: TextOverflow.ellipsis)),
      const SizedBox(width: Dimensions.paddingSizeSmall),
      Text(value, style: style ?? rowStyle, textDirection: TextDirection.ltr),
    ]);

    // A row whose amount is 0 is left out; Subtotal and Total always show.
    return PharmacySectionCardWidget(title: 'billing_summary'.tr, divider: false, children: [
      if(amounts.itemsPrice > 0)
        row('item_price'.tr, PriceConverterHelper.convertPrice(amounts.itemsPrice)),
      if(showAddOns && amounts.addOns > 0)
        row('addons'.tr, '(+) ${PriceConverterHelper.convertPrice(amounts.addOns)}'),
      if(amounts.discount > 0)
        row('discount'.tr, '(-) ${PriceConverterHelper.convertPrice(amounts.discount)}'),
      if(amounts.couponDiscount > 0)
        row(order.benefitType == 'coupon' ? 'pro_coupon_discount'.tr : 'coupon_discount'.tr, '(-) ${PriceConverterHelper.convertPrice(amounts.couponDiscount)}'),
      if(amounts.referrerBonus > 0)
        row('referral_discount'.tr, '(-) ${PriceConverterHelper.convertPrice(amounts.referrerBonus)}'),
      if(showTax)
        row('vat_tax'.tr, '(+) ${PriceConverterHelper.convertPrice(amounts.tax)}'),
      // As in the design: items after their discounts and VAT, before tips and delivery.
      row('subtotal'.tr, PriceConverterHelper.convertPrice(
        amounts.itemsPrice + amounts.addOns - amounts.discount - amounts.couponDiscount - amounts.referrerBonus + (showTax ? amounts.tax : 0),
      ), style: rowStyle.copyWith(color: textColor)),
      if(amounts.dmTips > 0)
        row('delivery_man_tips'.tr, '(+) ${PriceConverterHelper.convertPrice(amounts.dmTips)}'),
      if(amounts.extraPackaging > 0)
        row('extra_packaging'.tr, '(+) ${PriceConverterHelper.convertPrice(amounts.extraPackaging)}'),
      if(additionalCharge > 0)
        row(splashController.configModel!.additionalChargeName ?? '', '(+) ${PriceConverterHelper.convertPrice(additionalCharge)}'),
      if(amounts.deliveryCharge > 0)
        row(order.benefitType == 'delivery_fee' ? 'pro_delivery_fee'.tr : 'delivery_fee'.tr, '(+) ${PriceConverterHelper.convertPrice(amounts.deliveryCharge)}'),
      if(deliveryTypeCharge > 0)
        row('${(order.deliveryType ?? '').replaceAll('_', ' ').capitalize} ${'delivery'.tr}',
          '${order.deliveryType == 'slightly_delay' ? '(-)' : '(+)'} ${PriceConverterHelper.convertPrice(deliveryTypeCharge)}'),
      if(order.benefitType == 'discount' && amounts.proDiscount > 0)
        row('pro_discount'.tr, '(-) ${PriceConverterHelper.convertPrice(amounts.proDiscount)}'),

      const PharmacyDividerWidget(),

      isPartial ? DottedBorder(
        options: RoundedRectDottedBorderOptions(
          color: Theme.of(context).primaryColor,
          strokeWidth: 1,
          strokeCap: StrokeCap.butt,
          dashPattern: const [8, 5],
          padding: const EdgeInsets.all(0),
          radius: const Radius.circular(Dimensions.radiusDefault),
        ),
        child: Padding(
          padding: const EdgeInsets.all(Dimensions.paddingSizeSmall),
          child: Column(children: [
            row('total_amount'.tr, PriceConverterHelper.convertPrice(amounts.total), style: robotoBold.copyWith(fontSize: Dimensions.fontSizeDefault, color: textColor)),
            const SizedBox(height: Dimensions.paddingSizeSmall),
            row('paid_by_wallet'.tr, PriceConverterHelper.convertPrice(order.payments![0].amount)),
            const SizedBox(height: Dimensions.paddingSizeSmall),
            row(
              '${order.payments?[1].paymentStatus == 'paid' ? 'paid_by'.tr : 'due_amount'.tr} (${order.payments![1].paymentMethod?.tr})',
              PriceConverterHelper.convertPrice(order.payments![1].amount),
            ),
          ]),
        ),
      ) : Row(children: [
        Text('total'.tr, style: robotoBold.copyWith(fontSize: Dimensions.fontSizeDefault, color: textColor)),
        if(amounts.taxIncluded || amounts.tax == 0) Text(' ${'inc_vat_tax'.tr}', style: robotoMedium.copyWith(
          fontSize: Dimensions.fontSizeExtraSmall, color: Theme.of(context).hintColor,
        )),
        const Spacer(),
        Text(PriceConverterHelper.convertPrice(amounts.total), style: robotoBold.copyWith(fontSize: Dimensions.fontSizeDefault, color: textColor)),
      ]),
    ]);
  }
}
