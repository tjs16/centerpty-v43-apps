import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:sixam_mart_store/common/widgets/custom_app_bar_widget.dart';
import 'package:sixam_mart_store/features/auth/controllers/auth_controller.dart';
import 'package:sixam_mart_store/features/profile/controllers/profile_controller.dart';
import 'package:sixam_mart_store/features/rental_module/common/widgets/custom_switch_button.dart';
import 'package:sixam_mart_store/features/provider_profile/controllers/business_config_controller.dart';
import 'package:sixam_mart_store/features/provider_profile/widgets/opening_hours_day_widget.dart';
import 'package:sixam_mart_store/features/provider_profile/widgets/provider_shimmer_widgets.dart';
import 'package:sixam_mart_store/util/dimensions.dart';
import 'package:sixam_mart_store/util/styles.dart';

/// Business Config: the business's opening hours (tracker 2.6 / 2.8). No `storeId` header.
class BusinessConfigScreen extends StatefulWidget {
  const BusinessConfigScreen({super.key});

  @override
  State<BusinessConfigScreen> createState() => _BusinessConfigScreenState();
}

class _BusinessConfigScreenState extends State<BusinessConfigScreen> {

  @override
  void initState() {
    super.initState();
    Get.find<BusinessConfigController>().getBusinessConfig();
  }

  @override
  Widget build(BuildContext context) {
    final bool isOwner = Get.find<AuthController>().getUserType() == 'owner';
    final bool canBusinessConfig = isOwner || (Get.find<ProfileController>().modulePermission?.businessSettings ?? true);
    if (!canBusinessConfig) {
      return Scaffold(
        appBar: CustomAppBarWidget(title: 'business_config'.tr),
        body: Center(child: Text('you_have_no_permission_to_access_this_feature'.tr, style: robotoMedium)),
      );
    }

    return Scaffold(
      appBar: CustomAppBarWidget(title: 'business_config'.tr),

      body: GetBuilder<BusinessConfigController>(builder: (configController) {
        final bool isLoading = configController.schedules == null;

        return RefreshIndicator(
          onRefresh: () => configController.getBusinessConfig(),
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(Dimensions.paddingSizeDefault),
            child: Container(
              padding: const EdgeInsets.all(Dimensions.paddingSizeDefault),
              decoration: BoxDecoration(
                color: Theme.of(context).cardColor,
                borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
                boxShadow: [BoxShadow(color: Colors.grey.withValues(alpha: 0.1), spreadRadius: 1, blurRadius: 10, offset: const Offset(0, 1))],
              ),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('opening_hours'.tr, style: robotoBold.copyWith(fontSize: Dimensions.fontSizeLarge)),
                const SizedBox(height: Dimensions.paddingSizeExtraSmall),
                Text('customer_ordering_hours_closed_all_day_if_none'.tr, style: robotoRegular.copyWith(fontSize: Dimensions.fontSizeSmall, color: Theme.of(context).hintColor)),
                const SizedBox(height: Dimensions.paddingSizeDefault),

                _StoreSpecificHoursRow(controller: configController, isLoading: isLoading),
                const SizedBox(height: Dimensions.paddingSizeLarge),
                Divider(height: 1, color: Theme.of(context).disabledColor.withValues(alpha: 0.3)),
                const SizedBox(height: Dimensions.paddingSizeLarge),

                for(int index = 0; index < BusinessConfigController.weekDays.length; index++) ...[
                  isLoading
                      ? const _DayRowShimmer()
                      : OpeningHoursDayWidget(day: BusinessConfigController.weekDays[index], controller: configController),
                  if(index != BusinessConfigController.weekDays.length - 1)
                    Divider(height: 1, color: Theme.of(context).disabledColor.withValues(alpha: 0.2)),
                ],
              ]),
            ),
          ),
        );
      }),
    );
  }
}

/// The switch that lets stores override the common schedule with their own hours.
class _StoreSpecificHoursRow extends StatelessWidget {
  final BusinessConfigController controller;
  final bool isLoading;
  const _StoreSpecificHoursRow({required this.controller, required this.isLoading});

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    // Stays off until the server's value arrives, and while a save is in flight.
    final bool canToggle = !isLoading && controller.storeSpecificHours != null && !controller.isUpdatingStoreSpecificHours;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeDefault, vertical: Dimensions.paddingSizeExtraSmall),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
        border: Border.all(color: theme.disabledColor.withValues(alpha: 0.3)),
      ),
      child: Row(children: [
        Flexible(child: Text('store_specific_opening_hours'.tr, style: robotoMedium.copyWith(fontSize: Dimensions.fontSizeDefault))),
        const SizedBox(width: Dimensions.paddingSizeExtraSmall),
        Tooltip(
          message: 'store_specific_opening_hours_tooltip'.tr,
          triggerMode: TooltipTriggerMode.tap,
          showDuration: const Duration(seconds: 4),
          child: Icon(Icons.info, size: 18, color: theme.primaryColor),
        ),
        const Spacer(),
        IgnorePointer(
          ignoring: !canToggle,
          child: Opacity(
            opacity: canToggle ? 1 : 0.5,
            child: CustomSwitchButton(
              value: controller.storeSpecificHours ?? false,
              onChanged: (value) => controller.setStoreSpecificHours(value),
            ),
          ),
        ),
      ]),
    );
  }
}

class _DayRowShimmer extends StatelessWidget {
  const _DayRowShimmer();

  @override
  Widget build(BuildContext context) {
    return const SizedBox(height: 72, child: Row(children: [
      ShimmerBox(height: 16, width: 36),
      SizedBox(width: Dimensions.paddingSizeLarge),
      ShimmerBox(height: 40, width: 180, radius: Dimensions.radiusDefault),
      SizedBox(width: Dimensions.paddingSizeDefault),
      ShimmerBox(height: 30, width: 30),
    ]));
  }
}
