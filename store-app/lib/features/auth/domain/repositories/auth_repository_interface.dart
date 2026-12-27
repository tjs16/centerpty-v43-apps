import 'package:sixam_mart_store/api/api_client.dart';
import 'package:sixam_mart_store/features/business/domain/models/package_model.dart';
import 'package:sixam_mart_store/interface/repository_interface.dart';
import 'dart:async';
import 'package:image_picker/image_picker.dart';

abstract class AuthRepositoryInterface implements RepositoryInterface {
  Future<dynamic> login(String? email, String password, String type);
  Future<dynamic> registerRestaurant(Map<String, String> data, XFile? logo, XFile? cover, List<MultipartDocument> tinFiles);
  Future<dynamic> sendVendorRegistrationOtp(Map<String, String> data, XFile? image);
  Future<dynamic> registerVendor(Map<String, String> data, XFile? image);
  Future<dynamic> updateToken();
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
  Future<dynamic> toggleStoreClosedStatus();
  Future<bool> saveIsStoreRegistration(bool status);
  bool getIsStoreRegistration();
  Future<bool> saveProviderGreetingShown();
  bool isProviderGreetingShown();
  Future<bool> saveStoreWelcomeShown(int storeId);
  bool isStoreWelcomeShown(int storeId);
  String getModuleType();
  void setModuleType(String type);
  Future<bool> saveUserRoles(List<String> roles);
  List<String> getUserRoles();
  Future<PackageModel?> getPackageList({int? moduleId});
}