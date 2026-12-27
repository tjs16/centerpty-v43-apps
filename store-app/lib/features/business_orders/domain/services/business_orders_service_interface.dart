import 'package:sixam_mart_store/features/business_orders/domain/models/business_orders_model.dart';

abstract class BusinessOrdersServiceInterface {
  Future<BusinessOrdersModel?> getBusinessOrders({required String status, required String orderType, required int offset});
}
