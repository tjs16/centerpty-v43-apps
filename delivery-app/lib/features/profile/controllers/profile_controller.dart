import 'package:sixam_mart_delivery/api/api_response_extension.dart';
import 'package:sixam_mart_delivery/common/models/response_model.dart';
import 'package:sixam_mart_delivery/features/auth/controllers/auth_controller.dart';
import 'package:sixam_mart_delivery/features/profile/domain/models/level_model.dart';
import 'package:sixam_mart_delivery/features/address/domain/models/record_location_body_model.dart';
import 'package:sixam_mart_delivery/features/profile/domain/models/profile_model.dart';
import 'package:sixam_mart_delivery/helper/pusher_helper.dart';
import 'package:sixam_mart_delivery/helper/route_helper.dart';
import 'package:sixam_mart_delivery/common/widgets/custom_snackbar_widget.dart';
import 'package:sixam_mart_delivery/helper/rider_location_sender.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:sixam_mart_delivery/features/profile/domain/services/profile_service_interface.dart';

class ProfileController extends GetxController implements GetxService {
  final ProfileServiceInterface profileServiceInterface;
  ProfileController({required this.profileServiceInterface});

  ProfileModel? _profileModel;
  ProfileModel? get profileModel => _profileModel;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  XFile? _pickedFile;
  XFile? get pickedFile => _pickedFile;

  /// Read through to [RiderLocationSender], which is what actually sends. A copy kept here only
  /// refreshed when this controller happened to ask, which is how the driver's marker went stale
  /// while reporting was working fine.
  RecordLocationBodyModel? get recordLocationBody => RiderLocationSender.instance.lastSent;

  bool _backgroundNotification = true;
  bool get backgroundNotification => _backgroundNotification;

  LevelModel? _levelModel;
  LevelModel? get levelModel => _levelModel;

  Future<void> getProfileLevelInfo() async{
    Response response = await profileServiceInterface.getProfileLevelInfo();

    final dynamic content = response.content;

    if(response.statusCode == 200 && content is Map<String, dynamic>){
      _levelModel = LevelModel(data: Data.fromJson(content));
    }
    update();
  }

  Future<ProfileModel?>  getProfile() async {
    ProfileModel? profileModel = await profileServiceInterface.getProfileInfo();
    if (profileModel != null) {
      _profileModel = profileModel;

      // New requests arrive on the notification channel, which this dials.
      PusherHelper.connectNotificationSocket();

      _syncLocationRecord();
    }
    update();
    return profileModel;
  }

  /// The `active` value location reporting was last started or stopped for. Null before the first
  /// profile, and again after [stopLocationRecord] (logout, a blocked account, a 401), so the first
  /// profile of the next session starts it.
  int? _locationRecordActive;

  /// Starts or stops location reporting when `active` changes, not on every profile refresh. A
  /// refresh used to re-run the permission check, which popped every open dialog, and restart the
  /// reporter, which sent an extra fix. The one repeat is an online driver whose reporter is not
  /// running because permission was refused, so granting it later still gets them reporting.
  void _syncLocationRecord() {
    final int? active = _profileModel?.active;
    if(active == 1) {
      if(_locationRecordActive == 1 && RiderLocationSender.instance.isRunning) return;
      _locationRecordActive = 1;
      profileServiceInterface.checkPermission(() => startLocationRecord());
    } else if(_locationRecordActive != active) {
      RiderLocationSender.instance.stop();
      _locationRecordActive = active;
    }
  }

  Future<bool> updateUserInfo(ProfileModel updateUserModel, String token) async {
    _isLoading = true;
    update();
    ResponseModel responseModel = await profileServiceInterface.updateProfile(updateUserModel, _pickedFile, token);
    _isLoading = false;
    if (responseModel.isSuccess) {
      _profileModel = updateUserModel;
      Get.back();
      showCustomSnackBar(responseModel.message, isError: false);
    } else {
      showCustomSnackBar(responseModel.message, isError: true);
    }
    update();
    return responseModel.isSuccess;
  }

  void pickImage() async {
    _pickedFile = await ImagePicker().pickImage(source: ImageSource.gallery);
    update();
  }

  void initData() {
    _pickedFile = null;
  }

  Future<bool> updateActiveStatus() async {
    ResponseModel responseModel = await profileServiceInterface.updateActiveStatus();
    if (responseModel.isSuccess) {
      Get.back();
      _profileModel!.active = _profileModel!.active == 0 ? 1 : 0;
      showCustomSnackBar(responseModel.message, isError: false);
      _syncLocationRecord();
    } else {
      showCustomSnackBar(responseModel.message, isError: true);
    }
    update();
    return responseModel.isSuccess;
  }

  Future deleteDriver() async {
    _isLoading = true;
    update();
    ResponseModel responseModel = await profileServiceInterface.deleteDriver();
    _isLoading = false;
    if (responseModel.isSuccess) {
      showCustomSnackBar(responseModel.message, isError: false);
      Get.find<AuthController>().clearSharedData();
      stopLocationRecord();
      PusherHelper().pusherDisconnectPusher();
      Get.offAllNamed(RouteHelper.getSignInRoute());
    }else{
      Get.back();
      showCustomSnackBar(responseModel.message, isError: true);
    }
  }

  /// The clock, the fix, the gate and the send all belong to [RiderLocationSender] — including the
  /// timer, which used to live here. Two owners for one feature is why a report could go missing
  /// with nothing in either half looking broken.
  void startLocationRecord() {
    RiderLocationSender.instance.start();
  }

  void stopLocationRecord() {
    RiderLocationSender.instance.stop();
    _locationRecordActive = null;
  }

  void setBackgroundNotificationActive(bool isActive) {
    _backgroundNotification = isActive;
    update();
  }

}