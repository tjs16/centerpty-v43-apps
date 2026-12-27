import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:sixam_mart_store/features/auth/controllers/auth_controller.dart';
import 'package:sixam_mart_store/features/auth/domain/services/auth_service_interface.dart';
import 'package:sixam_mart_store/features/home/controllers/provider_my_stores_controller.dart';
import 'package:sixam_mart_store/features/home/domain/models/provider_my_store_model.dart';
import 'package:sixam_mart_store/features/home/domain/services/provider_my_stores_service_interface.dart';
import 'package:sixam_mart_store/features/profile/controllers/profile_controller.dart';
import 'package:sixam_mart_store/features/profile/domain/services/profile_service_interface.dart';
import 'package:sixam_mart_store/features/rental_module/profile/controllers/taxi_profile_controller.dart';
import 'package:sixam_mart_store/features/rental_module/profile/domain/services/taxi_profile_service_interface.dart';
import 'package:sixam_mart_store/features/notification/domain/models/notification_body_model.dart';
import 'package:sixam_mart_store/features/notification/domain/models/notification_model.dart';
import 'package:sixam_mart_store/helper/notification_helper.dart';
import 'package:sixam_mart_store/helper/route_helper.dart';

final List<String> _calls = [];

class _AuthService implements AuthServiceInterface {
  @override
  bool isNotificationActive() => false;
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _ProfileService implements ProfileServiceInterface {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _TaxiService implements TaxiProfileServiceInterface {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _StoresService implements ProviderMyStoresServiceInterface {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Auth extends AuthController {
  final int? openStoreId;
  _Auth(this.openStoreId) : super(authServiceInterface: _AuthService());
  @override
  int? get selectedStoreId => openStoreId;
  @override
  String getModuleType() => 'food';
  @override
  Future<void> switchToStore({required int storeId, required int? moduleId, required String? moduleType, bool isPending = false, String page = 'home'}) async {
    _calls.add('switch $storeId $moduleType pending=$isPending');
  }
}

class _Profile extends ProfileController {
  _Profile() : super(profileServiceInterface: _ProfileService());
  @override
  Future<void> getProfile() async => _calls.add('profile');
}

class _Taxi extends TaxiProfileController {
  _Taxi() : super(taxiProfileServiceInterface: _TaxiService());
  @override
  Future<void> getProfile() async => _calls.add('taxi profile');
}

class _Stores extends ProviderMyStoresController {
  List<ProviderMyStoreModel>? stores;
  final List<ProviderMyStoreModel> afterReload;
  _Stores(this.stores, this.afterReload) : super(myStoresServiceInterface: _StoresService());
  @override
  List<ProviderMyStoreModel>? get storeList => stores;
  @override
  Future<void> getMyStores({String? sort}) async {
    _calls.add('reload');
    stores = afterReload;
  }
}

void main() {
  ProviderMyStoreModel store(int id, String type, {String status = 'approved'}) => ProviderMyStoreModel(id: id, moduleId: 1, moduleType: type, approvalStatus: status);

  void setUpControllers({int? openStoreId, List<ProviderMyStoreModel>? stores, List<ProviderMyStoreModel> afterReload = const []}) {
    _calls.clear();
    Get.reset();
    Get.put<AuthController>(_Auth(openStoreId));
    Get.put<ProfileController>(_Profile());
    Get.put<TaxiProfileController>(_Taxi());
    Get.put<ProviderMyStoresController>(_Stores(stores, afterReload));
  }

  /// Pumps so the wait for the next frame, after a store switch, completes.
  Future<void> open(WidgetTester tester, int? storeId) async {
    final Future<void> routing = NotificationHelper.openInStore(storeId, () => _calls.add('destination'));
    await tester.pump();
    await tester.pump();
    await routing;
  }

  testWidgets('no store id: the destination opens as before, with no store switch', (tester) async {
    setUpControllers(stores: [store(1, 'food')]);
    await open(tester, null);
    expect(_calls, ['destination']);
  });

  testWidgets('the store already open: no switch', (tester) async {
    setUpControllers(openStoreId: 1, stores: [store(1, 'food')]);
    await open(tester, 1);
    expect(_calls, ['destination']);
  });

  testWidgets('another store: it opens and its profile loads before the destination', (tester) async {
    setUpControllers(stores: [store(2, 'food')]);
    await open(tester, 2);
    expect(_calls, ['switch 2 food pending=false', 'profile', 'destination']);
  });

  testWidgets('a rental store loads the rental profile', (tester) async {
    setUpControllers(openStoreId: 1, stores: [store(2, 'rental')]);
    await open(tester, 2);
    expect(_calls, ['switch 2 rental pending=false', 'taxi profile', 'destination']);
  });

  testWidgets('a pending store stays on its Home: its APIs answer 403', (tester) async {
    setUpControllers(stores: [store(2, 'food', status: 'pending')]);
    await open(tester, 2);
    expect(_calls, ['switch 2 food pending=true']);
  });

  testWidgets('an order with no id opens no details screen', (tester) async {
    setUpControllers();
    await NotificationHelper.openOrderNotification(0, null);
    await NotificationHelper.openOrderNotification(null, null);
    expect(_calls, isEmpty);
  });

  testWidgets('pending items need an open store', (tester) async {
    setUpControllers();
    await NotificationHelper.openPendingItemsNotification(null);
    expect(_calls, isEmpty);
  });

  testWidgets('a store missing from the list reloads it once', (tester) async {
    setUpControllers(stores: [], afterReload: [store(2, 'food')]);
    await open(tester, 2);
    expect(_calls, ['reload', 'switch 2 food pending=false', 'profile', 'destination']);
  });

  testWidgets('an unknown store: the destination still opens, as before', (tester) async {
    setUpControllers(stores: []);
    await open(tester, 2);
    expect(_calls, ['reload', 'destination']);
  });

  test('every notification type keeps its store id', () {
    for(final String type in ['new_order', 'order_status', 'subscription', 'product_rejected', 'product_approve']) {
      expect(NotificationHelper.convertNotification({'type': type, 'store_id': '208'}).storeId, 208, reason: type);
    }
    expect(NotificationHelper.convertNotification(const {'type': 'subscription', 'store_id': ''}).storeId, isNull);
  });

  // A pending store keeps the run free of real navigation while still proving the store is opened first.
  testWidgets('every store-bound type opens its store before its screen', (tester) async {
    const types = {
      'message': {'conversation_id': '5'}, 'service_booking': {'order_id': '9'}, 'custom_service_request': {'order_id': '9'},
      'advertisement': {'advertisement_id': '3'}, 'withdraw': {}, 'campaign': {'data_id': '4'},
      'happy_hour': {'data_id': '4'}, 'bogo_offer': {'data_id': '4'},
    };
    for(final entry in types.entries) {
      setUpControllers(stores: [store(2, 'food', status: 'pending')]);
      final Future<void> routing = NotificationHelper.openNotification(
        NotificationHelper.convertNotification({'type': entry.key, 'store_id': '2', ...entry.value}),
      );
      await tester.pump();
      await tester.pump();
      await routing;
      expect(_calls, ['switch 2 food pending=true'], reason: entry.key);
    }
  });

  group('a tap on a row of the notification list', () {
    NotificationModel row(Map<String, dynamic> data, {int? storeId}) => NotificationModel.fromJson({'id': 7, 'data': data, 'store_id': storeId});

    testWidgets('an order opens that order in its store, from the main dashboard', (tester) async {
      setUpControllers();
      final body = NotificationHelper.bodyForListRow(row({'type': 'order_status', 'order_id': 100123, 'store_id': 243}))!;
      expect(body.notificationType, NotificationType.order);
      expect(body.orderId, 100123);
      expect(body.storeId, 243);
    });

    testWidgets('a rental trip opens as an order does, its id being the trip id', (tester) async {
      setUpControllers(openStoreId: 5);
      final body = NotificationHelper.bodyForListRow(row({'type': 'trip_status', 'order_id': '88', 'store_id': 5}))!;
      expect(body.notificationType, NotificationType.order);
      expect(body.orderId, 88);
    });

    testWidgets('a service booking and a custom request open their own screens', (tester) async {
      setUpControllers(openStoreId: 5);
      expect(NotificationHelper.bodyForListRow(row({'type': 'service_booking', 'order_id': 9, 'store_id': 5}))!.notificationType, NotificationType.service_booking);
      expect(NotificationHelper.bodyForListRow(row({'type': 'custom_service_request', 'order_id': 9, 'store_id': 5}))!.notificationType, NotificationType.custom_service_request);
    });

    testWidgets('the store at the top of the row fills in for one missing from data', (tester) async {
      setUpControllers();
      final body = NotificationHelper.bodyForListRow(row({'type': 'new_order', 'order_id': 4}, storeId: 243))!;
      expect(body.storeId, 243);
    });

    testWidgets('an order with no id shows its details instead', (tester) async {
      setUpControllers(openStoreId: 5);
      expect(NotificationHelper.bodyForListRow(row({'type': 'order_status', 'order_id': '', 'store_id': 5})), isNull);
    });

    testWidgets('a store screen with no store to open it in, at business level, shows its details instead', (tester) async {
      setUpControllers();
      expect(NotificationHelper.bodyForListRow(row({'type': 'order_status', 'order_id': 4})), isNull);
    });

    testWidgets('inside a store, a notification with no store id opens in that store', (tester) async {
      setUpControllers(openStoreId: 5);
      expect(NotificationHelper.bodyForListRow(row({'type': 'order_status', 'order_id': 4}))!.orderId, 4);
    });

    // `from=true` makes a screen's back go Home (a push may launch the app with nothing beneath);
    // from the list, back must return to the list.
    Future<String?> openedOrderFrom(WidgetTester tester, {required bool fromList}) async {
      setUpControllers(openStoreId: 5);
      String? from;
      await tester.pumpWidget(GetMaterialApp(
        home: const SizedBox(),
        getPages: [GetPage(name: RouteHelper.orderDetails, page: () {
          from = Get.parameters['from'];
          return const SizedBox();
        })],
      ));
      await NotificationHelper.openNotification(
        NotificationHelper.convertNotification({'type': 'order_status', 'order_id': '9', 'store_id': '5'}),
        fromList: fromList,
      );
      await tester.pumpAndSettle();
      return from;
    }

    testWidgets('an order opened from the list is not flagged as launched by a notification, so back returns to the list', (tester) async {
      expect(await openedOrderFrom(tester, fromList: true), 'false');
    });

    testWidgets('an order opened by a push keeps the notification flag', (tester) async {
      expect(await openedOrderFrom(tester, fromList: false), 'true');
    });

    testWidgets('general notices and block / unblock stay on their details, never signing out', (tester) async {
      setUpControllers(openStoreId: 5);
      for(final String type in ['general', 'block', 'unblock', 'something_new']) {
        expect(NotificationHelper.bodyForListRow(row({'type': type, 'store_id': 5})), isNull, reason: type);
      }
      expect(NotificationHelper.bodyForListRow(NotificationModel.fromJson({'id': 1})), isNull);
    });
  });
}
