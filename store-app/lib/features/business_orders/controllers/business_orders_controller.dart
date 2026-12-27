import 'package:get/get.dart';
import 'package:sixam_mart_store/features/business_orders/domain/models/business_orders_model.dart';
import 'package:sixam_mart_store/features/business_orders/domain/services/business_orders_service_interface.dart';

class BusinessOrdersController extends GetxController implements GetxService {
  final BusinessOrdersServiceInterface businessOrdersServiceInterface;
  BusinessOrdersController({required this.businessOrdersServiceInterface});

  /// The tab strip, in the `status` values `GET business/orders` accepts.
  static const List<String> statuses = ['all', 'pending', 'confirmed', 'processing', 'ready_for_delivery', 'on_the_way'];

  /// The dropdown: `regular` is every order, `campaign` only campaign orders.
  static const List<String> orderTypes = ['regular', 'campaign'];

  List<BusinessOrderModel>? _orderList;
  List<BusinessOrderModel>? get orderList => _orderList;

  /// Drops what was loaded for the other level, so the next screen shows its shimmer instead of
  /// another store's (or the business's) numbers. No notify: the route is being replaced anyway.
  void clearBusinessOrders() {
    _orderList = null;
    _counts = {};
  }

  Map<String, int> _counts = {};
  Map<String, int> get counts => _counts;

  String _status = statuses.first;
  String get status => _status;

  String _orderType = orderTypes.first;
  String get orderType => _orderType;

  int _offset = 1;
  bool _hasNextPage = false;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  /// A new tab or filter shimmers; a plain refresh keeps the current list until the new one arrives.
  Future<void> getBusinessOrders({String? status, String? orderType}) async {
    final bool isFilterChanged = (status != null && status != _status) || (orderType != null && orderType != _orderType);
    _status = status ?? _status;
    _orderType = orderType ?? _orderType;
    _offset = 1;
    if(isFilterChanged) {
      _orderList = null;
      update();
    }
    await _fetch();
  }

  Future<void> loadMore() async {
    if(_isLoading || !_hasNextPage) {
      return;
    }
    _offset++;
    _isLoading = true;
    update();
    await _fetch();
  }

  Future<void> _fetch() async {
    final int offset = _offset;
    BusinessOrdersModel? businessOrders = await businessOrdersServiceInterface.getBusinessOrders(
      status: _status, orderType: _orderType, offset: offset,
    );
    if(businessOrders != null) {
      _counts = businessOrders.counts;
      _orderList = offset == 1 ? businessOrders.orders : [...?_orderList, ...businessOrders.orders];
      _hasNextPage = businessOrders.pagination?.hasNextPage ?? false;
    }else {
      if(offset > 1) {
        _offset--;
      }
      _orderList ??= [];
    }
    _isLoading = false;
    update();
  }

}
