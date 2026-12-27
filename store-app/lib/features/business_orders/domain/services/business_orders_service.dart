import 'package:sixam_mart_store/features/business_orders/domain/models/business_orders_model.dart';
import 'package:sixam_mart_store/features/business_orders/domain/repositories/business_orders_repository_interface.dart';
import 'package:sixam_mart_store/features/business_orders/domain/services/business_orders_service_interface.dart';

class BusinessOrdersService implements BusinessOrdersServiceInterface {
  final BusinessOrdersRepositoryInterface businessOrdersRepositoryInterface;
  BusinessOrdersService({required this.businessOrdersRepositoryInterface});

  @override
  Future<BusinessOrdersModel?> getBusinessOrders({required String status, required String orderType, required int offset}) async {
    return await businessOrdersRepositoryInterface.getBusinessOrders(status: status, orderType: orderType, offset: offset);
  }

}
