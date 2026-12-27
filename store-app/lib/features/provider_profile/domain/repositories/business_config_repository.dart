import 'package:get/get.dart';
import 'package:sixam_mart_store/api/api_client.dart';
import 'package:sixam_mart_store/api/api_response.dart';
import 'package:sixam_mart_store/features/provider_profile/domain/models/business_config_model.dart';
import 'package:sixam_mart_store/features/provider_profile/domain/repositories/business_config_repository_interface.dart';
import 'package:sixam_mart_store/util/app_constants.dart';

class BusinessConfigRepository implements BusinessConfigRepositoryInterface {
  final ApiClient apiClient;
  BusinessConfigRepository({required this.apiClient});

  /// `GET business/config` — the opening hours are its `schedules`, the override switch is `store_specific_hours`.
  @override
  Future<BusinessConfigModel?> getBusinessConfig() async {
    Response response = await apiClient.getData(AppConstants.businessConfigUri);
    if(response.statusCode == 200) {
      return BusinessConfigModel.fromJson(response.contentMap);
    }
    return null;
  }

  /// TODO: dummy request body — `PUT business/config` is listed in the API access doc, but its body is not
  /// documented. `store_specific_hours` as a 1/0 flag is assumed; confirm the key, the value type, and that
  /// sending it alone does not clear the other config fields, once the real API lands.
  @override
  Future<bool> updateStoreSpecificHours(bool value) async {
    Response response = await apiClient.putData(AppConstants.businessConfigUri, {'store_specific_hours': value ? 1 : 0});
    return response.statusCode == 200;
  }

  /// Times go up as `H:i:s`; an overlap with a saved slot is refused with `400 {"code": "time"}`.
  @override
  Future<bool> addSchedule({required int day, required String openingTime, required String closingTime}) async {
    Response response = await apiClient.postData(AppConstants.businessConfigScheduleUri, {
      'day': day, 'opening_time': '$openingTime:00', 'closing_time': '$closingTime:00',
    });
    return response.statusCode == 200;
  }

  @override
  Future<bool> deleteSchedule(int scheduleId) async {
    Response response = await apiClient.postData(AppConstants.businessConfigScheduleUri, {'_method': 'delete', 'schedule_id': scheduleId});
    return response.statusCode == 200;
  }

  @override
  Future add(value) {
    throw UnimplementedError();
  }

  @override
  Future delete(int? id) {
    throw UnimplementedError();
  }

  @override
  Future get(int? id) {
    throw UnimplementedError();
  }

  @override
  Future getList() {
    throw UnimplementedError();
  }

  @override
  Future update(Map<String, dynamic> body) {
    throw UnimplementedError();
  }

}
