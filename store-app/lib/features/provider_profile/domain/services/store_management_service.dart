import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:sixam_mart_store/features/provider_profile/domain/models/managed_store_model.dart';
import 'package:sixam_mart_store/features/provider_profile/domain/models/store_plan_model.dart';
import 'package:sixam_mart_store/features/provider_profile/domain/models/managed_store_details_model.dart';
import 'package:sixam_mart_store/features/provider_profile/domain/models/store_wallet_model.dart';
import 'package:sixam_mart_store/features/provider_profile/domain/repositories/store_management_repository_interface.dart';
import 'package:sixam_mart_store/features/provider_profile/domain/services/store_management_service_interface.dart';

class StoreManagementService implements StoreManagementServiceInterface {
  final StoreManagementRepositoryInterface storeManagementRepositoryInterface;
  StoreManagementService({required this.storeManagementRepositoryInterface});

  @override
  Future<ManagedStoreListModel?> getStoreList({required String type, required String search, required int offset}) async {
    return await storeManagementRepositoryInterface.getStoreList(type: type, search: search, offset: offset);
  }

  @override
  Future<bool?> toggleStoreActive(int storeId) async {
    return await storeManagementRepositoryInterface.toggleStoreActive(storeId);
  }

  @override
  Future<bool> deleteStore(int storeId) async {
    return await storeManagementRepositoryInterface.deleteStore(storeId);
  }

  @override
  Future<StorePlanModel?> getStorePlan(int moduleId) async {
    return await storeManagementRepositoryInterface.getStorePlan(moduleId);
  }

  @override
  Future<Response> addStore(Map<String, String> body, {XFile? logo, XFile? cover, XFile? tinCertificate}) async {
    return await storeManagementRepositoryInterface.addStore(body, logo: logo, cover: cover, tinCertificate: tinCertificate);
  }

  @override
  Future<ManagedStoreDetailsModel?> getStoreDetails(int storeId) async {
    return await storeManagementRepositoryInterface.getStoreDetails(storeId);
  }

  @override
  Future<Response> chooseStorePlan(Map<String, String> body) async {
    return await storeManagementRepositoryInterface.chooseStorePlan(body);
  }

  @override
  Future<StoreWalletModel?> getStoreWallet(int storeId) async {
    return await storeManagementRepositoryInterface.getStoreWallet(storeId);
  }

  @override
  Future<Response> updateStore(Map<String, String> body, {XFile? logo, XFile? cover, XFile? tinCertificate}) async {
    return await storeManagementRepositoryInterface.updateStore(body, logo: logo, cover: cover, tinCertificate: tinCertificate);
  }

}
