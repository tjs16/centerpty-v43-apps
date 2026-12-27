import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:sixam_mart_store/features/provider_profile/domain/models/managed_store_model.dart';
import 'package:sixam_mart_store/features/provider_profile/domain/models/store_plan_model.dart';
import 'package:sixam_mart_store/features/provider_profile/domain/models/managed_store_details_model.dart';
import 'package:sixam_mart_store/features/provider_profile/domain/models/store_wallet_model.dart';
import 'package:sixam_mart_store/interface/repository_interface.dart';

abstract class StoreManagementRepositoryInterface implements RepositoryInterface {
  Future<ManagedStoreListModel?> getStoreList({required String type, required String search, required int offset});
  Future<bool?> toggleStoreActive(int storeId);
  Future<bool> deleteStore(int storeId);
  Future<StorePlanModel?> getStorePlan(int moduleId);
  Future<Response> addStore(Map<String, String> body, {XFile? logo, XFile? cover, XFile? tinCertificate});
  Future<ManagedStoreDetailsModel?> getStoreDetails(int storeId);
  Future<StoreWalletModel?> getStoreWallet(int storeId);
  Future<Response> chooseStorePlan(Map<String, String> body);
  Future<Response> updateStore(Map<String, String> body, {XFile? logo, XFile? cover, XFile? tinCertificate});
}
