import 'package:sixam_mart_store/features/provider_profile/domain/models/business_config_model.dart';
import 'package:sixam_mart_store/interface/repository_interface.dart';

abstract class BusinessConfigRepositoryInterface implements RepositoryInterface {
  Future<BusinessConfigModel?> getBusinessConfig();
  Future<bool> addSchedule({required int day, required String openingTime, required String closingTime});
  Future<bool> deleteSchedule(int scheduleId);
  Future<bool> updateStoreSpecificHours(bool value);
}
