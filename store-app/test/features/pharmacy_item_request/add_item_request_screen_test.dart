import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:sixam_mart_store/common/models/config_model.dart' as config show Module;
import 'package:sixam_mart_store/common/models/config_model.dart' hide Module;
import 'package:sixam_mart_store/common/models/vat_tax_model.dart';
import 'package:sixam_mart_store/common/widgets/custom_button_widget.dart';
import 'package:sixam_mart_store/common/widgets/custom_text_field_widget.dart';
import 'package:sixam_mart_store/features/category/controllers/category_controller.dart';
import 'package:sixam_mart_store/features/category/domain/models/category_model.dart';
import 'package:sixam_mart_store/features/pharmacy_item_request/controllers/item_request_controller.dart';
import 'package:sixam_mart_store/features/pharmacy_item_request/domain/services/item_request_service_interface.dart';
import 'package:sixam_mart_store/features/pharmacy_item_request/screens/add_item_request_screen.dart';
import 'package:sixam_mart_store/features/profile/controllers/profile_controller.dart';
import 'package:sixam_mart_store/features/profile/domain/models/profile_model.dart';
import 'package:sixam_mart_store/features/splash/controllers/splash_controller.dart';
import 'package:sixam_mart_store/features/store/controllers/store_controller.dart';
import 'package:sixam_mart_store/features/store/domain/models/attr.dart';
import 'package:sixam_mart_store/features/store/domain/models/attribute_model.dart';
import 'package:sixam_mart_store/features/store/domain/models/item_model.dart';
import 'package:sixam_mart_store/features/store/domain/models/unit_model.dart';
import 'package:sixam_mart_store/features/store/domain/models/variant_type_model.dart';
import 'package:sixam_mart_store/features/store/domain/services/store_service_interface.dart';
import 'package:sixam_mart_store/features/store/domain/models/suitable_tag_model.dart';
import 'package:sixam_mart_store/features/store/screens/add_item_screen.dart';
import 'package:sixam_mart_store/features/store/widgets/product_video_widget.dart';
import 'package:sixam_mart_store/features/store/widgets/add_item_section_selector_widget.dart';
import 'package:sixam_mart_store/helper/route_helper.dart';
import 'package:sixam_mart_store/util/dimensions.dart';

class _FakeProfile extends GetxController implements ProfileController {
  _FakeProfile(this.moduleType);
  final String moduleType;
  @override
  ProfileModel? get profileModel => ProfileModel(stores: Store(module: Module(moduleType: moduleType)));
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeSplash extends GetxController implements SplashController {
  @override
  ConfigModel? get configModel => ConfigModel(
    language: [Language(key: 'en', value: 'English(EN)'), Language(key: 'bn', value: 'Bangla(BN)')],
    currencySymbol: '\$',
    currencySymbolDirection: 'left',
    digitAfterDecimalPoint: 2,
    moduleConfig: ModuleConfig(module: config.Module(stock: true)),
    validationConfig: ValidationConfig(productVideoMaxFileSize: 20, maxFileSize: 2, maxUploadFileCount: 5),
  );
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeCategory extends GetxController implements CategoryController {
  @override
  String? selectedCategoryID;
  @override
  String? selectedSubCategoryID;
  @override
  List<CategoryModel>? get categoryList => [CategoryModel(id: 1, name: 'Tablets')];
  @override
  List<CategoryModel>? get subCategoryList => [];
  @override
  List<CategoryModel>? get myCategories => [];
  @override
  String? get selectedMyCategoryID => null;
  @override
  Future<void> initCategoryData(Item? item) async => selectedCategoryID = null;
  @override
  void setSelectedCategory(String? id, {bool isUpdate = true}) {
    selectedCategoryID = id;
    update();
  }
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeStore extends GetxController implements StoreController {
  @override
  List<SuitableTagModel>? get suitableTagList => null;
  @override
  List<UnitModel>? get unitList => [UnitModel(id: 1, unit: 'Strip')];
  @override
  List<AttributeModel>? get attributeList => [AttributeModel(attribute: Attr(id: 1, name: 'Color'), active: false, controller: TextEditingController(), variants: [])];
  @override
  List<VariantTypeModel>? get variantTypeList => [];
  @override
  bool hasAttribute() => false;
  @override
  StoreServiceInterface get storeServiceInterface => _FakeStoreService();
  @override
  bool get toggleVideo => true;
  @override
  XFile? get rawVideo => null;
  @override
  bool get isVideoValid => true;
  @override
  int get discountTypeIndex => 0;
  @override
  List<String?> get discountTypeList => ['percent', 'amount'];
  @override
  void setDiscountTypeIndex(int index, bool notify) {}
  @override
  List<VatTaxModel>? get vatTaxList => null;
  @override
  List<String> get selectedVatTaxNameList => [];
  @override
  List<int> get selectedVatTaxIdList => [];
  @override
  List<double> get selectedTaxRateList => [];
  @override
  void clearVatTax() {}
  @override
  Future<void> getVatTaxList() async {}
  @override
  int get totalStock => 0;
  @override
  void setToggleVideo(bool? value) {}
  @override
  void setVideoLink(String? value) {}
  int videoRemovals = 0;
  @override
  void removeVideo() => videoRemovals++;
  int attributeLoads = 0;
  @override
  Future<void> getAttributeList(Item? item, {bool resetThumbnail = true, bool resetMedia = true}) async => attributeLoads++;
  @override
  Future<void> getSuitableTagList(Item? item) async {}
  // Meta Data tab
  int metaResets = 0;
  @override
  void initializeMetaData(MetaSeoData? metaData) => metaResets++;
  @override
  XFile? get pickedMetaImage => null;
  @override
  bool get isMetaImageValid => true;
  @override
  String? get metaIndex => 'index';
  @override
  String? get noFollow => null;
  @override
  String? get noImageIndex => null;
  @override
  String? get noArchive => null;
  @override
  String? get noSnippet => null;
  @override
  String? get maxSnippet => null;
  @override
  String? get maxVideoPreview => null;
  @override
  String? get maxImagePreview => null;
  @override
  String get imagePreviewSelectedType => 'large';
  @override
  List<String> get imagePreviewType => ['large', 'medium', 'small'];
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeStoreService implements StoreServiceInterface {
  @override
  Future<ItemModel?> getItemList({required String offset, required String type, required String search, int? categoryId}) async {
    return ItemModel(totalSize: 1, items: [Item(id: 7, name: 'Ace', price: 10)]);
  }
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeRequestService implements ItemRequestServiceInterface {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  tearDown(Get.reset);

  group('add button route', () {
    Widget open(String moduleType, String data) {
      Get.put<ProfileController>(_FakeProfile(moduleType));
      Get.parameters = {'data': data};
      return RouteHelper.routes.firstWhere((page) => page.name == RouteHelper.addItem).page();
    }

    test('a pharmacy add opens the item request', () {
      expect(open('pharmacy', 'null'), isA<AddItemRequestScreen>());
    });

    for(final String moduleType in ['food', 'grocery', 'ecommerce']) {
      test('$moduleType add keeps the existing form', () {
        expect(open(moduleType, 'null'), isA<AddItemScreen>());
      });
    }

    test('a pharmacy edit keeps the existing form', () {
      Get.put<SplashController>(_FakeSplashWithModule());
      expect(open('pharmacy', base64Encode(utf8.encode(jsonEncode({'id': 1})))), isA<AddItemScreen>());
    });
  });

  group('screen', () {
    Future<void> pump(WidgetTester tester) async {
      // Wide, because the test font's square letters overflow the shared video widget at phone width.
      tester.view.physicalSize = const Size(2400, 4000);
      addTearDown(tester.view.reset);
      Get.put<SplashController>(_FakeSplash());
      Get.put<CategoryController>(_FakeCategory());
      Get.put<StoreController>(_FakeStore());
      Get.put<ItemRequestController>(ItemRequestController(itemRequestServiceInterface: _FakeRequestService()));
      await tester.pumpWidget(const GetMaterialApp(home: AddItemRequestScreen()));
      await tester.pumpAndSettle();
    }

    Future<void> pressNext(WidgetTester tester) async {
      tester.widget<CustomButtonWidget>(find.widgetWithText(CustomButtonWidget, 'next')).onPressed!();
      await tester.pumpAndSettle();
    }

    Future<void> closeSnackbar(WidgetTester tester) async {
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();
    }

    testWidgets('shows the default tab, then each language', (tester) async {
      await pump(tester);
      expect(find.text('default'), findsOneWidget);
      expect(find.text('English(EN)'), findsOneWidget);
      expect(find.text('Bangla(BN)'), findsOneWidget);
    });

    testWidgets('each language keeps its own text', (tester) async {
      await pump(tester);
      await tester.enterText(find.byKey(const ValueKey('name_0')).first, 'Napa');
      await tester.ensureVisible(find.text('Bangla(BN)'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Bangla(BN)'));
      await tester.pumpAndSettle();
      expect(tester.widget<CustomTextFieldWidget>(find.byKey(const ValueKey('name_2'))).controller!.text, isEmpty);

      await tester.ensureVisible(find.text('default'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('default'));
      await tester.pumpAndSettle();
      expect(tester.widget<CustomTextFieldWidget>(find.byKey(const ValueKey('name_0'))).controller!.text, 'Napa');
    });

    testWidgets('next asks for the first missing required field', (tester) async {
      await pump(tester);
      await pressNext(tester);
      expect(find.text('enter_item_name'), findsOneWidget);
      await closeSnackbar(tester);

      await tester.enterText(find.byKey(const ValueKey('name_0')).first, 'Napa');
      await pressNext(tester);
      expect(find.text('enter_short_description'), findsOneWidget);
      await closeSnackbar(tester);
    });

    TextEditingController fieldNamed(WidgetTester tester, String label) => tester.widgetList<CustomTextFieldWidget>(find.byType(CustomTextFieldWidget)).firstWhere((field) => field.labelText == label).controller!;

    /// Fills General Info, including a thumbnail through the mocked image picker.
    Future<void> fillGeneralInfo(WidgetTester tester) async {
      final Directory directory = Directory.systemTemp.createTempSync();
      final File image = File('${directory.path}/thumb.png')..writeAsBytesSync([0]);
      addTearDown(() => directory.deleteSync(recursive: true));
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        const MethodChannel('plugins.flutter.io/image_picker'), (call) async => image.path,
      );
      addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(const MethodChannel('plugins.flutter.io/image_picker'), null));

      tester.widget<CustomTextFieldWidget>(find.byKey(const ValueKey('name_0'))).controller!.text = 'Napa';
      tester.widget<CustomTextFieldWidget>(find.byKey(const ValueKey('short_description_0'))).controller!.text = 'Pain relief';
      fieldNamed(tester, 'strength').text = '500 mg';
      Get.find<CategoryController>().setSelectedCategory('1');
      await tester.ensureVisible(find.text('click_to_add'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('click_to_add'));
      await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 200)));
      await tester.pump();
    }

    Future<void> openPriceTab(WidgetTester tester) async {
      await fillGeneralInfo(tester);
      await tester.ensureVisible(find.text('price_variation'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('price_variation'));
      await tester.pumpAndSettle();
    }

    testWidgets('the price tab shows unit, unit value, base price and attributes', (tester) async {
      await pump(tester);
      await openPriceTab(tester);

      expect(find.text('price_other_info'), findsOneWidget);
      expect(find.text('unit'), findsOneWidget);
      expect(find.text('unit_value'), findsWidgets);
      expect(find.textContaining('base_price (\$)'), findsWidgets);
      expect(find.text('discount_type'), findsOneWidget);
      expect(find.text('discount'), findsWidgets);
      expect(find.text('maximum_order_quantity'), findsWidgets);
      expect(find.text('total_stock'), findsWidgets);
      expect(find.text('Color'), findsOneWidget);
      expect(find.text('basic_info'), findsNothing);
    });

    testWidgets('tapping a later tab checks the tabs it passes', (tester) async {
      await pump(tester);

      await tester.tap(find.text('price_variation'));
      await tester.pumpAndSettle();
      expect(find.text('enter_item_name'), findsOneWidget);
      expect(find.text('basic_info'), findsOneWidget);
      await closeSnackbar(tester);

      await tester.ensureVisible(find.text('other_setup'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('other_setup'));
      await tester.pumpAndSettle();
      expect(find.text('enter_item_name'), findsOneWidget);
      expect(find.text('here_you_can_setup_the_item_tag'), findsNothing);
      await closeSnackbar(tester);
    });

    testWidgets('jumping to other setup stops on price when only that is missing', (tester) async {
      await pump(tester);
      await fillGeneralInfo(tester);

      await tester.ensureVisible(find.text('other_setup'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('other_setup'));
      await tester.pumpAndSettle();
      expect(find.text('enter_price'), findsOneWidget);
      expect(find.text('price_other_info'), findsOneWidget);
      await closeSnackbar(tester);
    });

    testWidgets('going back needs no validation and keeps what was typed', (tester) async {
      await pump(tester);
      await openPriceTab(tester);
      expect(find.text('price_other_info'), findsOneWidget);

      await tester.ensureVisible(find.text('general_info'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('general_info'));
      await tester.pumpAndSettle();
      expect(find.text('enter_price'), findsNothing);
      expect(tester.widget<CustomTextFieldWidget>(find.byKey(const ValueKey('name_0'))).controller!.text, 'Napa');
    });

    testWidgets('next on the price tab requires a base price', (tester) async {
      await pump(tester);
      await openPriceTab(tester);

      await pressNext(tester);
      expect(find.text('enter_price'), findsOneWidget);
      await closeSnackbar(tester);

      fieldNamed(tester, 'base_price (\$)').text = '400';
      fieldNamed(tester, 'total_stock').text = '50';
      tester.widget<CustomButtonWidget>(find.widgetWithText(CustomButtonWidget, 'next')).onPressed!();
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('here_you_can_setup_the_item_tag'), findsOneWidget);
    });

    testWidgets('the tabs and fields use the design font sizes', (tester) async {
      await pump(tester);
      expect(tester.widget<AddItemSectionSelectorWidget>(find.byType(AddItemSectionSelectorWidget)).fontSize, Dimensions.fontSizeSmall);
      for(final CustomTextFieldWidget field in tester.widgetList<CustomTextFieldWidget>(find.byType(CustomTextFieldWidget))) {
        expect(field.fontSize, Dimensions.fontSizeDefault);
      }
    });

    testWidgets('reset on the price tab clears only that tab', (tester) async {
      await pump(tester);
      await tester.enterText(find.byKey(const ValueKey('name_0')).first, 'Napa');
      await openPriceTab(tester);
      final int loads = (Get.find<StoreController>() as _FakeStore).attributeLoads;

      fieldNamed(tester, 'base_price (\$)').text = '400';
      fieldNamed(tester, 'total_stock').text = '50';
      fieldNamed(tester, 'discount').text = '10';
      fieldNamed(tester, 'maximum_order_quantity').text = '5';
      await tester.tap(find.text('reset'));
      await tester.pumpAndSettle();
      expect(fieldNamed(tester, 'base_price (\$)').text, isEmpty);
      expect(fieldNamed(tester, 'total_stock').text, isEmpty);
      expect(fieldNamed(tester, 'discount').text, isEmpty);
      expect(fieldNamed(tester, 'maximum_order_quantity').text, isEmpty);
      expect((Get.find<StoreController>() as _FakeStore).attributeLoads, loads + 1);

      await tester.ensureVisible(find.text('general_info'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('general_info'));
      await tester.pumpAndSettle();
      expect(tester.widget<CustomTextFieldWidget>(find.byKey(const ValueKey('name_0'))).controller!.text, 'Napa');
    });

    // Pump a fixed time: the video widget's border animation never settles.
    Future<void> openOtherTab(WidgetTester tester) async {
      await openPriceTab(tester);
      fieldNamed(tester, 'base_price (\$)').text = '400';
      fieldNamed(tester, 'total_stock').text = '50';
      await tester.ensureVisible(find.text('other_setup'));
      await tester.pump(const Duration(seconds: 1));
      await tester.tap(find.text('other_setup'));
      await tester.pump(const Duration(seconds: 1));
    }

    Future<void> openMetaTab(WidgetTester tester) async {
      await openOtherTab(tester);
      await tester.ensureVisible(find.text('meta_data'));
      await tester.pump(const Duration(seconds: 1));
      await tester.tap(find.text('meta_data'));
      await tester.pump(const Duration(seconds: 1));
    }

    testWidgets('other setup shows its cards, and Next leads on to meta data', (tester) async {
      await pump(tester);
      await openOtherTab(tester);

      expect(find.text('here_you_can_setup_the_item_tag'), findsOneWidget);
      expect(find.text('additional_image'), findsOneWidget);
      expect(find.text('size_guideline_image'), findsOneWidget);
      expect(find.byType(ProductVideoWidget), findsOneWidget);
      expect(find.text('next'), findsOneWidget);
      expect(find.text('submit'), findsNothing);
    });

    testWidgets('meta data is the last tab: its fields, Submit, and a reset of only its own data', (tester) async {
      await pump(tester);
      final _FakeStore store = Get.find<StoreController>() as _FakeStore;
      expect(store.metaResets, 1);
      await openMetaTab(tester);

      expect(find.text('meta_data_des'), findsOneWidget);
      expect(find.text('meta_image'), findsOneWidget);
      expect(find.text('no_follow'), findsOneWidget);
      expect(find.text('submit'), findsOneWidget);
      expect(find.text('next'), findsNothing);

      final TextEditingController title = fieldNamed(tester, 'title');
      title.text = 'Napa 500';
      await tester.tap(find.text('reset'));
      await tester.pump();
      expect(title.text, isEmpty);
      expect(store.metaResets, 2);
    });

    testWidgets('tags are added once, can be removed, and reset clears them', (tester) async {
      await pump(tester);
      await openOtherTab(tester);
      Future<void> addTag(String tag) async {
        await tester.enterText(find.byType(TextFormField).first, tag);
        await tester.tap(find.widgetWithText(CustomButtonWidget, 'add'));
        await tester.pump();
      }

      await addTag('pain');
      await addTag('pain');
      await addTag('  ');
      await addTag('fever');
      expect(find.byType(Chip), findsNWidgets(2));

      await tester.tap(find.byIcon(Icons.cancel).first);
      await tester.pump();
      expect(find.text('pain'), findsNothing);

      await tester.tap(find.text('reset'));
      await tester.pump(const Duration(seconds: 1));
      expect(find.byType(Chip), findsNothing);
      expect((Get.find<StoreController>() as _FakeStore).videoRemovals, 1);
    });

    testWidgets('submit opens the tab with the first problem', (tester) async {
      await pump(tester);
      final TextEditingController name = tester.widget<CustomTextFieldWidget>(find.byKey(const ValueKey('name_0'))).controller!;
      await openMetaTab(tester);
      name.clear();

      tester.widget<CustomButtonWidget>(find.widgetWithText(CustomButtonWidget, 'submit')).onPressed!();
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('enter_item_name'), findsOneWidget);
      expect(find.text('basic_info'), findsOneWidget);
      await tester.pump(const Duration(seconds: 4));
      await tester.pump(const Duration(seconds: 1));
    });

    testWidgets('chosen alternatives span the section edge to edge and can be removed', (tester) async {
      await pump(tester);
      await tester.ensureVisible(find.text('add_alternative_medicine'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(CustomButtonWidget, 'add'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('select_item'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Ace'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(CustomButtonWidget, 'add').last);
      await tester.pumpAndSettle();

      final Rect list = tester.getRect(find.byKey(const ValueKey('alternatives_list')));
      expect(list.left, Dimensions.paddingSizeDefault);
      expect(list.right, tester.view.physicalSize.width / tester.view.devicePixelRatio - Dimensions.paddingSizeDefault);

      await tester.tap(find.byIcon(Icons.cancel_outlined));
      await tester.pump();
      expect(find.byKey(const ValueKey('alternatives_list')), findsNothing);
    });

    testWidgets('reset clears the fields and checkboxes', (tester) async {
      await pump(tester);
      await tester.enterText(find.byKey(const ValueKey('name_0')).first, 'Napa');
      await tester.tap(find.text('is_basic_medicine'));
      await tester.pump();
      expect(tester.widget<Checkbox>(find.byType(Checkbox).first).value, isTrue);

      await tester.tap(find.text('reset'));
      await tester.pump();
      expect(tester.widget<CustomTextFieldWidget>(find.byKey(const ValueKey('name_0'))).controller!.text, isEmpty);
      expect(tester.widget<Checkbox>(find.byType(Checkbox).first).value, isFalse);
    });
  });
}

class _FakeSplashWithModule extends _FakeSplash {
  @override
  config.Module getStoreModuleConfig() => config.Module(newVariation: false);
}
