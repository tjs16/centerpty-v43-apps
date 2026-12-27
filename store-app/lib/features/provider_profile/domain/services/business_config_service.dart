import 'package:sixam_mart_store/features/provider_profile/domain/models/business_config_model.dart';
import 'package:sixam_mart_store/features/provider_profile/domain/repositories/business_config_repository_interface.dart';
import 'package:sixam_mart_store/features/provider_profile/domain/services/business_config_service_interface.dart';

class BusinessConfigService implements BusinessConfigServiceInterface {
  final BusinessConfigRepositoryInterface businessConfigRepositoryInterface;
  BusinessConfigService({required this.businessConfigRepositoryInterface});

  @override
  Future<BusinessConfigModel?> getBusinessConfig() async {
    return await businessConfigRepositoryInterface.getBusinessConfig();
  }

  @override
  Future<bool> addSchedule({required int day, required String openingTime, required String closingTime}) async {
    return await businessConfigRepositoryInterface.addSchedule(day: day, openingTime: openingTime, closingTime: closingTime);
  }

  @override
  Future<bool> deleteSchedule(int scheduleId) async {
    return await businessConfigRepositoryInterface.deleteSchedule(scheduleId);
  }

  @override
  Future<bool> updateStoreSpecificHours(bool value) async {
    return await businessConfigRepositoryInterface.updateStoreSpecificHours(value);
  }

}
