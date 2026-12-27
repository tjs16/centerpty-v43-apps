import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:sixam_mart_delivery/features/profile/controllers/profile_controller.dart';
import 'package:sixam_mart_delivery/util/dimensions.dart';
import 'package:sixam_mart_delivery/util/styles.dart';
class RideActivityView extends StatelessWidget {
  const RideActivityView({super.key});

  @override
  Widget build(BuildContext context) {

    return GetBuilder<ProfileController>(
      builder: (profileController) {
        int activeSec = 0, offlineSec = 0, drivingSec = 0, idleSec = 0;
        if(profileController.profileModel != null && profileController.profileModel!.timeTrack != null){
          activeSec = profileController.profileModel!.timeTrack!.totalOnline!.floor();
          drivingSec = profileController.profileModel!.timeTrack!.totalDriving!.floor();
          idleSec = profileController.profileModel!.timeTrack!.totalIdle!.floor();
          offlineSec = profileController.profileModel!.timeTrack!.totalOffline!.floor();
        }
        List<ActivityModel> activityList = [
          ActivityModel(title: 'active'.tr, value: activeSec, color: const Color(0xFF039D55), icon: Icons.check_circle_outline),
          ActivityModel(title: 'on_riding'.tr, value: drivingSec, color: const Color(0xFF1B49FF), icon: Icons.two_wheeler),
          ActivityModel(title: 'idle_time'.tr, value: idleSec, color: const Color(0xFFD37600), icon: Icons.pause_circle_outline),
          ActivityModel(title: 'offline'.tr, value: offlineSec, color: const Color(0xFFD92707), icon: Icons.power_settings_new),
        ];
        return Container(
          decoration: BoxDecoration(
            color: Theme.of(context).cardColor,
            borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
            boxShadow: [BoxShadow(color: Get.isDarkMode ? Colors.white.withValues(alpha: 0.05) : Colors.black.withValues(alpha: 0.05), blurRadius: 10, spreadRadius: 0)],
          ),
          padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeSmall, vertical: Dimensions.paddingSizeSmall),
          margin: const EdgeInsets.only(bottom: Dimensions.paddingSizeDefault, left: Dimensions.paddingSizeDefault, right: Dimensions.paddingSizeDefault),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('ride_activity'.tr, style: robotoSemiBold),
            const SizedBox(height: Dimensions.paddingSizeSmall),

            GridView.builder(
              itemCount: activityList.length,
              shrinkWrap: true,
              padding: EdgeInsets.zero,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: Dimensions.paddingSizeSmall,
                mainAxisSpacing: Dimensions.paddingSizeSmall,
                mainAxisExtent: 79,
              ),
              itemBuilder: (context, index) {
                return Container(
                  decoration: BoxDecoration(
                    color: const Color(0xFFFAFAFA),
                    borderRadius: BorderRadius.circular(Dimensions.radiusMedium),
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeDefault, vertical: Dimensions.paddingSizeExtraSmall),
                  child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [

                    Text(
                      activityList[index].title,
                      style: robotoRegular.copyWith(fontSize: Dimensions.fontSizeSmall, color: const Color(0xFF646566), height: 1.5),
                      maxLines: 1, overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: Dimensions.paddingSizeSmall),

                    FittedBox(
                      fit: BoxFit.scaleDown, alignment: Alignment.centerLeft,
                      child: Text(formatMinutes(activityList[index].value),
                        style: robotoBold.copyWith(fontSize: Dimensions.fontSizeLarge, color: activityList[index].color),
                        maxLines: 1,
                      ),
                    ),
                  ]),
                );
              },
            ),
          ]),
        );
      }
    );
  }

  String formatMinutes(int minutes) {
    if (minutes < 60) {
      return '$minutes ${'min'.tr}';
    } else {
      double hours = minutes / 60;
      return '${hours.toStringAsFixed(hours % 1 == 0 ? 0 : 1)} ${'hour'.tr}';
    }
  }
}

class ActivityModel {
  final String title;
  final int value;
  final Color color;
  final IconData icon;
  ActivityModel({required this.title, required this.value, required this.color, required this.icon});
}
