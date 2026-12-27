import 'package:sixam_mart_store/features/provider_profile/domain/models/provider_profile_model.dart';

abstract class ProviderProfileServiceInterface {
  Future<ProviderProfileModel?> getProviderProfile();
}
