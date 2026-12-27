import 'package:sixam_mart_store/features/business_orders/domain/models/business_orders_model.dart';
import 'package:sixam_mart_store/interface/repository_interface.dart';

abstract class BusinessOrdersRepositoryInterface implements RepositoryInterface {
  Future<BusinessOrdersModel?> getBusinessOrders({required String status, required String orderType, required int offset});
}
