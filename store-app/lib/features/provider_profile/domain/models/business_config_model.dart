import 'package:sixam_mart_store/features/provider_profile/domain/models/business_schedule_model.dart';

/// `GET business/config`: the common opening hours and whether stores may override them.
class BusinessConfigModel {
  final List<BusinessScheduleModel> schedules;
  final bool storeSpecificHours;

  BusinessConfigModel({required this.schedules, required this.storeSpecificHours});

  factory BusinessConfigModel.fromJson(Map<String, dynamic> json) {
    final List<BusinessScheduleModel> schedules = [];
    final dynamic rows = json['schedules'];
    if(rows is List) {
      for(final dynamic schedule in rows) {
        schedules.add(BusinessScheduleModel.fromJson(Map<String, dynamic>.from(schedule)));
      }
    }
    final dynamic flag = json['store_specific_hours'];
    return BusinessConfigModel(
      schedules: schedules,
      storeSpecificHours: flag == true || flag == 1 || flag == '1',
    );
  }
}
