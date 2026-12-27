import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:sixam_mart_store/api/api_client.dart';
import 'package:sixam_mart_store/api/api_response.dart';
import 'package:sixam_mart_store/features/provider_profile/domain/models/managed_store_model.dart';
import 'package:sixam_mart_store/features/provider_profile/domain/models/store_plan_model.dart';
import 'package:sixam_mart_store/features/provider_profile/domain/models/managed_store_details_model.dart';
import 'package:sixam_mart_store/features/provider_profile/domain/models/store_wallet_model.dart';
import 'package:sixam_mart_store/features/provider_profile/domain/repositories/store_management_repository_interface.dart';
import 'package:sixam_mart_store/util/app_constants.dart';

class StoreManagementRepository implements StoreManagementRepositoryInterface {
  final ApiClient apiClient;
  StoreManagementRepository({required this.apiClient});

  @override
  Future<ManagedStoreListModel?> getStoreList({required String type, required String search, required int offset}) async {
    ManagedStoreListModel? storeList;
    Response response = await apiClient.getData(
      '${AppConstants.storeManagementListUri}?type=$type&search=${Uri.encodeQueryComponent(search)}&limit=25&offset=$offset',
    );
    if(response.statusCode == 200) {
      final List<ManagedStoreModel> stores = [];
      final dynamic rows = response.contentMap['stores'];
      if(rows is List) {
        for(final store in rows) {
          stores.add(ManagedStoreModel.fromJson(store));
        }
      }
      storeList = ManagedStoreListModel(stores: stores, pagination: response.pagination);
    }
    return storeList;
  }

  /// `PUT business/stores/active` toggles; the reply is the state it landed on.
  @override
  Future<bool?> toggleStoreActive(int storeId) async {
    Response response = await apiClient.putData(AppConstants.storeManagementActiveUri, {'store_id': storeId});
    if(response.statusCode == 200) {
      final dynamic active = response.contentMap['active'];
      return active == true || active == 1 || active == '1';
    }
    return null;
  }

  @override
  Future<bool> deleteStore(int storeId) async {
    Response response = await apiClient.postData(AppConstants.storeManagementDeleteUri, {'_method': 'delete', 'store_id': storeId});
    return response.statusCode == 200;
  }

  /// `module_id` because the store does not exist yet.
  @override
  Future<StorePlanModel?> getStorePlan(int moduleId) async {
    Response response = await apiClient.getData('${AppConstants.storeManagementPlanUri}?module_id=$moduleId');
    if(response.statusCode == 200) {
      return StorePlanModel.fromJson(response.contentMap);
    }
    return null;
  }

  /// One call: the details and the business model together. Nothing is created when the plan is refused.
  @override
  Future<Response> addStore(Map<String, String> body, {XFile? logo, XFile? cover, XFile? tinCertificate}) async {
    return await apiClient.postMultipartData(
      AppConstants.storeManagementAddUri, body,
      [MultipartBody('logo', logo), MultipartBody('cover_photo', cover)],
      multipartDocument: tinCertificate != null ? [MultipartDocument('tin_certificate_image', tinCertificate)] : null,
      headers: {...apiClient.getHeader(), 'Accept': 'application/json'},
      repeatedFields: _pickupZoneFields(body),
    );
  }

  /// A rental store's pickup zones travel in the body as a comma list under `pickup_zones` (a map can't
  /// repeat a key). They leave it here and go out as one `pickup_zones[]` field per zone id.
  List<MapEntry<String, String>> _pickupZoneFields(Map<String, String> body) {
    final String? zoneIds = body.remove('pickup_zones');
    if(zoneIds == null || zoneIds.isEmpty) {
      return const [];
    }
    return [for(final String zoneId in zoneIds.split(',')) MapEntry('pickup_zones[]', zoneId)];
  }

  @override
  Future<ManagedStoreDetailsModel?> getStoreDetails(int storeId) async {
    Response response = await apiClient.getData('${AppConstants.storeManagementDetailsUri}?store_id=$storeId');
    if(response.statusCode == 200) {
      return ManagedStoreDetailsModel.fromJson(response.contentMap);
    }
    return null;
  }

  /// `POST business/stores/plan` (3.6): the business model for a store that already exists —
  /// the retry after a gateway payment failed, so the store is not created a second time.
  @override
  Future<Response> chooseStorePlan(Map<String, String> body) async {
    return await apiClient.postData(
      AppConstants.storeManagementPlanUri, body, handleError: true,
      headers: {...apiClient.getHeader(), 'Accept': 'application/json'},
    );
  }

  /// `store_id` is required: without it the server reads 0 and answers 404.
  @override
  Future<StoreWalletModel?> getStoreWallet(int storeId) async {
    Response response = await apiClient.getData('${AppConstants.storeWalletUri}?store_id=$storeId');
    if(response.statusCode == 200) {
      return StoreWalletModel.fromJson(response.contentMap);
    }
    return null;
  }

  /// Same body as the add call plus `store_id`; files only when replaced. Editing a denied
  /// store sends it back for review, so the reply's `approval_status` is the new state.
  @override
  Future<Response> updateStore(Map<String, String> body, {XFile? logo, XFile? cover, XFile? tinCertificate}) async {
    return await apiClient.postMultipartData(
      AppConstants.storeManagementUpdateUri, body,
      [MultipartBody('logo', logo), MultipartBody('cover_photo', cover)],
      multipartDocument: tinCertificate != null ? [MultipartDocument('tin_certificate_image', tinCertificate)] : null,
      headers: {...apiClient.getHeader(), 'Accept': 'application/json'},
      repeatedFields: _pickupZoneFields(body),
    );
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
