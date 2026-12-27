import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:sixam_mart_store/api/api_client.dart';
import 'package:sixam_mart_store/common/models/config_model.dart' hide Module;
import 'package:sixam_mart_store/common/widgets/custom_button_widget.dart';
import 'package:sixam_mart_store/common/widgets/custom_text_field_widget.dart';
import 'package:sixam_mart_store/features/auth/controllers/auth_controller.dart';
import 'package:sixam_mart_store/features/category/domain/models/category_model.dart';
import 'package:sixam_mart_store/features/home/controllers/provider_my_stores_controller.dart';
import 'package:sixam_mart_store/features/home/domain/models/provider_my_store_model.dart';
import 'package:sixam_mart_store/features/profile/controllers/profile_controller.dart';
import 'package:sixam_mart_store/features/profile/domain/models/profile_model.dart';
import 'package:sixam_mart_store/features/splash/controllers/splash_controller.dart';
import 'package:sixam_mart_store/features/store/controllers/store_controller.dart';
import 'package:sixam_mart_store/features/store/domain/models/item_model.dart';
import 'package:sixam_mart_store/features/store/domain/repositories/store_repository.dart';
import 'package:sixam_mart_store/features/store/domain/services/store_service_interface.dart';
import 'package:sixam_mart_store/features/store/screens/pharmacy_add_item_screen.dart';

class _FakeAuth extends GetxController implements AuthController {
  @override
  int? get selectedStoreId => 1;
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeStores extends GetxController implements ProviderMyStoresController {
  @override
  List<ProviderMyStoreModel>? get storeList => [
    ProviderMyStoreModel(id: 1, name: 'Open pharmacy', moduleId: 11, moduleType: 'pharmacy', approvalStatus: 'approved'),
    ProviderMyStoreModel(id: 2, name: 'Second pharmacy', moduleId: 12, moduleType: 'pharmacy', approvalStatus: 'approved'),
    ProviderMyStoreModel(id: 3, name: 'Pending pharmacy', moduleId: 13, moduleType: 'pharmacy', approvalStatus: 'pending'),
    ProviderMyStoreModel(id: 4, name: 'Grocery', moduleId: 14, moduleType: 'grocery', approvalStatus: 'approved'),
  ];
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeProfile extends GetxController implements ProfileController {
  @override
  ProfileModel? get profileModel => null;
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeSplash extends GetxController implements SplashController {
  @override
  ConfigModel? get configModel => ConfigModel(currencySymbol: '\$', currencySymbolDirection: 'left', digitAfterDecimalPoint: 2);
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeService implements StoreServiceInterface {
  _FakeService({this.details, this.categories = const [], this.statusCode = 200});
  final Item? details;
  final List<CategoryModel> categories;
  final int statusCode;
  Map<String, dynamic>? sent;
  int? sentStoreId;
  int? sentModuleId;
  @override
  Future<Item?> getItemDetails(int itemId) async => details;
  @override
  Future<List<CategoryModel>?> getCategoriesOfStore({required int storeId, int? moduleId}) async => categories;
  @override
  Future<ItemModel?> getItemList({required String offset, required String type, required String search, int? categoryId}) async => null;
  @override
  Future<Response> addGalleryItem({required Map<String, dynamic> fields, required int storeId, int? moduleId}) async {
    sent = fields;
    sentStoreId = storeId;
    sentModuleId = moduleId;
    return Response(statusCode: statusCode, body: const {'message': 'Added'});
  }
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeApi extends GetxService implements ApiClient {
  Map<String, String>? headers;
  dynamic body;
  @override
  Map<String, String> getHeader() => {'Authorization': 'Bearer t', 'storeId': '1', 'moduleId': '11'};
  @override
  Future<Response> postData(String uri, dynamic body, {Map<String, String>? headers, bool handleError = true}) async {
    this.headers = headers;
    this.body = body;
    return const Response(statusCode: 200);
  }
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

const Item? _none = null;
Item _medicine({List<Variation>? variations}) => Item(id: 640, name: 'Napa', price: 400, variations: variations);

void main() {
  tearDown(Get.reset);

  Future<_FakeService> pump(WidgetTester tester, _FakeService service, Item item) async {
    tester.view.physicalSize = const Size(1080, 3000);
    addTearDown(tester.view.reset);
    Get.put<AuthController>(_FakeAuth());
    Get.put<ProviderMyStoresController>(_FakeStores());
    Get.put<ProfileController>(_FakeProfile());
    Get.put<SplashController>(_FakeSplash());
    Get.put<StoreController>(StoreController(storeServiceInterface: service));
    await tester.pumpWidget(const GetMaterialApp(home: Scaffold(body: Text('gallery'))));
    Get.to(() => PharmacyAddItemScreen(item: item));
    await tester.pumpAndSettle();
    return service;
  }

  Future<void> enter(WidgetTester tester, int field, String text) => tester.enterText(find.byType(TextFormField).at(field), text);

  Future<void> tapAdd(WidgetTester tester) async {
    await tester.tap(find.text('add'));
    await tester.pumpAndSettle();
    // The snackbar lives for three seconds and can cover the button.
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();
  }

  testWidgets('shows the gallery item, with the open store chosen and only pharmacy stores offered', (tester) async {
    await pump(tester, _FakeService(details: _medicine()), _medicine());

    expect(find.text('Napa'), findsOneWidget);
    expect(find.text('\$ 400.00'), findsOneWidget);
    expect(find.text('Open pharmacy'), findsOneWidget);
    await tester.tap(find.text('Open pharmacy'));
    await tester.pumpAndSettle();
    expect(find.text('Second pharmacy'), findsOneWidget);
    expect(find.text('Pending pharmacy'), findsNothing);
    expect(find.text('Grocery'), findsNothing);
  });

  testWidgets('no variations: sends the base price, stock and limit to the selected store', (tester) async {
    final _FakeService service = await pump(tester, _FakeService(details: _medicine()), _medicine());

    await enter(tester, 0, '350');
    await enter(tester, 1, '5');
    await enter(tester, 2, '3');
    await enter(tester, 3, '20');
    await tapAdd(tester);

    expect(service.sentStoreId, 1);
    expect(service.sentModuleId, 11);
    expect(service.sent, {
      'item_id': 640, 'product_gellary': 1, 'discount': '5', 'discount_type': 'percent',
      'maximum_cart_quantity': '3', 'price': '350', 'current_stock': '20',
    });
  });

  testWidgets('variations come from the details, start off, and only those turned on are sent', (tester) async {
    final Item details = _medicine(variations: [Variation(type: '10 strip'), Variation(type: '20 strip')]);
    final _FakeService service = await pump(tester, _FakeService(details: details), _medicine());

    expect(find.text('Napa 10 strip'), findsOneWidget);
    expect(tester.widgetList<CupertinoSwitch>(find.byType(CupertinoSwitch)).every((item) => !item.value), isTrue);
    await enter(tester, 1, '5');
    await tapAdd(tester);
    expect(service.sent, isNull);

    await tester.tap(find.byType(CupertinoSwitch).first);
    await tester.pumpAndSettle();
    await enter(tester, 4, '24');
    await enter(tester, 5, '7');
    await tapAdd(tester);

    expect(service.sent, {
      'item_id': 640, 'product_gellary': 1, 'discount': '5', 'discount_type': 'percent',
      'price_10strip': '24', 'stock_10strip': '7',
    });
  });

  testWidgets('base price and stock take input until a variation is on, which disables and clears them', (tester) async {
    final Item details = _medicine(variations: [Variation(type: '10 strip')]);
    final _FakeService service = await pump(tester, _FakeService(details: details), _medicine());
    CustomTextFieldWidget field(int index) => tester.widgetList<CustomTextFieldWidget>(find.byType(CustomTextFieldWidget)).elementAt(index);

    expect(field(0).isEnabled, isTrue);
    expect(field(3).isEnabled, isTrue);
    await enter(tester, 0, '350');
    await enter(tester, 3, '20');

    await tester.tap(find.byType(CupertinoSwitch));
    await tester.pumpAndSettle();
    expect(field(0).isEnabled, isFalse);
    expect(field(3).isEnabled, isFalse);
    expect(field(0).controller!.text, isEmpty);
    expect(field(3).controller!.text, isEmpty);

    await tester.tap(find.byType(CupertinoSwitch));
    await tester.pumpAndSettle();
    expect(field(0).isEnabled, isTrue);
    expect(field(0).controller!.text, isEmpty);

    await enter(tester, 0, '300');
    await enter(tester, 1, '5');
    await tapAdd(tester);
    expect(service.sent!['price'], '300');
    expect(service.sent!.keys.where((key) => key.startsWith('price_')), isEmpty);
  });

  testWidgets('reset turns variations off and clears their fields', (tester) async {
    final Item details = _medicine(variations: [Variation(type: '10 strip')]);
    await pump(tester, _FakeService(details: details), _medicine());

    await tester.tap(find.byType(CupertinoSwitch));
    await tester.pumpAndSettle();
    await enter(tester, 4, '24');
    await tester.tap(find.text('reset'));
    await tester.pumpAndSettle();
    expect(tester.widget<CupertinoSwitch>(find.byType(CupertinoSwitch)).value, isFalse);

    await tester.tap(find.byType(CupertinoSwitch));
    await tester.pumpAndSettle();
    expect(tester.widgetList<CustomTextFieldWidget>(find.byType(CustomTextFieldWidget)).elementAt(4).controller!.text, isEmpty);
  });

  testWidgets('a store with categories must choose one before adding', (tester) async {
    final _FakeService service = await pump(tester, _FakeService(details: _medicine(), categories: [CategoryModel(id: 9, name: 'Cold', status: 1)]), _medicine());

    await enter(tester, 0, '350');
    await enter(tester, 1, '0');
    await tapAdd(tester);
    expect(service.sent, isNull);

    await tester.tap(find.text('my_category *'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cold').last);
    await tester.pumpAndSettle();
    await tapAdd(tester);
    expect(service.sent!['store_category_id'], 9);
  });

  testWidgets('a successful add closes the screen, even with a validation snackbar still open', (tester) async {
    final _FakeService service = await pump(tester, _FakeService(details: _medicine()), _medicine());
    void pressAdd() => tester.widget<CustomButtonWidget>(find.widgetWithText(CustomButtonWidget, 'add')).onPressed!();

    await enter(tester, 0, '350');
    pressAdd();
    await tester.pumpAndSettle();
    expect(service.sent, isNull);
    expect(Get.isSnackbarOpen, isTrue);

    await enter(tester, 1, '5');
    pressAdd();
    await tester.pumpAndSettle();
    expect(service.sent, isNotNull);
    expect(find.text('gallery'), findsOneWidget);
    // Both snackbars run in turn, three seconds each.
    for(int i = 0; i < 2; i++) {
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();
    }
  });

  testWidgets('a discount of 100 or more is refused', (tester) async {
    final _FakeService service = await pump(tester, _FakeService(details: _medicine()), _medicine());
    await enter(tester, 0, '350');
    await enter(tester, 1, '100');
    await tapAdd(tester);
    expect(service.sent, isNull);
  });

  testWidgets('failed details still show the gallery row', (tester) async {
    await pump(tester, _FakeService(details: _none), _medicine());
    expect(find.text('Napa'), findsOneWidget);
  });

  test('the request names the selected store, not the open one', () async {
    final _FakeApi api = _FakeApi();
    await StoreRepository(apiClient: api).addGalleryItem(fields: {'item_id': 640}, storeId: 2, moduleId: 12);
    expect(api.headers, {'Authorization': 'Bearer t', 'storeId': '2', 'moduleId': '12'});
    expect(api.body, {'item_id': 640});
  });

  group('after adding', () {
    StoreController controller(_FakeService service) {
      Get.put<AuthController>(_FakeAuth());
      return StoreController(storeServiceInterface: service);
    }

    Future<StoreController> withGallery(_FakeService service, List<Item> items) async {
      final StoreController store = controller(_GalleryService(service, items));
      await store.getGalleryItemList(offset: 1);
      return store;
    }

    test('to the open store it leaves the gallery', () async {
      final StoreController store = await withGallery(_FakeService(), [_medicine(), Item(id: 2)]);
      final String? message = await store.addGalleryItem(itemId: 640, fields: {}, storeId: 1);
      expect(message, 'Added');
      expect(store.galleryItemList!.map((item) => item.id), [2]);
      expect(store.gallerySize, 1);
    });

    test('to another store it stays in this store\'s gallery', () async {
      final StoreController store = await withGallery(_FakeService(), [_medicine()]);
      await store.addGalleryItem(itemId: 640, fields: {}, storeId: 2);
      expect(store.galleryItemList!.length, 1);
    });

    test('a failed add keeps it and reports no message', () async {
      final StoreController store = await withGallery(_FakeService(statusCode: 422), [_medicine()]);
      expect(await store.addGalleryItem(itemId: 640, fields: {}, storeId: 1), isNull);
      expect(store.galleryItemList!.length, 1);
    });
  });
}

class _GalleryService extends _FakeService {
  _GalleryService(_FakeService base, this.items) : super(statusCode: base.statusCode);
  final List<Item> items;
  @override
  Future<ItemModel?> getGalleryItemList({required String offset, required String name, int? categoryId}) async => ItemModel(totalSize: items.length, items: items);
}
