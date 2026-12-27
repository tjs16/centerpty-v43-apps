import 'package:sixam_mart_store/common/widgets/custom_bottom_sheet_widget.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:sixam_mart_store/common/widgets/confirmation_bottom_sheet_widget.dart';
import 'package:sixam_mart_store/common/widgets/custom_button_widget.dart';
import 'package:sixam_mart_store/common/widgets/custom_snackbar_widget.dart';
import 'package:sixam_mart_store/common/widgets/custom_time_picker_widget.dart';
import 'package:sixam_mart_store/features/provider_profile/controllers/business_config_controller.dart';
import 'package:sixam_mart_store/features/provider_profile/domain/models/business_schedule_model.dart';
import 'package:sixam_mart_store/helper/date_converter_helper.dart';
import 'package:sixam_mart_store/util/dimensions.dart';
import 'package:sixam_mart_store/util/images.dart';
import 'package:sixam_mart_store/util/styles.dart';

/// One day of Opening hours: its slots side by side (scrolling when they overflow), then the add button.
class OpeningHoursDayWidget extends StatelessWidget {
  final int day;
  final BusinessConfigController controller;
  const OpeningHoursDayWidget({super.key, required this.day, required this.controller});

  static const List<String> _shortDayKeys = ['sun', 'mon', 'tue', 'wed', 'thu', 'fri', 'sat'];
  static const List<String> _dayKeys = ['sunday', 'monday', 'tuesday', 'wednesday', 'thursday', 'friday', 'saturday'];

  @override
  Widget build(BuildContext context) {
    final List<BusinessScheduleModel> schedules = controller.schedulesOf(day);

    return SizedBox(
      height: 72,
      child: Row(children: [
        SizedBox(width: 50, child: Text(
          _shortDayKeys[day].tr,
          style: robotoBold.copyWith(fontSize: Dimensions.fontSizeDefault, color: Theme.of(context).textTheme.bodyLarge?.color?.withValues(alpha: 0.6)),
        )),
        const SizedBox(width: Dimensions.paddingSizeSmall),

        Expanded(child: ListView(
          scrollDirection: Axis.horizontal,
          // Room for the remove badge that sits on each slot's corner.
          padding: const EdgeInsets.only(top: Dimensions.paddingSizeSmall, right: Dimensions.paddingSizeExtraSmall),
          children: [
            for(final BusinessScheduleModel schedule in schedules) ...[
              _ScheduleSlot(
                schedule: schedule,
                isDeleting: controller.deletingId == schedule.id,
                onRemove: () => _confirmRemove(schedule),
              ),
              const SizedBox(width: Dimensions.paddingSizeDefault),
            ],
            Center(child: InkWell(
              onTap: () => _showAddDialog(context, schedules),
              borderRadius: BorderRadius.circular(Dimensions.radiusSmall),
              child: Container(
                height: 30, width: 30,
                decoration: BoxDecoration(color: Theme.of(context).primaryColor, borderRadius: BorderRadius.circular(Dimensions.radiusSmall)),
                child: Icon(Icons.add, color: Theme.of(context).cardColor),
              ),
            )),
          ],
        )),
      ]),
    );
  }

  void _confirmRemove(BusinessScheduleModel schedule) {
    if(schedule.id == null || controller.deletingId != null) {
      return;
    }
    showCustomBottomSheet(child: ConfirmationBottomSheetWidget(
      icon: Images.warning, description: 'are_you_sure_to_delete_this_schedule'.tr,
      onYesPressed: () {
        Get.back();
        controller.deleteSchedule(schedule.id!);
      },
    ));
  }

  void _showAddDialog(BuildContext context, List<BusinessScheduleModel> daySchedules) {
    String? openingTime;
    String? closingTime;

    Get.dialog(Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Dimensions.radiusLarge)),
      child: Padding(
        padding: const EdgeInsets.all(Dimensions.paddingSizeLarge),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text('${'schedule_for'.tr} ${_dayKeys[day].tr}', style: robotoMedium.copyWith(color: Theme.of(context).hintColor)),
          const SizedBox(height: Dimensions.paddingSizeLarge),

          Row(children: [
            Expanded(child: CustomTimePickerWidget(title: 'open_time'.tr, time: openingTime, onTimeChanged: (time) => openingTime = time)),
            const SizedBox(width: Dimensions.paddingSizeSmall),
            Expanded(child: CustomTimePickerWidget(title: 'close_time'.tr, time: closingTime, onTimeChanged: (time) => closingTime = time)),
          ]),
          const SizedBox(height: Dimensions.paddingSizeLarge),

          GetBuilder<BusinessConfigController>(builder: (configController) => Row(children: [
            Expanded(child: CustomButtonWidget(
              buttonText: 'cancel'.tr, height: 40,
              color: Theme.of(context).disabledColor.withValues(alpha: 0.2),
              textColor: Theme.of(context).textTheme.bodyLarge?.color,
              onPressed: configController.isSaving ? null : () => Get.back(),
            )),
            const SizedBox(width: Dimensions.paddingSizeLarge),

            Expanded(child: CustomButtonWidget(
              buttonText: 'add'.tr, height: 40,
              isLoading: configController.isSaving,
              onPressed: () async {
                final String? error = _validate(openingTime, closingTime, daySchedules);
                if(error != null) {
                  showCustomSnackBar(error);
                  return;
                }
                final bool isSuccess = await configController.addSchedule(day: day, openingTime: openingTime!, closingTime: closingTime!);
                if(isSuccess) {
                  Get.back();
                }
              },
            )),
          ])),
        ]),
      ),
    ), barrierDismissible: false);
  }

  /// The server refuses an overlap too (`400 {"code": "time"}`); checking here saves the round trip.
  String? _validate(String? openingTime, String? closingTime, List<BusinessScheduleModel> daySchedules) {
    if(openingTime == null) {
      return 'pick_start_time'.tr;
    }
    if(closingTime == null) {
      return 'pick_end_time'.tr;
    }
    final DateTime open = DateConverterHelper.convertTimeToDateTime(openingTime);
    final DateTime close = DateConverterHelper.convertTimeToDateTime(closingTime);
    if(!close.isAfter(open)) {
      return 'closing_time_must_be_after_the_opening_time'.tr;
    }
    for(final BusinessScheduleModel schedule in daySchedules) {
      if(schedule.openingTime == null || schedule.closingTime == null) {
        continue;
      }
      final DateTime savedOpen = DateConverterHelper.convertTimeToDateTime(schedule.openingTime!);
      final DateTime savedClose = DateConverterHelper.convertTimeToDateTime(schedule.closingTime!);
      if(open.isBefore(savedClose) && close.isAfter(savedOpen)) {
        return 'this_schedule_is_overlapped'.tr;
      }
    }
    return null;
  }
}

class _ScheduleSlot extends StatelessWidget {
  final BusinessScheduleModel schedule;
  final bool isDeleting;
  final VoidCallback onRemove;
  const _ScheduleSlot({required this.schedule, required this.isDeleting, required this.onRemove});

  @override
  Widget build(BuildContext context) {
    final String open = schedule.openingTime != null ? DateConverterHelper.convertStringTimeToTime(schedule.openingTime!) : '--';
    final String close = schedule.closingTime != null ? DateConverterHelper.convertStringTimeToTime(schedule.closingTime!) : '--';

    return Stack(clipBehavior: Clip.none, children: [
      Container(
        height: 44,
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeDefault),
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
          border: Border.all(color: Theme.of(context).disabledColor.withValues(alpha: 0.4)),
        ),
        child: Text('$open   -   $close', style: robotoRegular.copyWith(fontSize: Dimensions.fontSizeSmall)),
      ),

      Positioned(
        top: -10, right: -8,
        child: InkWell(
          onTap: onRemove,
          customBorder: const CircleBorder(),
          child: Container(
            height: 22, width: 22,
            decoration: BoxDecoration(
              color: Theme.of(context).cardColor, shape: BoxShape.circle,
              border: Border.all(color: Theme.of(context).colorScheme.error),
            ),
            child: isDeleting
                ? Padding(padding: const EdgeInsets.all(4), child: CircularProgressIndicator(strokeWidth: 1.5, color: Theme.of(context).colorScheme.error))
                : Icon(Icons.close, size: 14, color: Theme.of(context).colorScheme.error),
          ),
        ),
      ),
    ]);
  }
}
