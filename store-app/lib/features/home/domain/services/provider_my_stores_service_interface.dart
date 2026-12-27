import 'package:sixam_mart_store/features/home/domain/models/provider_my_store_model.dart';
import 'package:sixam_mart_store/features/profile/domain/models/profile_model.dart';

abstract class ProviderMyStoresServiceInterface {
  Future<List<ProviderMyStoreModel>?> getMyStores(String sort);
  Future<ProfileModel?> getStoreProfile(ProviderMyStoreModel store);
}
