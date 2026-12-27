import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:sixam_mart_store/features/order/domain/models/order_model.dart';
import 'package:sixam_mart_store/features/order/widgets/order_delivery_man_widget.dart';

void main() {
  tearDown(Get.reset);

  Future<void> pump(WidgetTester tester, DeliveryMan deliveryMan, {VoidCallback? onChat}) {
    return tester.pumpWidget(GetMaterialApp(home: Scaffold(body: OrderDeliveryManWidget(deliveryMan: deliveryMan, onChat: onChat))));
  }

  test('reads the delivery man of the order details reply', () {
    final DeliveryMan dm = DeliveryMan.fromJson({
      'id': 136, 'f_name': 'dfcasd', 'l_name': 'asdasd', 'phone': '+8801600000588', 'email': 'asdaws@g.com',
      'zone_id': 1, 'active': 1, 'application_status': 'approved', 'image_full_url': 'https://example.com/dm.webp',
    });

    expect(dm.id, 136);
    expect(dm.fName, 'dfcasd');
    expect(dm.phone, '+8801600000588');
    expect(dm.email, 'asdaws@g.com');
    expect(dm.status, 'approved');
  });

  testWidgets('shows the delivery man name, phone and email with a call button', (tester) async {
    await pump(tester, DeliveryMan(fName: 'dfcasd', lName: 'asdasd', phone: '+8801600000588', email: 'asdaws@g.com'));

    expect(find.text('delivery_man'), findsOneWidget);
    expect(find.text('dfcasd asdasd'), findsOneWidget);
    expect(find.text('+8801600000588'), findsOneWidget);
    expect(find.text('asdaws@g.com'), findsOneWidget);
    expect(find.byType(IconButton), findsOneWidget);
  });

  testWidgets('the chat button appears when chat is allowed and opens the chat', (tester) async {
    int opened = 0;
    await pump(tester, DeliveryMan(fName: 'dfcasd', lName: 'asdasd', phone: '+8801600000588'), onChat: () => opened++);

    expect(find.byType(IconButton), findsNWidgets(2));
    await tester.tap(find.byType(IconButton).first);
    expect(opened, 1);
  });

  testWidgets('without chat access only the call button shows', (tester) async {
    await pump(tester, DeliveryMan(fName: 'dfcasd', lName: 'asdasd', phone: '+8801600000588'));

    expect(find.byType(IconButton), findsOneWidget);
  });

  testWidgets('without a phone there is nothing to call', (tester) async {
    await pump(tester, DeliveryMan(fName: 'dfcasd', lName: 'asdasd'));

    expect(find.text('dfcasd asdasd'), findsOneWidget);
    expect(find.byType(IconButton), findsNothing);
  });
}
