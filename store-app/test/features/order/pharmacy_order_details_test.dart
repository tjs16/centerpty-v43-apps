import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sixam_mart_store/api/api_client.dart';
import 'package:sixam_mart_store/common/models/config_model.dart' as config;
import 'package:sixam_mart_store/common/models/response_model.dart';
import 'package:sixam_mart_store/common/widgets/custom_button_widget.dart';
import 'package:sixam_mart_store/common/widgets/repeat_order_badge_widget.dart';
import 'package:sixam_mart_store/common/widgets/order_widget.dart';
import 'package:sixam_mart_store/features/auth/domain/models/module_permission_model.dart';
import 'package:sixam_mart_store/features/language/controllers/language_controller.dart';
import 'package:sixam_mart_store/features/order/controllers/order_controller.dart';
import 'package:sixam_mart_store/features/order/domain/models/order_details_model.dart';
import 'package:sixam_mart_store/features/order/domain/models/order_model.dart';
import 'package:sixam_mart_store/features/order/domain/models/repeat_log_model.dart';
import 'package:sixam_mart_store/features/order/domain/models/update_status_body_model.dart';
import 'package:sixam_mart_store/features/order/domain/repositories/order_repository.dart';
import 'package:sixam_mart_store/features/order/domain/services/order_service_interface.dart';
import 'package:sixam_mart_store/features/order/helper/repeat_order_helper.dart';
import 'package:sixam_mart_store/features/order/screens/order_details_screen.dart';
import 'package:sixam_mart_store/features/order/screens/prescription_image_viewer_screen.dart';
import 'package:sixam_mart_store/features/order/widgets/pharmacy_order_billing_widget.dart';
import 'package:sixam_mart_store/features/order/widgets/pharmacy_order_details_body_widget.dart';
import 'package:sixam_mart_store/features/order/widgets/pharmacy_prescription_images_widget.dart';
import 'package:sixam_mart_store/features/order/widgets/pharmacy_repeat_parent_bottom_widget.dart';
import 'package:sixam_mart_store/features/order/widgets/pharmacy_repeat_summary_widget.dart';
import 'package:sixam_mart_store/features/order/widgets/slider_button_widget.dart';
import 'package:sixam_mart_store/features/profile/controllers/profile_controller.dart';
import 'package:sixam_mart_store/features/profile/domain/models/profile_model.dart';
import 'package:sixam_mart_store/features/splash/controllers/splash_controller.dart';
import 'package:sixam_mart_store/features/store/domain/models/item_model.dart';
import 'package:sixam_mart_store/features/order/domain/models/order_cancellation_body_model.dart';
import 'package:sixam_mart_store/helper/price_converter_helper.dart';
import 'package:sixam_mart_store/helper/route_helper.dart';

class _FakeLocalization extends GetxController implements LocalizationController {
  @override
  bool get isLtr => true;
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeProfile extends GetxController implements ProfileController {
  @override
  ProfileModel? get profileModel => ProfileModel(stores: Store(id: 1, selfDeliverySystem: 0, canEditOrder: false));
  @override
  ModulePermissionModel? get modulePermission => null;
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeSplash extends GetxController implements SplashController {
  bool canceledByStore = true;
  @override
  config.ConfigModel? get configModel => config.ConfigModel(
    currencySymbol: '\$', currencySymbolDirection: 'left', digitAfterDecimalPoint: 2, timeformat: '24',
    canceledByStore: canceledByStore, orderConfirmationModel: 'store', dmPictureUploadStatus: false, additionalChargeName: 'Extra',
    moduleConfig: config.ModuleConfig(module: config.Module(showRestaurantText: false)),
  );
  @override
  config.Module getModuleConfig(String? moduleType) => config.Module(addOn: false, newVariation: false);
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeApiClient extends GetxService implements ApiClient {
  _FakeApiClient(this.response);
  Response response;
  String? uri;
  dynamic body;
  bool? handleError;
  @override
  Future<Response> getData(String uri, {Map<String, dynamic>? query, Map<String, String>? headers, bool handleError = true}) async {
    this.uri = uri;
    return response;
  }
  @override
  Future<Response> putData(String uri, dynamic body, {Map<String, String>? headers, bool handleError = true}) async {
    this.uri = uri;
    this.body = body;
    this.handleError = handleError;
    return response;
  }
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeOrderService implements OrderServiceInterface {
  @override
  Future<OrderCancellationBodyModel?> getCancelReasons() async => null;
  OrderModel? order;
  /// Per-id answers, else [order].
  final Map<int, OrderModel> orders = {};
  List<OrderDetailsModel>? details = [];
  final List<int> detailCalls = [];
  final List<int> orderCalls = [];
  /// An id with a gate answers only once the gate completes (a slow response).
  final Map<int, Completer<void>> gates = {};
  @override
  Future<OrderModel?> getOrderWithId(int orderId) async {
    orderCalls.add(orderId);
    final OrderModel? answer = orders[orderId] ?? order;
    await gates[orderId]?.future;
    return answer;
  }
  @override
  Future<List<OrderDetailsModel>?> getOrderDetails(int orderID) async {
    detailCalls.add(orderID);
    final List<OrderDetailsModel>? answer = details;
    await gates[orderID]?.future;
    return answer;
  }
  @override
  List<MultipartBody> processMultipartData(List<XFile> pickedPrescriptions) => [];
  @override
  Future<ResponseModel> updateOrderStatus(UpdateStatusBodyModel updateStatusBody, List<MultipartBody> proofAttachment) async => ResponseModel(true, 'ok');
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Map<String, dynamic> _repeatLog({String type = 'weekly', String parentStatus = 'confirmed', bool canCancel = true, List<String>? dates}) => {
  'repeat_order_id': 100, 'repeat_type': type, 'status': 'ongoing', 'parent_status': parentStatus,
  'total_orders': 3, 'completed': 1, 'canceled': 1, 'total_amount': 930, 'payment_method': 'cash_on_delivery', 'can_cancel': canCancel,
  'next_upcoming': {'id': 102, 'display_id': '100-B', 'group': 'ongoing', 'order_status': 'processing', 'schedule_at': '2026-11-09 12:00:00', 'order_amount': 310, 'payment_status': 'unpaid'},
  'orders': [
    {'id': 101, 'display_id': '100-A', 'group': 'completed', 'order_status': 'delivered', 'schedule_at': (dates ?? [])[0]},
    {'id': 102, 'display_id': '100-B', 'group': 'ongoing', 'order_status': 'processing', 'schedule_at': (dates ?? [])[1]},
    {'id': 103, 'display_id': '100-C', 'group': 'canceled', 'order_status': 'canceled', 'schedule_at': (dates ?? [])[2]},
    {'id': 104, 'display_id': '100-D', 'group': 'mystery', 'schedule_at': 'garbage'},
  ],
};

const List<String> _weeklyDates = ['2026-11-07 12:20:00', '2026-11-09 12:20:00', '2026-11-14 12:20:00'];

Map<String, dynamic> _orderJson({String module = 'pharmacy', int id = 100, Map<String, dynamic>? repeatLog, bool? isParent, int? parentId, String status = 'delivered'}) => {
  'id': id, 'order_amount': 300, 'coupon_discount_amount': 0, 'payment_status': 'unpaid', 'order_status': status, 'total_tax_amount': 0,
  'payment_method': 'cash_on_delivery', 'order_type': 'delivery', 'created_at': '2026-11-01 10:00:00', 'delivery_charge': 10,
  'schedule_at': '2026-11-09 12:20:00', 'scheduled': 0, 'store_discount_amount': 0, 'dm_tips': 0, 'module_type': module,
  'prescription_order': false, 'order_attachment_full_url': ['https://example.com/a.png', 'https://example.com/b.png'],
  'customer': {'id': 1, 'f_name': 'Jack', 'l_name': 'Daniel', 'phone': '123'}, 'is_guest': false,
  'delivery_address': {'contact_person_name': 'Jhone Doe', 'contact_person_number': '+880', 'address': 'Nice'},
  'extra_packaging_amount': 0, 'ref_bonus_amount': 0,
  'repeat_type': repeatLog?['repeat_type'], 'parent_order_id': parentId, 'display_id': parentId != null ? '100-B' : null,
  'is_repeat_parent': isParent, 'active_order_id': isParent == true ? 102 : null, 'repeat_log': repeatLog,
};

OrderDetailsModel _line(int id, {Map<String, dynamic>? prescriptionLine}) => OrderDetailsModel.fromJson({
  'id': id, 'price': 30, 'discount_on_item': 10, 'quantity': 2, 'variant': '', 'add_ons': [], 'prescription_line': prescriptionLine,
})..itemDetails = Item(id: id, name: 'Medicine $id');

const PharmacyBillingAmounts _amounts = (
  itemsPrice: 40, addOns: 0, subTotal: 40, discount: 0, couponDiscount: 0, referrerBonus: 0, tax: 0, taxIncluded: false,
  dmTips: 0, extraPackaging: 0, deliveryCharge: 10, proDiscount: 0, total: 50,
);

void main() {
  tearDown(Get.reset);

  group('prescription images', () {
    test('the images route carries the list and the tapped index', () {
      final Uri uri = Uri.parse(RouteHelper.getImagesRoute(images: ['https://x/a.png', 'https://x/b.png'], index: 1));
      expect(uri.path, RouteHelper.itemImages);
      expect(jsonDecode(utf8.decode(base64Url.decode(uri.queryParameters['images']!))), ['https://x/a.png', 'https://x/b.png']);
      expect(uri.queryParameters['index'], '1');
    });

    testWidgets('banner View opens the uploaded sheet; a tile opens the viewer on that image; Continue closes', (tester) async {
      Map<String, String?> opened = {};
      await tester.pumpWidget(GetMaterialApp(
        home: const Scaffold(body: PharmacyPrescriptionImagesWidget(images: ['https://x/a.png', 'https://x/b.png', 'https://x/c.png'])),
        getPages: [GetPage(name: RouteHelper.itemImages, page: () {
          opened = Map.of(Get.parameters);
          return const Scaffold(body: Text('viewer'));
        })],
      ));

      expect(find.text('prescription'), findsOneWidget);
      expect(find.text('prescription_has_been_uploaded'), findsOneWidget);

      await tester.tap(find.text('view'));
      await tester.pumpAndSettle();
      expect(find.text('uploaded_prescription'), findsOneWidget);
      expect(find.text('view_customer_uploaded_prescription_here'), findsOneWidget);
      final Finder tiles = find.descendant(of: find.byType(GridView), matching: find.byType(InkWell));
      expect(tiles, findsNWidgets(3));

      await tester.tap(tiles.at(1));
      await tester.pumpAndSettle();
      expect(find.text('viewer'), findsOneWidget);
      expect(opened['index'], '1');
      expect((jsonDecode(utf8.decode(base64Url.decode(opened['images']!))) as List).length, 3);

      Get.back();
      await tester.pumpAndSettle();
      await tester.tap(find.text('continue'));
      await tester.pumpAndSettle();
      expect(find.text('uploaded_prescription'), findsNothing);
      expect(find.text('prescription_has_been_uploaded'), findsOneWidget);
    });
  });

  group('prescription image viewer', () {
    testWidgets('opens on the tapped image, shows its file name and steps with the arrows', (tester) async {
      await tester.pumpWidget(const GetMaterialApp(home: PrescriptionImageViewerScreen(
        images: ['https://x/a.png', 'https://x/b.png', 'https://x/c.png'], initialIndex: 1,
      )));
      await tester.pump();
      expect(find.text('b.png'), findsOneWidget);
      expect(find.byIcon(Icons.arrow_back), findsOneWidget);
      expect(find.byIcon(Icons.arrow_forward), findsOneWidget);

      await tester.tap(find.byIcon(Icons.arrow_back));
      for(int i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      expect(find.text('a.png'), findsOneWidget);
      expect(find.byIcon(Icons.arrow_back), findsNothing); // first image: no back arrow
      expect(find.byIcon(Icons.arrow_forward), findsOneWidget);
      tester.takeException(); // network images cannot load in tests
    });
  });

  group('order list row', () {
    testWidgets('a repeat order row carries the repeat badge; a normal order does not', (tester) async {
      Get.put<SplashController>(_FakeSplash());
      await tester.pumpWidget(GetMaterialApp(home: Scaffold(body: Column(children: [
        OrderWidget(orderModel: OrderModel.fromJson(_orderJson(repeatLog: _repeatLog(dates: _weeklyDates), isParent: true)..['details_count'] = 2), hasDivider: false, isRunning: true),
        OrderWidget(orderModel: OrderModel.fromJson(_orderJson(id: 200)..['details_count'] = 1), hasDivider: false, isRunning: true),
      ]))));
      await tester.pump();
      expect(find.byType(RepeatOrderBadgeWidget), findsOneWidget);
      final double badgeY = tester.getCenter(find.byType(RepeatOrderBadgeWidget)).dy;
      expect((badgeY - tester.getCenter(find.text(' # 100')).dy).abs(), lessThan(12)); // on the "# 100" row
    });
  });

  group('models', () {
    test('a parent parses its repeat log', () {
      final OrderModel order = OrderModel.fromJson(_orderJson(repeatLog: _repeatLog(dates: _weeklyDates), isParent: true));
      expect(order.isRepeatParent, isTrue);
      expect(order.activeOrderId, 102);
      expect(order.repeatType, 'weekly');
      expect(order.repeatLog!.parentStatus, 'confirmed');
      expect(order.repeatLog!.canCancel, isTrue);
      expect(order.repeatLog!.totalAmount, 930);
      expect(order.repeatLog!.nextUpcoming!.displayId, '100-B');
      expect(order.repeatLog!.orders, hasLength(4));
      expect(order.toJson()['repeat_log']['orders'][0]['id'], 101);
    });

    test('a cancelled child drops out of the billed orders', () {
      final OrderModel order = OrderModel.fromJson(_orderJson(repeatLog: _repeatLog(dates: _weeklyDates), isParent: true));
      expect(order.repeatLog!.billedOrders, 2); // total_orders 3, canceled 1
    });

    test('a normal order has every repeat field null', () {
      final OrderModel order = OrderModel.fromJson(_orderJson(module: 'grocery'));
      expect([order.repeatType, order.parentOrderId, order.displayId, order.isRepeatParent, order.activeOrderId, order.isEditable, order.repeatLog], everyElement(isNull));
    });

    test('prescription_line: available first, alternative, none', () {
      final PrescriptionLineModel available = _line(1, prescriptionLine: {'type': 'available', 'alternative_for': null, 'first': true}).prescriptionLine!;
      expect(available.isAlternative, isFalse);
      expect(available.first, isTrue);
      final PrescriptionLineModel alternative = _line(2, prescriptionLine: {'type': 'alternative', 'alternative_for': 'Omeprazole 20 mg', 'first': false}).prescriptionLine!;
      expect(alternative.isAlternative, isTrue);
      expect(alternative.alternativeFor, 'Omeprazole 20 mg');
      expect(alternative.first, isFalse);
      expect(_line(3).prescriptionLine, isNull);
    });
  });

  group('helper', () {
    test('week days, months, custom labels, time and counts', () {
      expect(RepeatOrderHelper.weekDays(_weeklyDates), 'Saturday, Monday');
      expect(RepeatOrderHelper.months(['2026-01-05 10:00:00', '2026-01-20 10:00:00', '2026-02-05 10:00:00', '2026-04-05 10:00:00']), 'Jan, Feb, Apr');
      expect(RepeatOrderHelper.customDateLabels(['2026-09-24 11:00:00']), ['24 Sep 2026, (11:00 AM)']);
      expect(RepeatOrderHelper.time(_weeklyDates), '12:20 PM');
      expect(RepeatOrderHelper.time([]), '');
      expect(RepeatOrderHelper.padCount(7), '07');
      expect(RepeatOrderHelper.padCount(null), '00');
      expect(RepeatOrderHelper.dayDate('2026-11-07 12:20:00'), 'Saturday, 07-Nov-2026');
    });

    test('schedule dates are sorted and bad dates skipped', () {
      final List<RepeatLogOrderModel> orders = [
        RepeatLogOrderModel(scheduleAt: '2026-11-14 12:20:00'), RepeatLogOrderModel(scheduleAt: 'garbage'),
        RepeatLogOrderModel(), RepeatLogOrderModel(scheduleAt: '2026-11-07 12:20:00'),
      ];
      expect(RepeatOrderHelper.sortedScheduleDates(orders), ['2026-11-07 12:20:00', '2026-11-14 12:20:00']);
    });

    test('ISO and date-only values format; junk and null are skipped', () {
      Get.put<SplashController>(_FakeSplash());
      const String iso = '2026-11-07T12:20:00.000000Z';
      final DateTime local = DateTime.utc(2026, 11, 7, 12, 20).toLocal();
      final String isoDay = DateFormat('dd MMM yyyy').format(local);
      final String isoTime = DateFormat('hh:mm a').format(local);
      expect(RepeatOrderHelper.parseDate(iso), local);
      expect(RepeatOrderHelper.customDateLabels([iso]), ['$isoDay, ($isoTime)']);
      expect(RepeatOrderHelper.time([iso]), isoTime);
      expect(RepeatOrderHelper.dayDate(iso), DateFormat('EEEE, dd-MMM-yyyy').format(local));
      expect(RepeatOrderHelper.weekDays([iso]), DateFormat('EEEE').format(local));
      expect(RepeatOrderHelper.months([iso]), DateFormat('MMM').format(local));
      expect(RepeatOrderHelper.dayMonthAndTime(iso), '$isoDay, ${DateFormat('HH:mm').format(local)}');

      const String dateOnly = '2026-11-07';
      expect(RepeatOrderHelper.customDateLabels([dateOnly]), ['07 Nov 2026, (12:00 AM)']);
      expect(RepeatOrderHelper.time([dateOnly]), '12:00 AM');
      expect(RepeatOrderHelper.dayDate(dateOnly), 'Saturday, 07-Nov-2026');
      expect(RepeatOrderHelper.weekDays([dateOnly]), 'Saturday');
      expect(RepeatOrderHelper.months([dateOnly]), 'Nov');
      expect(RepeatOrderHelper.dayMonthAndTime(dateOnly), '07 Nov 2026, 00:00');
      // A naive value stays as-is, no zone shift.
      expect(RepeatOrderHelper.dayMonthAndTime('2026-11-07 12:20:00'), '07 Nov 2026, 12:20');

      expect(RepeatOrderHelper.parseDate('garbage'), isNull);
      expect(RepeatOrderHelper.parseDate(null), isNull);
      expect(RepeatOrderHelper.sortedScheduleDates([
        RepeatLogOrderModel(scheduleAt: dateOnly), RepeatLogOrderModel(scheduleAt: 'garbage'), RepeatLogOrderModel(), RepeatLogOrderModel(scheduleAt: iso),
      ]), [dateOnly, iso]);
    });

    test('groups keep their order, omit empty and drop unknown', () {
      final RepeatLogModel log = RepeatLogModel.fromJson(_repeatLog(dates: _weeklyDates));
      final Map<String, List<RepeatLogOrderModel>> groups = RepeatOrderHelper.groupOrders(log.orders);
      expect(groups.keys, ['ongoing', 'completed', 'canceled']);
      expect(groups['ongoing']!.single.id, 102);
      expect(RepeatOrderHelper.groupOrders(null), isEmpty);
    });
  });

  group('repository', () {
    late SharedPreferences preferences;
    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      preferences = await SharedPreferences.getInstance();
    });

    test('cancel repeat order puts order_id and reason without handling errors', () async {
      final _FakeApiClient api = _FakeApiClient(const Response(statusCode: 403, statusText: 'You can not cancel after confirm'));
      final OrderRepository repository = OrderRepository(apiClient: api, sharedPreferences: preferences);
      final ResponseModel failed = await repository.cancelRepeatOrder(100, 'Changed mind');
      expect(api.uri, '/api/v1/vendor/cancel-repeat-order');
      expect(api.body, {'order_id': 100, 'reason': 'Changed mind'});
      expect(api.handleError, isFalse);
      expect(failed.isSuccess, isFalse);
      expect(failed.message, 'You can not cancel after confirm');

      api.response = const Response(statusCode: 200, body: {'message': 'Canceled', 'canceled_orders': 2});
      final ResponseModel ok = await repository.cancelRepeatOrder(100, 'Changed mind');
      expect(ok.isSuccess, isTrue);
      expect(ok.message, 'Canceled');
    });

    test('order details with no lines is empty, not an error', () async {
      final _FakeApiClient api = _FakeApiClient(const Response(statusCode: 200, body: []));
      expect(await OrderRepository(apiClient: api, sharedPreferences: preferences).getOrderDetails(5), isEmpty);
    });
  });

  group('controller lines', () {
    late _FakeOrderService service;
    late OrderController controller;
    setUp(() {
      service = _FakeOrderService();
      controller = OrderController(orderServiceInterface: service);
    });

    Future<void> load(OrderModel order) async {
      service.order = order;
      await controller.getOrderDetails(order.id ?? 5);
    }

    test('a pharmacy prescription order fetches its lines', () async {
      await load(OrderModel(id: 5, moduleType: 'pharmacy', prescriptionOrder: true));
      service.details = [_line(1)];
      await controller.getOrderItemsDetails(5);
      expect(service.detailCalls, [5]);
      expect(controller.orderDetailsModel, hasLength(1));
    });

    test('another module prescription order gets no lines and no fetch', () async {
      await load(OrderModel(id: 5, moduleType: 'grocery', prescriptionOrder: true));
      await controller.getOrderItemsDetails(5);
      expect(service.detailCalls, isEmpty);
      expect(controller.orderDetailsModel, isEmpty);
    });

    test('a parent fetches its active child, a failed pharmacy fetch is empty', () async {
      await load(OrderModel(id: 100, moduleType: 'pharmacy', prescriptionOrder: false, isRepeatParent: true, activeOrderId: 102));
      service.details = null;
      await controller.getOrderItemsDetails(100);
      expect(service.detailCalls, [102]);
      expect(controller.orderDetailsModel, isEmpty);
    });

    test('an invoice read leaves the order on screen alone; restore puts one back', () async {
      await load(OrderModel(id: 100, moduleType: 'pharmacy', prescriptionOrder: false));
      service.order = OrderModel(id: 101, moduleType: 'pharmacy');
      service.details = [_line(1)];
      final invoice = await controller.loadOrderForInvoice(101);
      expect(invoice.order!.id, 101);
      expect(invoice.details, hasLength(1));
      expect(controller.orderModel!.id, 100);

      final OrderModel shown = controller.orderModel!;
      await controller.getOrderDetails(101);
      controller.restoreOrderData(shown, []);
      expect(controller.orderModel!.id, 100);
      expect(controller.orderDetailsModel, isEmpty);
    });

    test('a late order response for another id leaves the shown order', () async {
      await load(OrderModel(id: 100, moduleType: 'pharmacy', prescriptionOrder: false));
      controller.setShownOrderId(100);
      service.orders[102] = OrderModel(id: 102, moduleType: 'pharmacy', prescriptionOrder: false);
      service.gates[102] = Completer<void>();
      final Future<void> late = controller.getOrderDetails(102);
      service.gates[102]!.complete();
      await late;
      expect(controller.orderModel!.id, 100);
    });

    test('late lines of a popped child do not replace the restored parent lines', () async {
      final OrderModel parent = OrderModel(id: 100, moduleType: 'pharmacy', prescriptionOrder: false);
      await load(OrderModel(id: 102, moduleType: 'pharmacy', prescriptionOrder: false));
      controller.setShownOrderId(102);
      service.details = [_line(2), _line(3)];
      service.gates[102] = Completer<void>();
      final Future<void> late = controller.getOrderItemsDetails(102);
      controller.restoreOrderData(parent, [_line(1)]);
      service.gates[102]!.complete();
      await late;
      expect(controller.orderModel!.id, 100);
      expect(controller.orderDetailsModel, hasLength(1));
    });

    test('a silent reload keeps the lines while loading', () async {
      await load(OrderModel(id: 5, moduleType: 'pharmacy', prescriptionOrder: false));
      service.details = [_line(1)];
      await controller.getOrderItemsDetails(5);
      service.details = null;
      final Future<void> reload = controller.getOrderItemsDetails(5, silent: true);
      expect(controller.orderDetailsModel, hasLength(1));
      await reload;
      expect(controller.orderDetailsModel, hasLength(1));
    });
  });

  group('pharmacy body', () {
    setUp(() {
      Get.put<SplashController>(_FakeSplash());
      Get.put<ProfileController>(_FakeProfile());
    });

    Future<({List<int> tabs, List<String> routes})> pump(WidgetTester tester, OrderModel order, {int tabIndex = 0, List<OrderDetailsModel>? lines}) async {
      final List<int> tabs = [];
      final List<String> routes = [];
      await tester.pumpWidget(GetMaterialApp(home: Scaffold(body: PharmacyOrderDetailsBodyWidget(
        order: order, orderDetails: lines ?? [_line(1)], amounts: _amounts, tabIndex: tabIndex,
        onTabChanged: tabs.add, onPushRoute: (route) async => routes.add(route),
      ))));
      return (tabs: tabs, routes: routes);
    }

    testWidgets('billing has a Subtotal row after VAT: items after discounts plus VAT', (tester) async {
      await pump(tester, OrderModel.fromJson(_orderJson()));
      final double subtotalY = tester.getTopLeft(find.text('subtotal')).dy;
      expect(subtotalY, greaterThan(tester.getTopLeft(find.text('item_price')).dy));
      expect(subtotalY, lessThan(tester.getTopLeft(find.text('total')).dy));
      expect(find.text('delivery_man_tips'), findsNothing); // 0 tips: the row is left out
      // _amounts: items 40, no discounts, no VAT -> subtotal 40.
      expect(find.text(PriceConverterHelper.convertPrice(40)), findsNWidgets(2)); // item price and subtotal
    });

    testWidgets('a take-away order without a delivery address still shows the customer (name and phone)', (tester) async {
      await pump(tester, OrderModel.fromJson(_orderJson()..remove('delivery_address')..['order_type'] = 'take_away'));
      expect(find.text('customer_details'), findsOneWidget);
      expect(find.text('Jack Daniel'), findsOneWidget);
      expect(find.text('123'), findsOneWidget);
    });

    testWidgets('payment details show the real method, one row per payment (like the user app)', (tester) async {
      // A single digital payment: its method and the order total, not "Cash".
      await pump(tester, OrderModel.fromJson(_orderJson()..['payment_method'] = 'digital_payment'..['payment_status'] = 'paid'));
      expect(find.text('digital_payment'), findsOneWidget);
      expect(find.text('cash'), findsNothing);
      expect(find.byIcon(Icons.credit_card), findsOneWidget);

      // A partial payment: one row per payment with its own method and amount.
      await pump(tester, OrderModel.fromJson(_orderJson()
        ..['payment_method'] = 'partial_payment'
        ..['payments'] = [
          {'id': 1, 'order_id': 100, 'amount': 50, 'payment_status': 'paid', 'payment_method': 'wallet'},
          {'id': 2, 'order_id': 100, 'amount': 250, 'payment_status': 'unpaid', 'payment_method': 'cash_on_delivery'},
        ]));
      expect(find.text('wallet'), findsOneWidget);
      expect(find.text('cash_on_delivery'), findsOneWidget);
      expect(find.byIcon(Icons.account_balance_wallet), findsOneWidget);
    });

    testWidgets('activity log chips show the group: Completed, not Delivered', (tester) async {
      await pump(tester, OrderModel.fromJson(_orderJson(id: 102, repeatLog: _repeatLog(dates: _weeklyDates), isParent: false, parentId: 100)), tabIndex: 1);
      expect(find.text('delivered'), findsNothing);
      expect(find.descendant(of: find.byType(PharmacyRepeatStatusChipWidget), matching: find.text('completed')), findsOneWidget);
    });

    testWidgets('normal order: medicine headings and the prescription banner, no tabs', (tester) async {
      await pump(tester, OrderModel.fromJson(_orderJson()), lines: [
        _line(1, prescriptionLine: {'type': 'available', 'first': true}),
        _line(2, prescriptionLine: {'type': 'available', 'first': false}),
        _line(3, prescriptionLine: {'type': 'alternative', 'alternative_for': 'Omeprazole', 'first': true}),
      ]);
      expect(find.text('available_medicine'), findsOneWidget);
      expect(find.text('alternative_medicine'), findsOneWidget);
      expect(find.text('alternative_for: Omeprazole'), findsOneWidget);
      expect(find.text('prescription'), findsOneWidget);
      expect(find.text('prescription_has_been_uploaded'), findsOneWidget);
      expect(find.text('activity_log'), findsNothing);
      expect(find.text('billing_summary'), findsOneWidget);
    });

    testWidgets('an alternative heading still shows once when its first line is in a BOGO group', (tester) async {
      await pump(tester, OrderModel.fromJson(_orderJson()), lines: [
        _line(1, prescriptionLine: {'type': 'available', 'first': true}),
        _line(2, prescriptionLine: {'type': 'alternative', 'first': true})..bogoGroupId = 'g1',
        _line(3, prescriptionLine: {'type': 'alternative', 'first': false})..bogoGroupId = 'g1'..isFreeItem = 1,
        _line(4, prescriptionLine: {'type': 'alternative', 'first': false}),
        _line(5),
      ]);
      expect(find.text('available_medicine'), findsOneWidget);
      expect(find.text('alternative_medicine'), findsOneWidget);
      expect(tester.getTopLeft(find.text('alternative_medicine')).dy < tester.getTopLeft(find.text('Medicine 2')).dy, isTrue);
      expect(tester.getTopLeft(find.text('Medicine 1')).dy < tester.getTopLeft(find.text('alternative_medicine')).dy, isTrue);
    });

    testWidgets('ISO and date-only schedule values render without an exception', (tester) async {
      final Map<String, dynamic> log = _repeatLog(type: 'custom', dates: ['2026-11-07T12:20:00.000000Z', '2026-11-09', 'garbage']);
      log['next_upcoming']['schedule_at'] = '2026-11-09T12:00:00.000000Z';
      final Map<String, dynamic> json = _orderJson(id: 102, repeatLog: log, isParent: false, parentId: 100)..['schedule_at'] = '2026-11-09';
      await pump(tester, OrderModel.fromJson(json));
      expect(tester.takeException(), isNull);
      expect(find.text('schedule_date'), findsOneWidget);
      await pump(tester, OrderModel.fromJson(json), tabIndex: 1);
      expect(tester.takeException(), isNull);
      await pump(tester, OrderModel.fromJson(_orderJson(repeatLog: log, isParent: true)));
      expect(tester.takeException(), isNull);
      expect(find.text('next_upcoming # 100-B'), findsOneWidget);
      expect(find.text('09 Nov 2026, (12:00 AM)'), findsOneWidget);
    });

    testWidgets('weekly parent: tabs, next upcoming, week days and its links', (tester) async {
      final result = await pump(tester, OrderModel.fromJson(_orderJson(repeatLog: _repeatLog(dates: _weeklyDates), isParent: true)));
      expect(find.text('activity_log'), findsOneWidget);
      expect(find.text('next_upcoming # 100-B'), findsOneWidget);
      expect(find.text('week_days'), findsOneWidget);
      expect(find.text('Saturday, Monday'), findsOneWidget);
      expect(find.text('selected_month'), findsNothing);

      await tester.ensureVisible(find.text('view_all_order'));
      await tester.tap(find.text('view_all_order'));
      expect(result.tabs, [1]);

      await tester.ensureVisible(find.text('view_details'));
      await tester.tap(find.text('view_details'));
      expect(result.routes, [RouteHelper.getOrderDetailsRoute(102)]);
    });

    testWidgets('monthly parent shows the selected months', (tester) async {
      await pump(tester, OrderModel.fromJson(_orderJson(repeatLog: _repeatLog(type: 'monthly', dates: _weeklyDates), isParent: true)));
      expect(find.text('selected_month'), findsOneWidget);
      expect(find.text('Nov'), findsOneWidget);
      expect(find.text('week_days'), findsNothing);
    });

    testWidgets('custom parent lists every date', (tester) async {
      await pump(tester, OrderModel.fromJson(_orderJson(repeatLog: _repeatLog(type: 'custom', dates: _weeklyDates), isParent: true)));
      expect(find.text('order_date_and_time'), findsOneWidget);
      for(final String label in RepeatOrderHelper.customDateLabels(_weeklyDates)) {
        expect(find.text(label), findsOneWidget);
      }
      expect(find.text('time'), findsNothing);
    });

    testWidgets('child: schedule date; no delivery man section until one is assigned', (tester) async {
      await pump(tester, OrderModel.fromJson(_orderJson(id: 102, repeatLog: _repeatLog(dates: _weeklyDates), isParent: false, parentId: 100)));
      expect(find.text('order # 100-B'), findsOneWidget);
      expect(find.text('schedule_date'), findsOneWidget);
      expect(find.text('delivery_man'), findsNothing);
      expect(find.textContaining('assign'), findsNothing);
      expect(find.text('next_upcoming # 100-B'), findsNothing);
    });

    testWidgets('child with an assigned delivery man shows the section with name and phone', (tester) async {
      final Map<String, dynamic> json = _orderJson(id: 102, repeatLog: _repeatLog(dates: _weeklyDates), isParent: false, parentId: 100)
        ..['delivery_man'] = {'id': 7, 'f_name': 'Jon', 'l_name': 'Doe', 'phone': '+8801700000000'};
      await pump(tester, OrderModel.fromJson(json));
      expect(find.text('delivery_man'), findsOneWidget);
      expect(find.text('Jon Doe'), findsOneWidget);
      expect(find.text('+8801700000000'), findsOneWidget);
      expect(find.textContaining('assign'), findsNothing);
    });

    testWidgets('activity log: groups in order, open a child, current one disabled', (tester) async {
      final result = await pump(tester, OrderModel.fromJson(_orderJson(id: 102, repeatLog: _repeatLog(dates: _weeklyDates), isParent: false, parentId: 100)), tabIndex: 1);
      final double ongoing = tester.getTopLeft(find.text('ongoing_order')).dy;
      final double completed = tester.getTopLeft(find.text('completed').first).dy; // the group title (the chip says it too)
      final double canceled = tester.getTopLeft(find.text('canceled').first).dy;
      expect(ongoing < completed && completed < canceled, isTrue);
      expect(find.text('item_info'), findsNothing);
      expect(find.textContaining('reassigned', findRichText: true), findsNothing);

      // 102 (ongoing, first card) is the order on screen.
      await tester.tap(find.byIcon(Icons.more_vert).first);
      await tester.pumpAndSettle();
      expect(tester.widget<PopupMenuItem<int>>(find.byType(PopupMenuItem<int>)).enabled, isFalse);
      expect(find.text('download_invoice'), findsNothing);
      await tester.tapAt(Offset.zero);
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.more_vert).at(1));
      await tester.pumpAndSettle();
      await tester.tap(find.text('order_details').last);
      await tester.pumpAndSettle();
      expect(result.routes, [RouteHelper.getOrderDetailsRoute(101)]);
    });

    testWidgets('a card tap opens its order; the current order card does nothing', (tester) async {
      final result = await pump(tester, OrderModel.fromJson(_orderJson(id: 102, repeatLog: _repeatLog(dates: _weeklyDates), isParent: false, parentId: 100)), tabIndex: 1);
      await tester.tap(find.text('order_id #100-B'));
      await tester.pumpAndSettle();
      expect(result.routes, isEmpty);
      await tester.ensureVisible(find.text('order_id #100-A'));
      await tester.tap(find.text('order_id #100-A'));
      await tester.pumpAndSettle();
      expect(result.routes, [RouteHelper.getOrderDetailsRoute(101)]);
    });
  });

  group('parent bottom bar', () {
    late _FakeSplash splash;
    setUp(() {
      splash = _FakeSplash();
      Get.put<SplashController>(splash);
      Get.put<OrderController>(OrderController(orderServiceInterface: _FakeOrderService()));
    });

    Future<void> pump(WidgetTester tester, Map<String, dynamic> repeatLog) => tester.pumpWidget(GetMaterialApp(home: Scaffold(
      body: PharmacyRepeatParentBottomWidget(order: OrderModel.fromJson(_orderJson(repeatLog: repeatLog, isParent: true))),
    )));

    testWidgets('pending: confirm, and cancel with the store-cancel setting', (tester) async {
      await pump(tester, _repeatLog(parentStatus: 'pending', dates: _weeklyDates));
      expect(find.text('confirm'), findsOneWidget);
      expect(find.text('cancel'), findsOneWidget);
      expect(find.text('cancel_repeat_order'), findsNothing);

      splash.canceledByStore = false;
      await pump(tester, _repeatLog(parentStatus: 'pending', dates: _weeklyDates));
      await tester.pump();
      expect(find.text('cancel'), findsNothing);
    });

    testWidgets('both cancel buttons explain that only pending orders are canceled', (tester) async {
      await pump(tester, _repeatLog(dates: _weeklyDates));
      await tester.tap(find.text('cancel_repeat_order'));
      await tester.pump(const Duration(milliseconds: 500)); // the reasons dialog shows a spinner
      expect(find.text('cancel_repeat_order_note'), findsOneWidget);
      Get.back();
      await tester.pump(const Duration(milliseconds: 500)); // the reasons dialog shows a spinner

      await pump(tester, _repeatLog(parentStatus: 'pending', dates: _weeklyDates));
      await tester.tap(find.text('cancel'));
      await tester.pump(const Duration(milliseconds: 500)); // the reasons dialog shows a spinner
      expect(find.text('cancel_repeat_order_note'), findsOneWidget);
      Get.back();
      await tester.pump(const Duration(milliseconds: 500)); // the reasons dialog shows a spinner
    });

    testWidgets('confirmed: cancel repeat order only while it can cancel', (tester) async {
      await pump(tester, _repeatLog(dates: _weeklyDates));
      expect(find.text('cancel_repeat_order'), findsOneWidget);
      expect(find.text('confirm'), findsNothing);

      await pump(tester, _repeatLog(canCancel: false, dates: _weeklyDates));
      expect(find.byType(CustomButtonWidget), findsNothing);
    });
  });

  group('screen branch', () {
    late _FakeOrderService service;
    setUp(() {
      service = _FakeOrderService();
      Get.put<SplashController>(_FakeSplash());
      Get.put<ProfileController>(_FakeProfile());
      Get.put<OrderController>(OrderController(orderServiceInterface: service));
    });

    testWidgets('a pharmacy order renders the pharmacy body', (tester) async {
      service.order = OrderModel.fromJson(_orderJson());
      await tester.pumpWidget(const GetMaterialApp(home: OrderDetailsScreen(orderId: 100, isRunningOrder: false)));
      await tester.pump();
      expect(find.byType(PharmacyOrderDetailsBodyWidget), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('a grocery order renders the existing tree', (tester) async {
      service.order = OrderModel.fromJson(_orderJson(module: 'grocery'));
      await tester.pumpWidget(const GetMaterialApp(home: OrderDetailsScreen(orderId: 100, isRunningOrder: false)));
      await tester.pump();
      expect(find.byType(PharmacyOrderDetailsBodyWidget), findsNothing);
      expect(find.text('order_date:'), findsOneWidget);
      expect(find.text('general_info'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    });
  });

  group('screen back from a child', () {
    late _FakeOrderService service;
    setUp(() {
      service = _FakeOrderService();
      Get.put<LocalizationController>(_FakeLocalization());
      Get.put<SplashController>(_FakeSplash());
      Get.put<ProfileController>(_FakeProfile());
      Get.put<OrderController>(OrderController(orderServiceInterface: service));
    });

    testWidgets('a child popped before its first load leaves the parent and no timer', (tester) async {
      service.orders[100] = OrderModel.fromJson(_orderJson(repeatLog: _repeatLog(dates: _weeklyDates), isParent: true, status: 'confirmed'));
      service.orders[102] = OrderModel.fromJson(_orderJson(id: 102, repeatLog: _repeatLog(dates: _weeklyDates), isParent: false, parentId: 100, status: 'confirmed'));
      await tester.pumpWidget(GetMaterialApp(
        home: const OrderDetailsScreen(orderId: 100, isRunningOrder: false),
        getPages: [GetPage(name: RouteHelper.orderDetails, page: () => OrderDetailsScreen(orderId: int.parse(Get.parameters['id']!), isRunningOrder: false))],
      ));
      await tester.pump();
      await tester.pump();
      expect(find.text('next_upcoming # 100-B'), findsOneWidget);

      service.gates[102] = Completer<void>();
      await tester.ensureVisible(find.text('view_details'));
      await tester.tap(find.text('view_details'));
      await tester.pump(const Duration(seconds: 1));
      expect(service.orderCalls.last, 102);
      Get.back();
      await tester.pump(const Duration(seconds: 1));
      service.gates[102]!.complete();
      await tester.pump(const Duration(seconds: 1));

      expect(Get.find<OrderController>().orderModel!.id, 100);
      expect(find.text('next_upcoming # 100-B'), findsOneWidget);
      final int childCalls = service.orderCalls.where((id) => id == 102).length;
      await tester.pump(const Duration(seconds: 11));
      await tester.pump(const Duration(seconds: 11));
      expect(service.orderCalls.where((id) => id == 102).length, childCalls);
      expect(Get.find<OrderController>().orderModel!.id, 100);
      await tester.pumpWidget(const SizedBox());
    });

    void seedSeries() {
      service.orders[100] = OrderModel.fromJson(_orderJson(repeatLog: _repeatLog(dates: _weeklyDates), isParent: true, status: 'confirmed'));
      for(final (int id, String displayId) in [(101, '100-A'), (102, '100-B'), (103, '100-C')]) {
        service.orders[id] = OrderModel.fromJson(_orderJson(id: id, repeatLog: _repeatLog(dates: _weeklyDates), isParent: false, parentId: 100, status: 'confirmed')
          ..['display_id'] = displayId);
      }
    }

    Future<void> pumpApp(WidgetTester tester, int homeId) async {
      await tester.pumpWidget(GetMaterialApp(
        home: OrderDetailsScreen(orderId: homeId, isRunningOrder: false),
        getPages: [GetPage(name: RouteHelper.orderDetails, page: () => OrderDetailsScreen(
          orderId: int.parse(Get.parameters['id']!), isRunningOrder: false, fromNotification: Get.parameters['from'] == 'true',
        ))],
      ));
      await tester.pump();
      await tester.pump();
    }

    Future<void> openFromActivityLog(WidgetTester tester, String displayId) async {
      await tester.tap(find.text('activity_log'));
      await tester.pump();
      await tester.ensureVisible(find.text('order_id #$displayId'));
      await tester.tap(find.text('order_id #$displayId'));
      await tester.pumpAndSettle();
    }

    testWidgets('child hops replace each other and one back lands on the quiet series', (tester) async {
      seedSeries();
      await pumpApp(tester, 100);
      expect(find.text('all_order_summary'), findsOneWidget);

      await openFromActivityLog(tester, '100-A');
      expect(find.text('order # 100-A'), findsOneWidget);

      await openFromActivityLog(tester, '100-B');
      // No early wake-up: the series has not restored or polled while 102 is on top.
      expect(Get.find<OrderController>().orderModel!.id, 102);
      expect(find.text('order # 100-B'), findsOneWidget);
      final int seriesCalls = service.orderCalls.where((id) => id == 100).length;
      await tester.pump(const Duration(seconds: 11));
      expect(service.orderCalls.where((id) => id == 100).length, seriesCalls);
      expect(Get.find<OrderController>().orderModel!.id, 102);
      expect(find.text('order # 100-B'), findsOneWidget);

      await openFromActivityLog(tester, '100-C');
      expect(Get.find<OrderController>().orderModel!.id, 103);
      expect(find.text('order # 100-C'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.arrow_back_ios));
      await tester.pumpAndSettle();
      expect(find.byType(OrderDetailsScreen), findsOneWidget);
      // The series kept the Activity Log tab it opened 101 from.
      await tester.tap(find.text('order_details').first);
      await tester.pump();
      expect(find.text('all_order_summary'), findsOneWidget);
      expect(Get.find<OrderController>().orderModel!.id, 100);
      expect(Get.find<OrderController>().seriesScreenOrderId, isNull);
      expect(Get.find<OrderController>().siblingHop, isNull);

      final int callsAtReturn = service.orderCalls.length;
      await tester.pump(const Duration(seconds: 11));
      await tester.pump(const Duration(seconds: 11));
      final List<int> after = service.orderCalls.sublist(callsAtReturn);
      expect(after, isNotEmpty);
      expect(after.every((id) => id == 100), isTrue);
      expect(Get.find<OrderController>().orderModel!.id, 100);
      expect(find.text('all_order_summary'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('a child opened with no series beneath goes back to the series', (tester) async {
      seedSeries();
      await pumpApp(tester, 102);
      expect(find.text('order # 100-B'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.arrow_back_ios));
      await tester.pumpAndSettle();
      expect(find.byType(OrderDetailsScreen), findsOneWidget);
      expect(Get.key.currentState!.canPop(), isFalse);
      expect(find.text('all_order_summary'), findsOneWidget);
      expect(Get.find<OrderController>().orderModel!.id, 100);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('system back of a child with no series beneath also goes to the series', (tester) async {
      seedSeries();
      await pumpApp(tester, 102);
      await openFromActivityLog(tester, '100-A');
      expect(find.text('order # 100-A'), findsOneWidget);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(OrderDetailsScreen), findsOneWidget);
      expect(find.text('all_order_summary'), findsOneWidget);
      expect(Get.find<OrderController>().siblingHop, isNull);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('series back and a grocery order back still just pop', (tester) async {
      seedSeries();
      service.orders[200] = OrderModel.fromJson(_orderJson(id: 200, module: 'grocery', status: 'confirmed'));
      await tester.pumpWidget(GetMaterialApp(
        home: const Scaffold(body: Text('home')),
        getPages: [GetPage(name: RouteHelper.orderDetails, page: () => OrderDetailsScreen(orderId: int.parse(Get.parameters['id']!), isRunningOrder: false))],
      ));
      for(final int id in [100, 200]) {
        Get.toNamed(RouteHelper.getOrderDetailsRoute(id));
        await tester.pumpAndSettle();
        expect(find.byType(OrderDetailsScreen), findsOneWidget);
        await tester.tap(find.byIcon(Icons.arrow_back_ios));
        await tester.pumpAndSettle();
        expect(find.byType(OrderDetailsScreen), findsNothing);
        expect(find.text('home'), findsOneWidget);
      }
      await tester.pumpWidget(const SizedBox());
    });
  });

  group('screen bottom bar', () {
    late _FakeOrderService service;
    setUp(() {
      service = _FakeOrderService();
      Get.put<LocalizationController>(_FakeLocalization());
      Get.put<SplashController>(_FakeSplash());
      Get.put<ProfileController>(_FakeProfile());
      Get.put<OrderController>(OrderController(orderServiceInterface: service));
    });

    Future<void> pumpScreen(WidgetTester tester, OrderModel order) async {
      service.order = order;
      await tester.pumpWidget(GetMaterialApp(home: OrderDetailsScreen(orderId: order.id!, isRunningOrder: false)));
      await tester.pump();
      await tester.pump();
    }

    testWidgets('each screen shows its own status from the server: series vs sub-order, never mixed', (tester) async {
      // Series is confirmed while its current sub-order (102 in repeat_log) is processing.
      await pumpScreen(tester, OrderModel.fromJson(_orderJson(repeatLog: _repeatLog(dates: _weeklyDates), isParent: true, status: 'confirmed')));
      expect(find.text('repeat_order_details'), findsOneWidget);
      expect(find.text('order_is confirmed'), findsOneWidget);
      expect(find.text('order_is processing'), findsNothing);
      await tester.pumpWidget(const SizedBox());

      // The sub-order's own screen shows the sub-order's own status.
      await pumpScreen(tester, OrderModel.fromJson(_orderJson(id: 102, repeatLog: _repeatLog(dates: _weeklyDates), isParent: false, parentId: 100, status: 'processing')));
      expect(find.text('order_is processing'), findsOneWidget);
      expect(find.text('order_is confirmed'), findsNothing);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('the status line is coloured by status on pharmacy orders: pending is not green', (tester) async {
      await pumpScreen(tester, OrderModel.fromJson(_orderJson(status: 'pending')));
      final BuildContext context = tester.element(find.byType(OrderDetailsScreen));
      final Text pending = tester.widget<Text>(find.textContaining('order_is').first);
      expect(pending.data, contains('pending'));
      expect(pending.style!.color, Theme.of(context).colorScheme.tertiary);
      expect(pending.style!.color, isNot(Theme.of(context).primaryColor));
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('a sub-order of a series not yet accepted shows no bottom actions; once accepted, its normal bar', (tester) async {
      // Series pending: the sub-order (status pending) would otherwise show Confirm / Cancel.
      await pumpScreen(tester, OrderModel.fromJson(_orderJson(id: 102, repeatLog: _repeatLog(parentStatus: 'pending', dates: _weeklyDates), isParent: false, parentId: 100, status: 'pending')));
      expect(find.text('confirm'), findsNothing);
      expect(find.text('cancel'), findsNothing);
      expect(find.byType(SliderButtonWidget), findsNothing);
      expect(find.byType(PharmacyRepeatParentBottomWidget), findsNothing);
      expect(find.text('order # 100-B'), findsOneWidget); // the details themselves still show
      await tester.pumpWidget(const SizedBox());

      // Series accepted: the same sub-order gets its normal actions back.
      await pumpScreen(tester, OrderModel.fromJson(_orderJson(id: 102, repeatLog: _repeatLog(parentStatus: 'confirmed', dates: _weeklyDates), isParent: false, parentId: 100, status: 'pending')));
      expect(find.text('confirm'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('a confirmed parent shows only the parent bar', (tester) async {
      await pumpScreen(tester, OrderModel.fromJson(_orderJson(repeatLog: _repeatLog(dates: _weeklyDates), isParent: true, status: 'confirmed')));
      expect(find.byType(PharmacyRepeatParentBottomWidget), findsOneWidget);
      expect(find.byType(SliderButtonWidget), findsNothing);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('a pending parent shows confirm and cancel once each', (tester) async {
      await pumpScreen(tester, OrderModel.fromJson(_orderJson(repeatLog: _repeatLog(parentStatus: 'pending', dates: _weeklyDates), isParent: true, status: 'pending')));
      expect(find.text('confirm'), findsOneWidget);
      expect(find.text('cancel'), findsOneWidget);
      expect(find.byType(SliderButtonWidget), findsNothing);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('a confirmed child shows the slider on tab 0 and nothing on the activity log', (tester) async {
      await pumpScreen(tester, OrderModel.fromJson(_orderJson(id: 102, repeatLog: _repeatLog(dates: _weeklyDates), isParent: false, parentId: 100, status: 'confirmed')));
      expect(find.byType(SliderButtonWidget), findsOneWidget);
      await tester.tap(find.text('activity_log'));
      await tester.pump();
      expect(find.byType(SliderButtonWidget), findsNothing);
      expect(find.byType(PharmacyRepeatParentBottomWidget), findsNothing);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('a confirmed grocery order still shows the slider', (tester) async {
      await pumpScreen(tester, OrderModel.fromJson(_orderJson(module: 'grocery', status: 'confirmed')));
      expect(find.byType(SliderButtonWidget), findsOneWidget);
      expect(find.byType(PharmacyOrderDetailsBodyWidget), findsNothing);
      await tester.pumpWidget(const SizedBox());
    });
  });
}
