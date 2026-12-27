import 'package:sixam_mart_store/features/provider_profile/domain/models/provider_profile_model.dart';
import 'package:sixam_mart_store/features/provider_profile/domain/repositories/provider_profile_repository_interface.dart';
import 'package:sixam_mart_store/features/provider_profile/domain/services/provider_profile_service_interface.dart';

class ProviderProfileService implements ProviderProfileServiceInterface {
  final ProviderProfileRepositoryInterface providerProfileRepositoryInterface;
  ProviderProfileService({required this.providerProfileRepositoryInterface});

  @override
  Future<ProviderProfileModel?> getProviderProfile() async {
    return await providerProfileRepositoryInterface.getProviderProfile();
  }

}
