import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:sixam_mart_store/common/widgets/custom_app_bar_widget.dart';
import 'package:sixam_mart_store/common/widgets/custom_button_widget.dart';
import 'package:sixam_mart_store/features/profile/controllers/profile_controller.dart';
import 'package:sixam_mart_store/features/provider_profile/controllers/store_management_controller.dart';
import 'package:sixam_mart_store/helper/route_helper.dart';
import 'package:sixam_mart_store/util/dimensions.dart';
import 'package:sixam_mart_store/util/images.dart';
import 'package:sixam_mart_store/util/styles.dart';

class PaymentSuccessfulScreen extends StatefulWidget {
  final bool success;
  final bool isWalletPayment;
  /// Paying for a new store: a failure offers Try Again back on Add New Store's plan step,
  /// and a success leads to Store Management.
  final bool fromAddStore;
  /// A subscription renewed or changed from My Subscription.
  final bool fromSubscription;
  const PaymentSuccessfulScreen({super.key, required this.success, required this.isWalletPayment, this.fromAddStore = false, this.fromSubscription = false});

  @override
  State<PaymentSuccessfulScreen> createState() => _PaymentSuccessfulScreenState();
}

class _PaymentSuccessfulScreenState extends State<PaymentSuccessfulScreen> {

  @override
  void initState() {
    _loadTrialWidgetShow();
    super.initState();
  }

  Future<void> _loadTrialWidgetShow() async {
    await Get.find<ProfileController>().trialWidgetShow(route: RouteHelper.success);
  }

  @override
  Widget build(BuildContext context) {
    if(widget.fromAddStore && !widget.success) {
      return _buildStorePaymentFailed(context);
    }

    return PopScope(
      canPop: true,
      onPopInvokedWithResult: (didPop, result) {
        Get.find<ProfileController>().trialWidgetShow(route: '');
      },
      child: Scaffold(

        appBar: const CustomAppBarWidget(title: '', isBackButtonExist: false),

        body: SafeArea(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [

          Image.asset(widget.success ? Images.checked : Images.warning, width: 100, height: 100, color: widget.success ? Colors.green : Colors.red),
          const SizedBox(height: Dimensions.paddingSizeLarge),

          Text(
            !widget.success ? 'your_payment_is_not_done'.tr
                : (widget.fromAddStore || widget.fromSubscription) ? 'your_subscription_has_been_completed'.tr : 'your_payment_is_successfully_placed'.tr,
            style: robotoMedium.copyWith(fontSize: Dimensions.fontSizeLarge),
          ),
          const SizedBox(height: Dimensions.paddingSizeSmall),

          const SizedBox(height: Dimensions.paddingSizeExtremeLarge),

          Padding(
            padding: const EdgeInsets.all(Dimensions.paddingSizeSmall),
            child: CustomButtonWidget(buttonText: 'okay'.tr, onPressed: () {

              Get.find<ProfileController>().trialWidgetShow(route: '');

              if(widget.fromAddStore) {
                Get.find<StoreManagementController>().onStorePaymentSucceeded();
                Get.offAllNamed(RouteHelper.getInitialRoute());
                Get.toNamed(RouteHelper.getStoreManagementRoute(showRequested: true));
              }else if(widget.isWalletPayment) {
                Get.offAllNamed(RouteHelper.getInitialRoute());
              }else {
                Get.offAllNamed(RouteHelper.getSignInRoute());
              }
            }),
          ),

        ])),

      ),
    );
  }

  /// Transaction Failed, as the Add New Store design draws it. Try Again and the device back button
  /// both return to the payment methods on the plan step underneath; the retry pays the store already created.
  Widget _buildStorePaymentFailed(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    void backToPlan() {
      Get.find<ProfileController>().trialWidgetShow(route: '');
      Get.back();
    }

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if(!didPop) {
          backToPlan();
        }
      },
      child: Scaffold(
        // No back arrow: the only way on is the payment methods again.
        appBar: CustomAppBarWidget(title: 'add_new_store'.tr, isBackButtonExist: true),
        body: Padding(
          padding: const EdgeInsets.all(Dimensions.paddingSizeDefault),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(Dimensions.paddingSizeLarge),
            decoration: BoxDecoration(
              color: theme.cardColor,
              borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
              boxShadow: [BoxShadow(color: Colors.grey.withValues(alpha: 0.1), spreadRadius: 1, blurRadius: 10, offset: const Offset(0, 1))],
            ),
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Container(
                height: 50, width: 50,
                decoration: BoxDecoration(color: theme.colorScheme.error, shape: BoxShape.circle),
                child: Icon(Icons.close_rounded, color: theme.cardColor, size: 32),
              ),
              const SizedBox(height: Dimensions.paddingSizeLarge),

              Text('transaction_failed'.tr, textAlign: TextAlign.center, style: robotoBold.copyWith(fontSize: Dimensions.fontSizeLarge)),
              const SizedBox(height: Dimensions.paddingSizeSmall),

              Text(
                'transaction_failed_message'.tr, textAlign: TextAlign.center,
                style: robotoRegular.copyWith(fontSize: Dimensions.fontSizeSmall, color: theme.textTheme.bodyLarge?.color?.withValues(alpha: 0.7)),
              ),
              const SizedBox(height: Dimensions.paddingSizeLarge),

              CustomButtonWidget(buttonText: 'try_again'.tr, width: 140, height: 40, onPressed: backToPlan),
            ]),
          ),
        ),
      ),
    );
  }
}
