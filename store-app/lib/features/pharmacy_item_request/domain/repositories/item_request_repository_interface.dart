import 'package:get/get.dart';
import 'package:sixam_mart_store/features/pharmacy_item_request/domain/models/item_request_body.dart';

abstract class ItemRequestRepositoryInterface {
  Future<Response> submitRequest(ItemRequestBody body);
}
