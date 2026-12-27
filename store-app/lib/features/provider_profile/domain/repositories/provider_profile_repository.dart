import 'package:get/get.dart';
import 'package:sixam_mart_store/api/api_client.dart';
import 'package:sixam_mart_store/api/api_response.dart';
import 'package:sixam_mart_store/features/provider_profile/domain/models/provider_profile_model.dart';
import 'package:sixam_mart_store/features/provider_profile/domain/repositories/provider_profile_repository_interface.dart';
import 'package:sixam_mart_store/util/app_constants.dart';

class ProviderProfileRepository implements ProviderProfileRepositoryInterface {
  final ApiClient apiClient;
  ProviderProfileRepository({required this.apiClient});

  @override
  Future<ProviderProfileModel?> getProviderProfile() async {
    ProviderProfileModel? providerProfile;
    Response response = await apiClient.getData(AppConstants.providerProfileUri);
    if(response.statusCode == 200) {
      providerProfile = ProviderProfileModel.fromJson(response.contentMap);
    }
    return providerProfile;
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
