import 'package:get/get.dart';
import 'package:sixam_mart_store/features/pharmacy_item_request/domain/models/item_request_body.dart';
import 'package:sixam_mart_store/features/pharmacy_item_request/domain/repositories/item_request_repository_interface.dart';
import 'package:sixam_mart_store/features/pharmacy_item_request/domain/services/item_request_service_interface.dart';

class ItemRequestService implements ItemRequestServiceInterface {
  final ItemRequestRepositoryInterface itemRequestRepositoryInterface;
  ItemRequestService({required this.itemRequestRepositoryInterface});

  @override
  Future<Response> submitRequest(ItemRequestBody body) => itemRequestRepositoryInterface.submitRequest(body);
}
