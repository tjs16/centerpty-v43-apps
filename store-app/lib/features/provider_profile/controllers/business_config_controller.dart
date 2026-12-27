import 'package:get/get.dart';
import 'package:sixam_mart_store/features/provider_profile/domain/models/business_schedule_model.dart';
import 'package:sixam_mart_store/features/provider_profile/domain/models/business_config_model.dart';
import 'package:sixam_mart_store/features/provider_profile/domain/services/business_config_service_interface.dart';

class BusinessConfigController extends GetxController implements GetxService {
  final BusinessConfigServiceInterface businessConfigServiceInterface;
  BusinessConfigController({required this.businessConfigServiceInterface});

  /// The `day` values the API takes (0 = Sunday … 6 = Saturday), in the design's row order.
  static const List<int> weekDays = [6, 0, 1, 2, 3, 4, 5];

  List<BusinessScheduleModel>? _schedules;
  List<BusinessScheduleModel>? get schedules => _schedules;

  bool? _storeSpecificHours;
  bool? get storeSpecificHours => _storeSpecificHours;

  bool _isUpdatingStoreSpecificHours = false;
  bool get isUpdatingStoreSpecificHours => _isUpdatingStoreSpecificHours;

  bool _isSaving = false;
  bool get isSaving => _isSaving;

  int? _deletingId;
  int? get deletingId => _deletingId;

  List<BusinessScheduleModel> schedulesOf(int day) {
    final List<BusinessScheduleModel> daySchedules = (_schedules ?? []).where((schedule) => schedule.day == day).toList();
    daySchedules.sort((a, b) => (a.openingTime ?? '').compareTo(b.openingTime ?? ''));
    return daySchedules;
  }

  Future<void> getBusinessConfig() async {
    BusinessConfigModel? config = await businessConfigServiceInterface.getBusinessConfig();
    if(config != null) {
      _schedules = config.schedules;
      _storeSpecificHours = config.storeSpecificHours;
    }else {
      _schedules ??= [];
    }
    update();
  }

  /// Flips the switch at once and puts it back if the save fails.
  Future<void> setStoreSpecificHours(bool value) async {
    if(_isUpdatingStoreSpecificHours) {
      return;
    }
    final bool? previous = _storeSpecificHours;
    _storeSpecificHours = value;
    _isUpdatingStoreSpecificHours = true;
    update();
    bool isSuccess = await businessConfigServiceInterface.updateStoreSpecificHours(value);
    if(!isSuccess) {
      _storeSpecificHours = previous;
    }
    _isUpdatingStoreSpecificHours = false;
    update();
  }

  /// Re-reads the list after a save, since the new slot's id comes from the server.
  Future<bool> addSchedule({required int day, required String openingTime, required String closingTime}) async {
    _isSaving = true;
    update();
    bool isSuccess = await businessConfigServiceInterface.addSchedule(day: day, openingTime: openingTime, closingTime: closingTime);
    if(isSuccess) {
      await getBusinessConfig();
    }
    _isSaving = false;
    update();
    return isSuccess;
  }

  Future<void> deleteSchedule(int scheduleId) async {
    _deletingId = scheduleId;
    update();
    bool isSuccess = await businessConfigServiceInterface.deleteSchedule(scheduleId);
    if(isSuccess) {
      _schedules?.removeWhere((schedule) => schedule.id == scheduleId);
    }
    _deletingId = null;
    update();
  }

}
