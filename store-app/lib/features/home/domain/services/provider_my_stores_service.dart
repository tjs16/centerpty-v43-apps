import 'package:sixam_mart_store/features/home/domain/models/provider_my_store_model.dart';
import 'package:sixam_mart_store/features/profile/domain/models/profile_model.dart';
import 'package:sixam_mart_store/features/home/domain/repositories/provider_my_stores_repository_interface.dart';
import 'package:sixam_mart_store/features/home/domain/services/provider_my_stores_service_interface.dart';

class ProviderMyStoresService implements ProviderMyStoresServiceInterface {
  final ProviderMyStoresRepositoryInterface myStoresRepositoryInterface;
  ProviderMyStoresService({required this.myStoresRepositoryInterface});

  @override
  Future<List<ProviderMyStoreModel>?> getMyStores(String sort) async {
    return await myStoresRepositoryInterface.getMyStores(sort);
  }

  @override
  Future<ProfileModel?> getStoreProfile(ProviderMyStoreModel store) async {
    return await myStoresRepositoryInterface.getStoreProfile(store);
  }

}
