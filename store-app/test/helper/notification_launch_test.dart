import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sixam_mart_store/features/notification/domain/models/notification_body_model.dart';
import 'package:sixam_mart_store/helper/notification_helper.dart';

/// The resubmit notification, copied verbatim from a device log.
const Map<String, dynamic> _resubmitPayload = {
  'image': '', 'trip_id': '', 'sender_type': '', 'sound': 'notification.wav',
  'advertisement_id': '', 'body': 'Your request to join the BOGO offer B2 one G2 one has been submitted and is awaiting review.',
  'type': 'bogo_offer', 'title': 'Request submitted', 'click_action': '', 'module_id': '',
  'data_id': '9', 'conversation_id': '', 'order_type': '', 'order_id': '', 'status': '',
};

/// The item-approved notification, from a device log.
const Map<String, dynamic> _approvedPayload = {
  'store_id': '208', 'store_name': 'Hungry Tummy', 'title': 'Product approved', 'type': 'product_approve', 'data_id': '', 'module_id': '',
};

void main() {
  test('an item approval keeps its store through the local-notification payload', () {
    final NotificationBodyModel body = NotificationHelper.convertNotification(_approvedPayload);
    expect(body.notificationType, NotificationType.product_approve);
    expect(body.storeId, 208);
    expect(NotificationBodyModel.fromJson(jsonDecode(jsonEncode(body.toJson()))).storeId, 208);
  });

  test('a notification routes only once, even after others were opened in between', () async {
    SharedPreferences.setMockInitialValues({});
    NotificationBodyModel notification(String id) => NotificationHelper.convertNotification({'type': 'product_approve', 'store_id': '208', 'notification_id': id});

    expect(await NotificationHelper.markNotificationOpened(notification('a')), isTrue);
    expect(await NotificationHelper.markNotificationOpened(notification('b')), isTrue);
    // 'a' replayed from the launch details, in the local payload's form.
    final NotificationBodyModel replayed = NotificationBodyModel.fromJson(jsonDecode(jsonEncode(notification('a').toJson())));
    expect(await NotificationHelper.markNotificationOpened(replayed), isFalse);
  });

  test('a notification with no id is not replayed either', () async {
    SharedPreferences.setMockInitialValues({});
    final NotificationBodyModel noId = NotificationHelper.convertNotification(const {'type': 'product_approve', 'store_id': '208'});
    expect(await NotificationHelper.markNotificationOpened(noId), isTrue);
    expect(await NotificationHelper.markNotificationOpened(NotificationBodyModel.fromJson(jsonDecode(jsonEncode(noId.toJson())))), isFalse);
  });

  test('the remembered list stays bounded and keeps the newest', () async {
    SharedPreferences.setMockInitialValues({});
    for(int i = 0; i < 105; i++) {
      await NotificationHelper.markNotificationOpened(NotificationHelper.convertNotification({'type': 'general', 'notification_id': '$i'}));
    }
    expect((await SharedPreferences.getInstance()).getStringList('opened_notification_ids')!.length, 100);
    expect(await NotificationHelper.markNotificationOpened(NotificationHelper.convertNotification(const {'type': 'general', 'notification_id': '104'})), isFalse);
  });

  test('an item approval with a blank store id does not throw', () {
    expect(NotificationHelper.convertNotification(const {'type': 'product_approve', 'store_id': ''}).storeId, isNull);
  });

  test('the FCM data becomes a bogo_offer body carrying the offer id', () {
    final NotificationBodyModel body = NotificationHelper.convertNotification(_resubmitPayload);
    expect(body.notificationType, NotificationType.bogo_offer);
    expect(body.bogoOfferId, 9);
  });

  test('that body survives the local-notification payload round trip', () {
    // What showNotification() writes into fln.show(payload: ...) …
    final String payload = jsonEncode(NotificationHelper.convertNotification(_resubmitPayload).toJson());

    // … and what getLaunchNotification() reads back out of the launch details.
    final NotificationBodyModel restored = NotificationBodyModel.fromJson(jsonDecode(payload));

    expect(restored.notificationType, NotificationType.bogo_offer);
    expect(restored.bogoOfferId, 9);
  });

  test('an empty order_id no longer throws the whole conversion away', () {
    // Every key in the real payload is present but blank; the old
    // int.tryParse(dynamic) calls threw a TypeError on exactly this shape.
    expect(() => NotificationHelper.convertNotification(_resubmitPayload), returnsNormally);
    expect(() => NotificationHelper.convertNotification(const {'type': 'campaign'}), returnsNormally);
    expect(() => NotificationHelper.convertNotification(const {'type': 'new_order'}), returnsNormally);
    expect(() => NotificationHelper.convertNotification(const {}), returnsNormally);
    expect(() => NotificationHelper.convertNotification(const {'type': 'prescription_request', 'prescription_request_id': '', 'data_id': ''}), returnsNormally);
  });

  group('prescription request', () {
    const Map<String, dynamic> payload = {
      'type': 'prescription_request', 'prescription_request_id': '12', 'prescription_status': 'assigned', 'store_id': '5', 'data_id': '',
    };

    test('the push becomes a prescription_request body with its id, status and store', () {
      final NotificationBodyModel body = NotificationHelper.convertNotification(payload);
      expect(body.notificationType, NotificationType.prescription_request);
      expect(body.prescriptionRequestId, 12);
      expect(body.prescriptionStatus, 'assigned');
      expect(body.storeId, 5);
    });

    test('that body survives the local-notification payload round trip', () {
      final NotificationBodyModel restored = NotificationBodyModel.fromJson(jsonDecode(jsonEncode(NotificationHelper.convertNotification(payload).toJson())));
      expect(restored.notificationType, NotificationType.prescription_request);
      expect(restored.prescriptionRequestId, 12);
      expect(restored.prescriptionStatus, 'assigned');
      expect(restored.storeId, 5);
    });

    test('a blank prescription_request_id falls back to data_id', () {
      final NotificationBodyModel body = NotificationHelper.convertNotification(const {'type': 'prescription_request', 'prescription_request_id': '', 'data_id': '7'});
      expect(body.prescriptionRequestId, 7);
    });

    test('a store assignment opens the same prescription request', () {
      final NotificationBodyModel body = NotificationHelper.convertNotification(const {'type': 'prescription_store_assign', 'data_id': '90', 'store_id': '4'});
      expect(body.notificationType, NotificationType.prescription_request);
      expect(body.prescriptionRequestId, 90);
      expect(body.storeId, 4);
    });
  });

  test('a notification with no id borrows the message id, so two of a kind are told apart', () async {
    SharedPreferences.setMockInitialValues({});
    NotificationBodyModel order(String messageId) => NotificationHelper.convertNotification(const {'type': 'new_order', 'order_id': '7'}, fallbackId: messageId);

    expect(await NotificationHelper.markNotificationOpened(order('m1')), isTrue);
    expect(await NotificationHelper.markNotificationOpened(order('m2')), isTrue);
    expect(await NotificationHelper.markNotificationOpened(order('m1')), isFalse);
    expect(NotificationHelper.convertNotification(const {'type': 'general', 'notification_id': 'srv'}, fallbackId: 'm1').notificationId, 'srv');
  });

  test('types from the backend list route to their screens', () {
    NotificationBodyModel convert(Map<String, dynamic> data) => NotificationHelper.convertNotification(data);

    final NotificationBodyModel trip = convert(const {'type': 'trip_status', 'order_id': '31', 'store_id': '8'});
    expect([trip.notificationType, trip.orderId, trip.storeId], [NotificationType.order, 31, 8]);

    final NotificationBodyModel bid = convert(const {'type': 'new_order', 'order_type': 'bid_approved', 'order_id': '12'});
    expect([bid.notificationType, bid.orderId], [NotificationType.custom_service_bid_selected, 12]);
    expect(convert(const {'type': 'new_order', 'order_type': 'delivery', 'order_id': '12'}).notificationType, NotificationType.order);

    expect(convert(const {'type': 'store_bogo_invitation', 'data_id': '4'}).notificationType, NotificationType.bogo_offer);
    expect(convert(const {'type': 'store_happy_hour_join_approval', 'data_id': '4'}).happyHourId, 4);
    for(final String type in ['verified_badge', 'bundle', 'zone', 'push_notification']) {
      expect(convert({'type': type}).notificationType, NotificationType.general, reason: type);
    }
  });
}
