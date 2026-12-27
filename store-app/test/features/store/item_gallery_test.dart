import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:sixam_mart_store/api/api_client.dart';
import 'package:sixam_mart_store/common/models/config_model.dart' hide Module;
import 'package:sixam_mart_store/common/widgets/item_shimmer_widget.dart';
import 'package:sixam_mart_store/features/auth/controllers/auth_controller.dart';
import 'package:sixam_mart_store/features/auth/domain/models/module_permission_model.dart';
import 'package:sixam_mart_store/features/menu/screens/menu_screen.dart';
import 'package:sixam_mart_store/features/menu/widgets/menu_button_widget.dart';
import 'package:sixam_mart_store/features/profile/controllers/profile_controller.dart';
import 'package:sixam_mart_store/features/profile/domain/models/profile_model.dart';
import 'package:sixam_mart_store/features/splash/controllers/splash_controller.dart';
import 'package:sixam_mart_store/features/store/controllers/store_controller.dart';
import 'package:sixam_mart_store/features/store/domain/models/item_model.dart';
import 'package:sixam_mart_store/features/store/domain/repositories/store_repository.dart';
import 'package:sixam_mart_store/features/store/domain/services/store_service_interface.dart';
import 'package:sixam_mart_store/features/store/screens/item_gallery_screen.dart';

class _FakeAuth extends GetxController implements AuthController {
  _FakeAuth(this.isStorePending);
  @override
  final bool isStorePending;
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeProfile extends GetxController implements ProfileController {
  _FakeProfile(this.moduleType, this.hasItemPermission);
  final String moduleType;
  final bool hasItemPermission;
  @override
  ProfileModel? get profileModel => ProfileModel(stores: Store(id: 1, module: Module(moduleType: moduleType), itemSection: true));
  @override
  ModulePermissionModel? get modulePermission => ModulePermissionModel(
    item: hasItemPermission, storeSetup: false, category: false, banner: false, advertisementList: false, campaign: false,
    serviceman: false, servicemanList: false, reviews: false, businessPlan: false, addon: false, chat: false, reels: false,
    coupon: false, expenseReport: false, vatReport: false, disbursementReport: false, walletMethod: false,
  );
  // The menu refreshes the profile when it opens.
  @override
  Future<void> getProfile() async {}
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeSplash extends GetxController implements SplashController {
  @override
  ConfigModel? get configModel => ConfigModel(currencySymbol: '\$', currencySymbolDirection: 'left', digitAfterDecimalPoint: 2);
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeApiClient extends GetxService implements ApiClient {
  String? uri;
  @override
  Future<Response> getData(String uri, {Map<String, dynamic>? query, Map<String, String>? headers, bool handleError = true}) async {
    this.uri = uri;
    return const Response(statusCode: 500);
  }
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeStoreService implements StoreServiceInterface {
  _FakeStoreService(this.pages);
  final Map<String, ItemModel?> pages;
  @override
  Future<ItemModel?> getGalleryItemList({required String offset, required String name, int? categoryId}) async => pages[offset];
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Item _item(String name) => Item(name: name, price: 400, categoryIds: [CategoryIds(id: '1', name: 'Supplement')]);

void main() {
  tearDown(Get.reset);

  group('menu entry', () {
    Future<List<String>> titles(WidgetTester tester, String moduleType, {bool permission = true}) async {
      Get.put<AuthController>(_FakeAuth(false));
      Get.put<ProfileController>(_FakeProfile(moduleType, permission));
      Get.put<SplashController>(_FakeSplash());
      await tester.pumpWidget(const GetMaterialApp(home: Scaffold(body: SingleChildScrollView(child: MenuScreen()))));
      return tester.widgetList<MenuButtonWidget>(find.byType(MenuButtonWidget)).map((button) => button.menu.title).toList();
    }

    testWidgets('pharmacy shows item gallery', (tester) async {
      expect(await titles(tester, 'pharmacy'), contains('item_gallery'));
    });

    testWidgets('pharmacy without item permission hides it', (tester) async {
      expect(await titles(tester, 'pharmacy', permission: false), isNot(contains('item_gallery')));
    });

    for(final String moduleType in ['food', 'grocery', 'ecommerce']) {
      testWidgets('$moduleType hides it', (tester) async {
        expect(await titles(tester, moduleType), isNot(contains('item_gallery')));
      });
    }
  });

  test('gallery request sends the encoded name and only a chosen category', () async {
    final _FakeApiClient api = _FakeApiClient();
    final StoreRepository repository = StoreRepository(apiClient: api);

    await repository.getGalleryItemList(offset: '2', name: 'vitamin c');
    expect(api.uri, '/api/v1/vendor/item/gallery?offset=2&limit=10&name=vitamin+c');

    await repository.getGalleryItemList(offset: '1', name: '', categoryId: 7);
    expect(api.uri, '/api/v1/vendor/item/gallery?offset=1&limit=10&name=&category_id=7');
  });

  group('controller', () {
    test('appends later pages and replaces on page 1', () async {
      final StoreController controller = StoreController(storeServiceInterface: _FakeStoreService({
        '1': ItemModel(totalSize: 11, items: [_item('a')]),
        '2': ItemModel(totalSize: 11, items: [_item('b')]),
      }));

      await controller.getGalleryItemList(offset: 1);
      await controller.getGalleryItemList(offset: 2);
      expect(controller.galleryItemList!.map((item) => item.name), ['a', 'b']);
      expect(controller.galleryOffset, 2);
      expect(controller.gallerySize, 11);

      await controller.getGalleryItemList(offset: 1);
      expect(controller.galleryItemList!.map((item) => item.name), ['a']);
    });

    test('a failed first page ends loading', () async {
      final StoreController controller = StoreController(storeServiceInterface: _FakeStoreService({}));
      await controller.getGalleryItemList(offset: 1);
      expect(controller.galleryItemList, isEmpty);
    });
  });

  group('screen', () {
    Future<void> pump(WidgetTester tester, Map<String, ItemModel?> pages) async {
      Get.put<ProfileController>(_FakeProfile('pharmacy', true));
      Get.put<SplashController>(_FakeSplash());
      Get.put<StoreController>(StoreController(storeServiceInterface: _FakeStoreService(pages)));
      await tester.pumpWidget(const GetMaterialApp(home: ItemGalleryScreen()));
    }

    testWidgets('shows the total, card data and add to store', (tester) async {
      await pump(tester, {'1': ItemModel(totalSize: 20, items: [_item('Vitamin C Booster')])});
      await tester.pump();

      expect(find.byType(ItemShimmerWidget), findsNothing);
      expect(find.text('item_gallery (20)'), findsOneWidget);
      expect(find.text('Vitamin C Booster'), findsOneWidget);
      expect(find.text('category : Supplement'), findsOneWidget);
      expect(find.text('\$ 400.00'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.more_vert));
      await tester.pumpAndSettle();
      expect(find.text('add_to_store'), findsOneWidget);
    });

    testWidgets('shows the empty state', (tester) async {
      await pump(tester, {'1': ItemModel(totalSize: 0, items: [])});
      await tester.pump();
      expect(find.text('no_data_found'), findsOneWidget);
    });
  });
}
