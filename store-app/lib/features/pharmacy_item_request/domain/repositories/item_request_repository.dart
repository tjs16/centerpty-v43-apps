import 'package:get/get.dart';
import 'package:sixam_mart_store/api/api_client.dart';
import 'package:sixam_mart_store/features/pharmacy_item_request/domain/models/item_request_body.dart';
import 'package:sixam_mart_store/features/pharmacy_item_request/domain/repositories/item_request_repository_interface.dart';
import 'package:sixam_mart_store/util/app_constants.dart';

class ItemRequestRepository implements ItemRequestRepositoryInterface {
  final ApiClient apiClient;
  ItemRequestRepository({required this.apiClient});

  @override
  Future<Response> submitRequest(ItemRequestBody body) {
    return apiClient.postMultipartData(AppConstants.addItemUri, body.toFields(), body.toFiles());
  }
}
