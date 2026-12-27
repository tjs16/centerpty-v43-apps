import 'package:get/get.dart';
import 'package:sixam_mart_store/features/pharmacy_item_request/domain/models/item_request_body.dart';
import 'package:sixam_mart_store/features/pharmacy_item_request/domain/services/item_request_service_interface.dart';

class ItemRequestController extends GetxController implements GetxService {
  final ItemRequestServiceInterface itemRequestServiceInterface;
  ItemRequestController({required this.itemRequestServiceInterface});

  bool _isSubmitting = false;
  bool get isSubmitting => _isSubmitting;

  /// Returns the server's message: it says whether the medicine is live or waiting for approval.
  /// Null on failure, where the API client has already shown the error.
  Future<String?> submitRequest(ItemRequestBody body) async {
    _isSubmitting = true;
    update();
    final Response response = await itemRequestServiceInterface.submitRequest(body);
    _isSubmitting = false;
    update();
    if(response.statusCode != 200) {
      return null;
    }
    return response.body is Map ? (response.body['message']?.toString() ?? '') : '';
  }
}
