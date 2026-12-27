import 'package:sixam_mart_store/features/provider_profile/domain/models/provider_profile_model.dart';
import 'package:sixam_mart_store/interface/repository_interface.dart';

abstract class ProviderProfileRepositoryInterface implements RepositoryInterface {
  Future<ProviderProfileModel?> getProviderProfile();
}
