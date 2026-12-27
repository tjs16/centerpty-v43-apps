import 'package:flutter_test/flutter_test.dart';
import 'package:sixam_mart_store/features/notification/domain/models/notification_model.dart';

void main() {
  const Map<String, dynamic> row = {
    'id': 14997,
    'data': {
      'title': 'Subscription canceled',
      'description': 'Your subscription has been canceled',
      'order_id': '',
      'image': '',
      'type': 'subscription',
      'order_status': '',
      'store_id': 243,
      'store_name': 'Test Service',
    },
    'status': 1,
    'user_id': null,
    'vendor_id': 46,
    'delivery_man_id': null,
    'created_at': '2026-11-05 16:54:29',
    'updated_at': '2026-11-05T10:54:29.000000Z',
    'order_type': null,
    'serviceman_id': null,
    'store_id': 243,
    'image_full_url': 'https://example.com/n.png',
  };

  test('reads the whole notification row and its data object', () {
    final NotificationModel n = NotificationModel.fromJson(row);

    expect(n.id, 14997);
    expect(n.status, 1);
    expect(n.vendorId, 46);
    expect(n.userId, isNull);
    expect(n.storeId, 243);
    expect(n.createdAt, '2026-11-05 16:54:29');
    expect(n.imageFullUrl, 'https://example.com/n.png');
    expect(n.data?.type, 'subscription');
    expect(n.data?.storeId, 243);
    expect(n.data?.orderId, isNull);
  });

  test('keeps the getters the notification screen and dialog read', () {
    final NotificationModel n = NotificationModel.fromJson(row);

    expect(n.title, 'Subscription canceled');
    expect(n.description, 'Your subscription has been canceled');
    expect(n.storeName, 'Test Service');
  });

  test('a row without a data object parses with no text or store', () {
    final NotificationModel n = NotificationModel.fromJson({'id': 1, 'created_at': '2026-11-05 16:54:29'});

    expect(n.title, isNull);
    expect(n.storeName, isNull);
    expect(n.storeId, isNull);
  });

  test('the store id falls back to the one in data', () {
    final NotificationModel n = NotificationModel.fromJson({'id': 2, 'data': {'store_id': 9, 'store_name': 'A'}});

    expect(n.storeId, 9);
  });

  test('a numeric description and order id are read as text and int', () {
    final NotificationModel n = NotificationModel.fromJson({'id': 3, 'data': {'description': 123, 'order_id': '100123'}});

    expect(n.description, '123');
    expect(n.data?.orderId, 100123);
  });
}
