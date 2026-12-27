import 'dart:async';
import 'package:geolocator/geolocator.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sixam_mart_delivery/api/api_checker.dart';
import 'package:sixam_mart_delivery/api/api_client.dart';
import 'package:sixam_mart_delivery/api/api_response_extension.dart';
import 'package:sixam_mart_delivery/common/models/response_model.dart';
import 'package:sixam_mart_delivery/features/address/domain/models/record_location_body_model.dart';
import 'package:sixam_mart_delivery/features/profile/domain/models/profile_model.dart';
import 'package:sixam_mart_delivery/features/profile/domain/repositories/profile_repository_interface.dart';
import 'package:sixam_mart_delivery/helper/pusher_helper.dart';
import 'package:sixam_mart_delivery/helper/zone_boundary.dart';
import 'package:sixam_mart_delivery/util/app_constants.dart';

class ProfileRepository implements ProfileRepositoryInterface {
  final ApiClient apiClient;
  final SharedPreferences sharedPreferences;
  ProfileRepository({required this.apiClient, required this.sharedPreferences});

  @override
  Future<ProfileModel?> getProfileInfo() async {
    ProfileModel? profileModel;
    Response response = await apiClient.getData(AppConstants.profileUri + _getUserToken());
    if (response.statusCode == 200) {
      profileModel = ProfileModel.fromJson(response.content);
    }
    return profileModel;
  }

  @override
  Future<ResponseModel> updateProfile(ProfileModel userInfoModel, XFile? data, String token) async {
    ResponseModel responseModel;
    Map<String, String> fields = {};
    fields.addAll(<String, String>{
      '_method': 'put', 'f_name': userInfoModel.fName!, 'l_name': userInfoModel.lName!,
      'email': userInfoModel.email!, 'token': _getUserToken()
    });
    Response response = await apiClient.postMultipartData(AppConstants.updateProfileUri, fields, [MultipartBody('image', data)], handleError: false);
    if (response.statusCode == 200) {
      responseModel = ResponseModel(true, response.apiMessage);
    } else {
      responseModel = ResponseModel(false, response.statusText);
    }
    return responseModel;
  }

  @override
  Future<ResponseModel> updateActiveStatus() async {
    ResponseModel responseModel;
    Response response = await apiClient.postData(AppConstants.activeStatusUri, {'token': _getUserToken()}, handleError: false);
    if (response.statusCode == 200) {
      responseModel = ResponseModel(true, response.apiMessage);
    } else {
      responseModel = ResponseModel(false, response.statusText);
    }
    return responseModel;
  }

  @override
  Future<bool> recordWebSocketLocation(RecordLocationBodyModel recordLocationBody, String zoneId) async {
    recordLocationBody.token = _getUserToken();
    // The whole body, so the websocket carries the same fix the REST endpoint would have had rather
    // than a hand-picked three fields of it.
    recordLocationBody.zoneId = recordLocationBody.zoneId ?? zoneId;
    return PusherHelper.recordLocationViaPusher(recordLocationBody);
  }

  /// A `record-location` post still out. [AppConstants.locationPostTimeout] frees the caller, not
  /// the request — `http` cannot cancel one — so nothing new is posted until it has landed, and two
  /// posts never overlap.
  Future<Response>? _recordInFlight;

  @override
  Future<Response> recordLocation(RecordLocationBodyModel recordLocationBody, String zoneId) {
    if(_recordInFlight != null) {
      return Future<Response>.value(const Response(statusCode: 1, statusText: ApiClient.noInternetMessage));
    }

    recordLocationBody.token = _getUserToken();
    // No snackbar: this runs every few seconds and a failure is retried on the next tick. The
    // caller reads the status itself. A rejected session still signs the driver out, as it did
    // when the error was handled for us.
    final Future<Response> request = apiClient.postData(AppConstants.recordLocationUri, recordLocationBody.toJson(), handleError: false)
        .then((Response response) {
          if(response.statusCode == 401) ApiChecker.checkApi(response);
          return response;
        });
    _recordInFlight = request;
    request.whenComplete(() {
      if(identical(_recordInFlight, request)) _recordInFlight = null;
    });
    return request.timeout(AppConstants.locationPostTimeout, onTimeout: () => const Response(statusCode: 1, statusText: ApiClient.noInternetMessage));
  }

  @override
  Future<String> getZoneId(Position locationResult) async {
    final ZoneBoundary? known = ZoneBoundary.read(sharedPreferences);
    if(known != null && known.contains(locationResult.latitude, locationResult.longitude)) {
      return known.zoneId;
    }

    Response response = await apiClient.getData(
      "${AppConstants.getZoneId}?token=${_getUserToken()}&lat=${locationResult.latitude}&lng=${locationResult.longitude}",
      handleError: false,
    );

    String zoneId = "";
    if (response.statusCode == 200) {
      final dynamic id = response.contentObject?['id'];
      if (id != null) {
        zoneId = id.toString();
        sharedPreferences.setString(AppConstants.cacheZoneId, zoneId);
        apiClient.updateHeader(_getUserToken(), sharedPreferences.getString(AppConstants.languageCode), zoneId: zoneId);

        final ZoneBoundary? boundary = ZoneBoundary.fromZonePayload(
          zoneId, response.contentObject,
          atLatitude: locationResult.latitude, atLongitude: locationResult.longitude,
        );

        if(boundary != null) {
          await boundary.write(sharedPreferences);
        } else {
          await ZoneBoundary.clear(sharedPreferences);
        }
      }
    }
    return zoneId;
  }

  @override
  Future<ResponseModel> deleteDriver() async {
    ResponseModel responseModel;
    Response response = await apiClient.deleteData(AppConstants.driverRemoveUri + _getUserToken(), handleError: false);
    if (response.statusCode == 200) {
      responseModel = ResponseModel(true, 'your_account_remove_successfully'.tr);
    }else {
      responseModel = ResponseModel(false, response.statusText);
    }
    return responseModel;
  }

  String _getUserToken() {
    return sharedPreferences.getString(AppConstants.token) ?? "";
  }

  @override
  Future<Response> getProfileLevelInfo() async {
    return apiClient.getData('${AppConstants.getProfileLevel}?token=${_getUserToken()}');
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