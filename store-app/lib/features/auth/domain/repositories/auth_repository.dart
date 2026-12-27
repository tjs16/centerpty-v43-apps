import 'dart:async';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sixam_mart_store/api/api_client.dart';
import 'package:sixam_mart_store/api/api_response.dart';
import 'package:sixam_mart_store/features/auth/domain/repositories/auth_repository_interface.dart';
import 'package:sixam_mart_store/features/business/domain/models/package_model.dart';
import 'package:sixam_mart_store/util/app_constants.dart';

class AuthRepository implements AuthRepositoryInterface {
  final ApiClient apiClient;
  final SharedPreferences sharedPreferences;
  AuthRepository({required this.apiClient, required this.sharedPreferences});

  @override
  Future<Response> login(String? email, String password, String type) async {
    return await apiClient.postData(AppConstants.loginUri, {"email": email, "password": password, 'vendor_type': type}, handleError: false);
  }

  @override
  Future<Response> registerRestaurant(Map<String, String> data, XFile? logo, XFile? cover, List<MultipartDocument> tinFiles) async {
    return await apiClient.postMultipartData(AppConstants.restaurantRegisterUri, data, [MultipartBody('logo', logo), MultipartBody('cover_photo', cover)], multipartDocument: tinFiles);
  }

  /// Both sign-up calls carry the owner's profile photo as `image`, so they go up as
  /// multipart, and ask for JSON so a rejected form answers with its field errors.
  @override
  Future<Response> sendVendorRegistrationOtp(Map<String, String> data, XFile? image) async {
    return await apiClient.postMultipartData(
      AppConstants.vendorRegisterSendOtpUri, data, [MultipartBody('image', image)],
      headers: {...apiClient.getHeader(), 'Accept': 'application/json'},
    );
  }

  @override
  Future<Response> registerVendor(Map<String, String> data, XFile? image) async {
    return await apiClient.postMultipartData(
      AppConstants.restaurantRegisterUri, data, [MultipartBody('image', image)],
      headers: {...apiClient.getHeader(), 'Accept': 'application/json'},
    );
  }

  @override
  Future<Response> updateToken() async {
    String? deviceToken;
    if (GetPlatform.isIOS) {
      FirebaseMessaging.instance.setForegroundNotificationPresentationOptions(alert: true, badge: true, sound: true);
      NotificationSettings settings = await FirebaseMessaging.instance.requestPermission(
        alert: true, announcement: false, badge: true, carPlay: false,
        criticalAlert: false, provisional: false, sound: true,
      );
      if(settings.authorizationStatus == AuthorizationStatus.authorized) {
        deviceToken = await _saveDeviceToken();
      }
    }else {
      deviceToken = await _saveDeviceToken();
    }
    if(!GetPlatform.isWeb) {
      FirebaseMessaging.instance.subscribeToTopic(AppConstants.topic);
      final String? zoneTopic = _zoneTopic();
      if(zoneTopic != null) {
        FirebaseMessaging.instance.subscribeToTopic(zoneTopic);
      }
      FirebaseMessaging.instance.subscribeToTopic(AppConstants.maintenanceModeTopic);
    }
    return await apiClient.postData(AppConstants.tokenUri, {"_method": "put", "token": getUserToken(), "fcm_token": deviceToken}, handleError: false);
  }

  /// The saved zone topic, or null when there is none worth using. A vendor at business level
  /// has no store and so no zone: the login sends no `zone_wise_topic` and '' is saved, which
  /// Firebase refuses (a topic must be non-empty and match `[a-zA-Z0-9-_.~%]+`).
  String? _zoneTopic() {
    final String? topic = sharedPreferences.getString(AppConstants.zoneTopic);
    return (topic != null && RegExp(r'^[a-zA-Z0-9\-_.~%]{1,900}$').hasMatch(topic)) ? topic : null;
  }

  Future<String?> _saveDeviceToken() async {
    String? deviceToken = '';
    if(!GetPlatform.isWeb) {
      deviceToken = (await FirebaseMessaging.instance.getToken())!;
    }
    if (kDebugMode) {
      print('-----Device Token----- $deviceToken');
    }
    return deviceToken;
  }

  @override
  Future<bool> saveUserToken(String token, String zoneTopic, String type) async {
    apiClient.updateHeader(token, sharedPreferences.getString(AppConstants.languageCode), null, type);
    sharedPreferences.setString(AppConstants.zoneTopic, zoneTopic);
    sharedPreferences.setString(AppConstants.type, type);
    return await sharedPreferences.setString(AppConstants.token, token);
  }

  @override
  String getUserToken() {
    return sharedPreferences.getString(AppConstants.token) ?? "";
  }

  @override
  bool isLoggedIn() {
    return sharedPreferences.containsKey(AppConstants.token);
  }

  @override
  Future<bool> clearSharedData() async {
    if(!GetPlatform.isWeb) {
      apiClient.postData(AppConstants.tokenUri, {"_method": "put", "token": getUserToken(), "fcm_token": '@'}, handleError: false);
      final String? zoneTopic = _zoneTopic();
      if(zoneTopic != null) {
        FirebaseMessaging.instance.unsubscribeFromTopic(zoneTopic);
      }
    }
    await sharedPreferences.remove(AppConstants.token);
    await sharedPreferences.remove(AppConstants.userAddress);
    await sharedPreferences.remove(AppConstants.type);
    await sharedPreferences.remove(AppConstants.moduleType);
    await sharedPreferences.remove(AppConstants.userRoles);
    await apiClient.setStoreId(null);
    return true;
  }

  @override
  Future<void> saveUserNumberAndPassword(String number, String password, String type) async {
    try {
      await sharedPreferences.setString(AppConstants.userPassword, password);
      await sharedPreferences.setString(AppConstants.userNumber, number);
      await sharedPreferences.setString(AppConstants.userType, type);
    } catch (e) {
      rethrow;
    }
  }

  @override
  String getUserNumber() {
    return sharedPreferences.getString(AppConstants.userNumber) ?? "";
  }

  @override
  String getUserPassword() {
    return sharedPreferences.getString(AppConstants.userPassword) ?? "";
  }

  @override
  String getUserType() {
    return sharedPreferences.getString(AppConstants.type) ?? "";
  }

  @override
  bool isNotificationActive() {
    return sharedPreferences.getBool(AppConstants.notification) ?? true;
  }

  @override
  Future<void> setNotificationActive(bool isActive) async{
    if(isActive) {
      updateToken();
    }else {
      if(!GetPlatform.isWeb) {
        apiClient.postData(AppConstants.tokenUri, {"_method": "put", "token": getUserToken(), "fcm_token": '@'}, handleError: false);
        FirebaseMessaging.instance.unsubscribeFromTopic(AppConstants.topic);
        final String? zoneTopic = _zoneTopic();
        if(zoneTopic != null) {
          FirebaseMessaging.instance.unsubscribeFromTopic(zoneTopic);
        }
      }
    }
    sharedPreferences.setBool(AppConstants.notification, isActive);
  }

  @override
  Future<bool> clearUserNumberAndPassword() async {
    await sharedPreferences.remove(AppConstants.userType);
    await sharedPreferences.remove(AppConstants.userPassword);
    return await sharedPreferences.remove(AppConstants.userNumber);
  }

  @override
  Future<bool> toggleStoreClosedStatus() async {
    Response response = await apiClient.postData(AppConstants.updateVendorStatusUri, {});
    return (response.statusCode == 200);
  }

  @override
  Future<bool> saveIsStoreRegistration(bool status) async {
    return await sharedPreferences.setBool(AppConstants.isStoreRegister, status);
  }

  @override
  bool getIsStoreRegistration() {
    return sharedPreferences.getBool(AppConstants.isStoreRegister) ?? false;
  }

  /// Kept across logouts, so the greeting appears only once per install.
  @override
  Future<bool> saveProviderGreetingShown() async {
    return await sharedPreferences.setBool(AppConstants.providerGreetingShown, true);
  }

  @override
  bool isProviderGreetingShown() {
    return sharedPreferences.getBool(AppConstants.providerGreetingShown) ?? false;
  }

  /// The stores whose "your store is active" banner has been seen, kept per store id.
  @override
  Future<bool> saveStoreWelcomeShown(int storeId) async {
    final List<String> ids = sharedPreferences.getStringList(AppConstants.storeWelcomeShownIds) ?? [];
    if(ids.contains(storeId.toString())) {
      return true;
    }
    return await sharedPreferences.setStringList(AppConstants.storeWelcomeShownIds, [...ids, storeId.toString()]);
  }

  @override
  bool isStoreWelcomeShown(int storeId) {
    return (sharedPreferences.getStringList(AppConstants.storeWelcomeShownIds) ?? []).contains(storeId.toString());
  }

  @override
  Future<PackageModel?> getPackageList({int? moduleId}) async {
    PackageModel? packageModel;
    Response response = await apiClient.getData('${AppConstants.restaurantPackagesUri}?module_id=$moduleId');
    if(response.statusCode == 200) {
      packageModel = PackageModel.fromJson(response.contentMap);
    }
    return packageModel;
  }

  @override
  String getModuleType() {
    return sharedPreferences.getString(AppConstants.moduleType) ?? "";
  }

  @override
  void setModuleType(String type) {
    sharedPreferences.setString(AppConstants.moduleType, type);
  }

  @override
  Future<bool> saveUserRoles(List<String> roles) async {
    return await sharedPreferences.setStringList(AppConstants.userRoles, roles);
  }

  @override
  List<String> getUserRoles() {
    return sharedPreferences.getStringList(AppConstants.userRoles) ?? [];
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
  Future update(Map<String, dynamic> body) {
    throw UnimplementedError();
  }

  @override
  Future getList() {
    throw UnimplementedError();
  }

}