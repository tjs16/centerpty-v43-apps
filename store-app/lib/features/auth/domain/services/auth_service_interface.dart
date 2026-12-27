import 'dart:async';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:sixam_mart_store/api/api_client.dart';
import 'package:sixam_mart_store/common/models/response_model.dart';
import 'package:sixam_mart_store/features/business/domain/models/package_model.dart';

abstract class AuthServiceInterface {
  Future<Response> login(String? email, String password, String type);
  Future<Response> registerRestaurant(Map<String, String> data, XFile? logo, XFile? cover, List<MultipartDocument> tinFiles);
  Future<Response> sendVendorRegistrationOtp(Map<String, String> data, XFile? image);
  Future<Response> registerVendor(Map<String, String> data, XFile? image);
  Future<Response> updateToken();
  Future<bool> saveUserToken(String token, String zoneTopic, String type);
  String getUserToken();
  bool isLoggedIn();
  Future<bool> clearSharedData();
  Future<void> saveUserNumberAndPassword(String number, String password, String type);
  String getUserNumber();
  String getUserPassword();
  String getUserType();
  bool isNotificationActive();
  Future<void> setNotificationActive(bool isActive);
  Future<bool> clearUserNumberAndPassword();
  Future<bool> toggleStoreClosedStatus();
  Future<bool> saveIsStoreRegistration(bool status);
  bool getIsStoreRegistration();
  Future<bool> saveProviderGreetingShown();
  bool isProviderGreetingShown();
  Future<bool> saveStoreWelcomeShown(int storeId);
  bool isStoreWelcomeShown(int storeId);
  Future<ResponseModel?> manageLogin(Response response, String type);
  Future<PackageModel?> getPackageList({int? moduleId});
  String getModuleType();
  void setModuleType(String type);
  Future<bool> saveUserRoles(List<String> roles);
  List<String> getUserRoles();
}