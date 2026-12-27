import 'package:flutter/widgets.dart';
import 'package:geolocator/geolocator.dart';
import 'package:sixam_mart_delivery/util/app_constants.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:sixam_mart_delivery/common/models/response_model.dart';
import 'package:sixam_mart_delivery/features/address/domain/models/record_location_body_model.dart';
import 'package:sixam_mart_delivery/features/home/widgets/location_access_dialog.dart';
import 'package:sixam_mart_delivery/features/profile/domain/models/profile_model.dart';
import 'package:sixam_mart_delivery/features/profile/domain/repositories/profile_repository_interface.dart';
import 'package:geocoding/geocoding.dart' as geo_coding;
import 'package:sixam_mart_delivery/features/profile/domain/services/profile_service_interface.dart';

class ProfileService implements ProfileServiceInterface {
  final ProfileRepositoryInterface profileRepositoryInterface;
  ProfileService({required this.profileRepositoryInterface});

  @override
  Future<ProfileModel?> getProfileInfo() async {
    return await profileRepositoryInterface.getProfileInfo();
  }

  @override
  Future<ResponseModel> updateProfile(ProfileModel userInfoModel, XFile? data, String token) async {
    return await profileRepositoryInterface.updateProfile(userInfoModel, data, token);
  }

  @override
  Future<ResponseModel> updateActiveStatus() async {
    return await profileRepositoryInterface.updateActiveStatus();
  }

  @override
  Future<bool> recordWebSocketLocation(RecordLocationBodyModel recordLocationBody, String zoneId) async {
    return await profileRepositoryInterface.recordWebSocketLocation(recordLocationBody, zoneId );
  }

  @override
  Future<Response> recordLocation(RecordLocationBodyModel recordLocationBody, String zoneId) async {
    return await profileRepositoryInterface.recordLocation(recordLocationBody, zoneId);
  }


  @override
  Future<String> getZoneId(Position locationResult) async {
    return await profileRepositoryInterface.getZoneId(locationResult);
  }

  @override
  Future<ResponseModel> deleteDriver() async {
    return await profileRepositoryInterface.deleteDriver();
  }

  @override
  Future<String> addressPlaceMark(Position locationResult) async {
    String address;
    try{
      List<geo_coding.Placemark> addresses = await geo_coding.Geocoding().placemarkFromCoordinates(locationResult.latitude, locationResult.longitude)
          // The platform geocoder can hang with no answer, and the send lock waits on it: every fix after was dropped.
          .timeout(AppConstants.locationFixTimeout);
      geo_coding.Placemark placeMark = addresses.first;
      address = '${placeMark.name}, ${placeMark.subAdministrativeArea}, ${placeMark.isoCountryCode}';
    }catch(e) {
      address = 'Unknown Location Found';
    }
    return address;
  }

  /// The location dialog [checkPermission] has open, if any. A re-check closes only this one: it
  /// used to pop every open dialog, so a profile refresh dismissed the ride accept and completion
  /// dialogs under the driver's finger.
  int? _permissionDialogId;
  int _permissionDialogCount = 0;
  Route<dynamic>? _permissionDialogRoute;

  @override
  void checkPermission(Function callback) async {
    final LocationPermission permission = await Geolocator.checkPermission();
    final bool needsSettings = permission == LocationPermission.deniedForever || (GetPlatform.isIOS ? false : permission == LocationPermission.whileInUse);

    if(permission != LocationPermission.denied && !needsSettings) {
      _closePermissionDialog();
      callback();
      return;
    }

    // Still not granted and already asking: the open dialog runs this check again when answered.
    if(_permissionDialogId != null) return;

    // Store policy: the disclosure goes before the system prompt, so the prompt is asked from it.
    if(permission == LocationPermission.denied) {
      _showPermissionDialog(() async {
        _closePermissionDialog();
        final LocationPermission perm = await Geolocator.requestPermission();
        if(perm == LocationPermission.deniedForever) await Geolocator.openAppSettings();
        checkPermission(callback);
      });
    }else {
      _showPermissionDialog(() async {
        await Geolocator.openAppSettings();
        Future.delayed(const Duration(seconds: 3), () {
          if(GetPlatform.isAndroid) checkPermission(callback);
        });
      });
    }
  }

  void _showPermissionDialog(Future<void> Function() onConfirm) {
    final int id = ++_permissionDialogCount;
    _permissionDialogId = id;
    _permissionDialogRoute = null;

    Get.dialog(Builder(builder: (context) {
      if(_permissionDialogId == id) _permissionDialogRoute = ModalRoute.of(context);
      return LocationAccessDialog(onConfirm: onConfirm);
    })).whenComplete(() {
      // Dismissed by the driver rather than closed from here.
      if(_permissionDialogId == id) {
        _permissionDialogId = null;
        _permissionDialogRoute = null;
      }
    });
  }

  /// Closes the dialog [_showPermissionDialog] opened, wherever it sits in the stack, and nothing else.
  void _closePermissionDialog() {
    final Route<dynamic>? route = _permissionDialogRoute;
    _permissionDialogId = null;
    _permissionDialogRoute = null;

    final NavigatorState? navigator = route?.navigator;
    if(route == null || navigator == null || !route.isActive) return;
    if(route.isCurrent) {
      navigator.pop();
    } else {
      navigator.removeRoute(route);
    }
  }

  @override
  Future getProfileLevelInfo() {
    return profileRepositoryInterface.getProfileLevelInfo();
  }

}