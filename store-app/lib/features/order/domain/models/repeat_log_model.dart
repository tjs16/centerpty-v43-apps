import 'package:sixam_mart_store/helper/data_parser_helper.dart';

/// `repeat_log` of a pharmacy repeat order (`vendor/order`): the whole series, `null` on a normal order.
class RepeatLogModel {
  int? repeatOrderId;
  String? repeatType;
  String? status;
  String? parentStatus;
  int? totalOrders;
  int? completed;
  int? canceled;
  String? firstDate;
  String? lastDate;
  String? paymentMethod;
  double? totalAmount;
  bool? canCancel;
  RepeatLogOrderModel? nextUpcoming;
  List<RepeatLogOrderModel>? orders;

  /// Orders of the series still billed: a cancelled child drops out of the series' item price.
  int get billedOrders => (totalOrders ?? 1) - (canceled ?? 0);

  RepeatLogModel({
    this.repeatOrderId,
    this.repeatType,
    this.status,
    this.parentStatus,
    this.totalOrders,
    this.completed,
    this.canceled,
    this.firstDate,
    this.lastDate,
    this.paymentMethod,
    this.totalAmount,
    this.canCancel,
    this.nextUpcoming,
    this.orders,
  });

  RepeatLogModel.fromJson(Map<String, dynamic> json) {
    repeatOrderId = DataParserHelper.parseInt(json['repeat_order_id'], keepDefaultZero: false);
    repeatType = json['repeat_type'];
    status = json['status'];
    parentStatus = json['parent_status'];
    totalOrders = DataParserHelper.parseInt(json['total_orders'], keepDefaultZero: false);
    completed = DataParserHelper.parseInt(json['completed'], keepDefaultZero: false);
    canceled = DataParserHelper.parseInt(json['canceled'], keepDefaultZero: false);
    firstDate = json['first_date'];
    lastDate = json['last_date'];
    paymentMethod = json['payment_method'];
    totalAmount = DataParserHelper.parseDouble(json['total_amount'], keepDefaultZero: false);
    canCancel = DataParserHelper.parseBool(json['can_cancel']);
    nextUpcoming = json['next_upcoming'] is Map ? RepeatLogOrderModel.fromJson(Map<String, dynamic>.from(json['next_upcoming'])) : null;
    if (json['orders'] is List) {
      orders = [];
      for (final dynamic order in json['orders']) {
        if (order is Map) {
          orders!.add(RepeatLogOrderModel.fromJson(Map<String, dynamic>.from(order)));
        }
      }
    }
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['repeat_order_id'] = repeatOrderId;
    data['repeat_type'] = repeatType;
    data['status'] = status;
    data['parent_status'] = parentStatus;
    data['total_orders'] = totalOrders;
    data['completed'] = completed;
    data['canceled'] = canceled;
    data['first_date'] = firstDate;
    data['last_date'] = lastDate;
    data['payment_method'] = paymentMethod;
    data['total_amount'] = totalAmount;
    data['can_cancel'] = canCancel;
    data['next_upcoming'] = nextUpcoming?.toJson();
    if (orders != null) {
      data['orders'] = orders!.map((v) => v.toJson()).toList();
    }
    return data;
  }
}

/// One order of a repeat series, as listed in `repeat_log.orders` and `repeat_log.next_upcoming`.
class RepeatLogOrderModel {
  int? id;
  String? displayId;
  String? group;
  String? orderStatus;
  String? scheduleAt;
  double? orderAmount;
  String? paymentStatus;

  RepeatLogOrderModel({
    this.id,
    this.displayId,
    this.group,
    this.orderStatus,
    this.scheduleAt,
    this.orderAmount,
    this.paymentStatus,
  });

  RepeatLogOrderModel.fromJson(Map<String, dynamic> json) {
    id = DataParserHelper.parseInt(json['id'], keepDefaultZero: false);
    displayId = json['display_id']?.toString();
    group = json['group'];
    orderStatus = json['order_status'];
    scheduleAt = json['schedule_at'];
    orderAmount = DataParserHelper.parseDouble(json['order_amount'], keepDefaultZero: false);
    paymentStatus = json['payment_status'];
    }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['id'] = id;
    data['display_id'] = displayId;
    data['group'] = group;
    data['order_status'] = orderStatus;
    data['schedule_at'] = scheduleAt;
    data['order_amount'] = orderAmount;
    data['payment_status'] = paymentStatus;
    return data;
  }
}
