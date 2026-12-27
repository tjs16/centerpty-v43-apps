import 'package:sixam_mart_store/features/home/domain/models/provider_my_store_model.dart';
import 'package:sixam_mart_store/features/profile/domain/models/profile_model.dart';
import 'package:sixam_mart_store/interface/repository_interface.dart';

abstract class ProviderMyStoresRepositoryInterface implements RepositoryInterface {
  Future<List<ProviderMyStoreModel>?> getMyStores(String sort);
  Future<ProfileModel?> getStoreProfile(ProviderMyStoreModel store);
}
