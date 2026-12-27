/// One row of `vendor/notifications`. The text and the order / store it is about live in the
/// nested [data] object; the row itself carries who it was sent to and when.
class NotificationModel {
  int? id;
  NotificationDataModel? data;
  int? status;
  int? userId;
  int? vendorId;
  int? deliveryManId;
  int? servicemanId;
  String? orderType;
  int? storeId;
  /// Built by the API from `data.image`, so it sits on the row, not in [data].
  String? imageFullUrl;
  String? createdAt;
  String? updatedAt;

  NotificationModel({
    this.id,
    this.data,
    this.status,
    this.userId,
    this.vendorId,
    this.deliveryManId,
    this.servicemanId,
    this.orderType,
    this.storeId,
    this.imageFullUrl,
    this.createdAt,
    this.updatedAt,
  });

  String? get title => data?.title;
  String? get description => data?.description;
  /// The store this notification is for.
  String? get storeName => data?.storeName;

  NotificationModel.fromJson(Map<String, dynamic> json) {
    id = int.tryParse(json['id'].toString());
    data = json['data'] is Map ? NotificationDataModel.fromJson(Map<String, dynamic>.from(json['data'])) : null;
    status = int.tryParse(json['status'].toString());
    userId = int.tryParse(json['user_id'].toString());
    vendorId = int.tryParse(json['vendor_id'].toString());
    deliveryManId = int.tryParse(json['delivery_man_id'].toString());
    servicemanId = int.tryParse(json['serviceman_id'].toString());
    orderType = json['order_type'];
    storeId = int.tryParse(json['store_id'].toString()) ?? data?.storeId;
    imageFullUrl = json['image_full_url'];
    createdAt = json['created_at'];
    updatedAt = json['updated_at'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> json = <String, dynamic>{};
    json['id'] = id;
    json['data'] = data?.toJson();
    json['status'] = status;
    json['user_id'] = userId;
    json['vendor_id'] = vendorId;
    json['delivery_man_id'] = deliveryManId;
    json['serviceman_id'] = servicemanId;
    json['order_type'] = orderType;
    json['store_id'] = storeId;
    json['image_full_url'] = imageFullUrl;
    json['created_at'] = createdAt;
    json['updated_at'] = updatedAt;
    return json;
  }
}

/// The `data` object of a notification: what it says and what it is about.
class NotificationDataModel {
  String? title;
  String? description;
  int? orderId;
  String? image;
  /// The kind of notification, e.g. `subscription`, as in [NotificationType].
  String? type;
  String? orderStatus;
  int? storeId;
  String? storeName;
  /// The object exactly as the server sent it: the same keys a push notification carries, so a tap on
  /// the list opens the same screen (see `NotificationHelper.bodyForListRow`).
  Map<String, dynamic> raw = {};

  NotificationDataModel({
    this.title,
    this.description,
    this.orderId,
    this.image,
    this.type,
    this.orderStatus,
    this.storeId,
    this.storeName,
  });

  NotificationDataModel.fromJson(Map<String, dynamic> json) {
    raw = json;
    title = json['title'];
    description = json['description']?.toString();
    // Sent as an empty string for notifications that are not about an order.
    orderId = int.tryParse(json['order_id'].toString());
    image = json['image'];
    type = json['type'];
    orderStatus = json['order_status'];
    storeId = int.tryParse(json['store_id'].toString());
    storeName = json['store_name'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> json = <String, dynamic>{};
    json['title'] = title;
    json['description'] = description;
    json['order_id'] = orderId;
    json['image'] = image;
    json['type'] = type;
    json['order_status'] = orderStatus;
    json['store_id'] = storeId;
    json['store_name'] = storeName;
    return json;
  }
}
