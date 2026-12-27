import 'package:get/get.dart';
import 'package:sixam_mart_store/api/api_client.dart';
import 'package:sixam_mart_store/api/api_response.dart';
import 'package:sixam_mart_store/features/business_orders/domain/models/business_orders_model.dart';
import 'package:sixam_mart_store/features/business_orders/domain/repositories/business_orders_repository_interface.dart';
import 'package:sixam_mart_store/util/app_constants.dart';

class BusinessOrdersRepository implements BusinessOrdersRepositoryInterface {
  final ApiClient apiClient;
  BusinessOrdersRepository({required this.apiClient});

  @override
  Future<BusinessOrdersModel?> getBusinessOrders({required String status, required String orderType, required int offset}) async {
    BusinessOrdersModel? businessOrders;
    Response response = await apiClient.getData(
      '${AppConstants.businessOrdersUri}?status=$status&order_type=$orderType&limit=10&offset=$offset',
    );
    if(response.statusCode == 200) {
      businessOrders = BusinessOrdersModel.fromJson(response.contentMap, response.pagination);
    }
    return businessOrders;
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
