import 'package:get/get.dart';
import 'package:sixam_mart_store/api/api_client.dart';
import 'package:sixam_mart_store/api/api_response.dart';
import 'package:sixam_mart_store/features/home/domain/models/provider_my_store_model.dart';
import 'package:sixam_mart_store/features/profile/domain/models/profile_model.dart';
import 'package:sixam_mart_store/features/home/domain/repositories/provider_my_stores_repository_interface.dart';
import 'package:sixam_mart_store/util/app_constants.dart';

class ProviderMyStoresRepository implements ProviderMyStoresRepositoryInterface {
  final ApiClient apiClient;
  ProviderMyStoresRepository({required this.apiClient});

  @override
  Future<List<ProviderMyStoreModel>?> getMyStores(String sort) async {
    List<ProviderMyStoreModel>? storeList;
    Response response = await apiClient.getData('${AppConstants.myStoresUri}?sort=$sort');
    if(response.statusCode == 200) {
      storeList = [];
      final dynamic stores = response.contentMap['stores'] ?? response.dataList;
      if(stores is List) {
        for(final store in stores) {
          storeList.add(ProviderMyStoreModel.fromJson(store));
        }
      }
    }
    return storeList;
  }

  /// Sends this store's header on this call only, so the app stays at business level.
  @override
  Future<ProfileModel?> getStoreProfile(ProviderMyStoreModel store) async {
    Response response = await apiClient.getData(AppConstants.profileUri, handleError: false, headers: {
      ...apiClient.getHeader(),
      'storeId': store.id.toString(),
      if(store.moduleId != null) AppConstants.moduleId: store.moduleId.toString(),
    });
    return response.statusCode == 200 ? ProfileModel.fromJson(response.contentMap) : null;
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
