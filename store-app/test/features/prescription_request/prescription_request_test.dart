import 'dart:async';
import 'package:sixam_mart_store/features/prescription_request/widgets/medicine_dropdown_widget.dart';
import 'package:sixam_mart_store/features/order_edit/widgets/quantity_button_widget.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:sixam_mart_store/api/api_client.dart';
import 'package:sixam_mart_store/common/models/config_model.dart' hide Module;
import 'package:sixam_mart_store/common/models/response_model.dart';
import 'package:sixam_mart_store/features/auth/controllers/auth_controller.dart';
import 'package:sixam_mart_store/features/auth/domain/models/module_permission_model.dart';
import 'package:sixam_mart_store/features/menu/screens/menu_screen.dart';
import 'package:sixam_mart_store/features/menu/widgets/menu_button_widget.dart';
import 'package:sixam_mart_store/features/prescription_request/controllers/prescription_request_controller.dart';
import 'package:sixam_mart_store/features/prescription_request/domain/models/prescription_medicine_model.dart';
import 'package:sixam_mart_store/features/prescription_request/domain/models/prescription_request_model.dart';
import 'package:sixam_mart_store/features/prescription_request/domain/repositories/prescription_request_repository.dart';
import 'package:sixam_mart_store/features/prescription_request/domain/repositories/prescription_request_repository_interface.dart';
import 'package:sixam_mart_store/features/prescription_request/domain/services/prescription_request_service.dart';
import 'package:sixam_mart_store/features/prescription_request/domain/services/prescription_request_service_interface.dart';
import 'package:sixam_mart_store/features/prescription_request/screens/prescription_request_details_screen.dart';
import 'package:sixam_mart_store/features/prescription_request/screens/prescription_request_list_screen.dart';
import 'package:sixam_mart_store/features/prescription_request/widgets/unavailable_medicine_entry_widget.dart';
import 'package:sixam_mart_store/features/profile/controllers/profile_controller.dart';
import 'package:sixam_mart_store/features/profile/domain/models/profile_model.dart';
import 'package:sixam_mart_store/features/splash/controllers/splash_controller.dart';

class _FakeAuth extends GetxController implements AuthController {
  @override
  bool get isStorePending => false;
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeProfile extends GetxController implements ProfileController {
  _FakeProfile(this.moduleType, {this.prescriptionOrder = true});
  final String moduleType;
  final bool prescriptionOrder;
  int profileLoads = 0;
  @override
  ProfileModel? get profileModel => ProfileModel(stores: Store(id: 1, module: Module(moduleType: moduleType), itemSection: true, prescriptionStatus: prescriptionOrder));
  @override
  Future<void> getProfile() async => profileLoads++;
  @override
  ModulePermissionModel? get modulePermission => ModulePermissionModel(
    item: true, order: true, storeSetup: false, category: false, banner: false, advertisementList: false, campaign: false,
    serviceman: false, servicemanList: false, reviews: false, businessPlan: false, addon: false, chat: false, reels: false,
    coupon: false, expenseReport: false, vatReport: false, disbursementReport: false, walletMethod: false,
  );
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
  _FakeApiClient(this.response);
  Response response;
  String? uri;
  dynamic body;
  bool? handleError;
  @override
  Future<Response> getData(String uri, {Map<String, dynamic>? query, Map<String, String>? headers, bool handleError = true}) async {
    this.uri = uri;
    this.handleError = handleError;
    return response;
  }
  @override
  Future<Response> postData(String uri, dynamic body, {Map<String, String>? headers, bool handleError = true}) async {
    this.uri = uri;
    this.body = body;
    this.handleError = handleError;
    return response;
  }
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeRepository implements PrescriptionRequestRepositoryInterface {
  Map<String, dynamic>? body;
  @override
  Future<ResponseModel> submitOffer(int id, Map<String, dynamic> body) async {
    this.body = body;
    return ResponseModel(true, 'ok');
  }
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeService implements PrescriptionRequestServiceInterface {
  Map<int, ({List<PrescriptionRequestModel> requests, int? totalSize})?> pages = {};
  final List<int> requestedPages = [];
  ({PrescriptionRequestModel? request, bool isNotFound}) details = (request: null, isNotFound: false);
  final Map<int, ({PrescriptionRequestModel? request, bool isNotFound})> detailsById = {};
  int? submittedId;
  Map<String, Future<List<PrescriptionMedicineModel>?>> medicines = {};
  List<PrescriptionMedicineModel> alternatives = [];
  final List<({String search, int? forItemId})> medicineCalls = [];
  ResponseModel submitResult = ResponseModel(true, 'Offer submitted');
  List<PrescriptionOfferLine>? submittedLines;
  List<PrescriptionUnavailableLine>? submittedUnavailable;

  @override
  Future<({List<PrescriptionRequestModel> requests, int? totalSize})?> getRequestList({required int offset, int limit = 10}) async {
    requestedPages.add(offset);
    return pages[offset];
  }
  @override
  Future<({PrescriptionRequestModel? request, bool isNotFound})> getRequestDetails(int id) async => detailsById[id] ?? details;
  @override
  Future<({List<PrescriptionMedicineModel> alternatives, List<PrescriptionMedicineModel> others})?> getMedicines(int id, {String search = '', int? forItemId}) async {
    medicineCalls.add((search: search, forItemId: forItemId));
    final List<PrescriptionMedicineModel>? others = await (medicines[search] ?? Future.value(null));
    return others == null ? null : (alternatives: alternatives, others: others);
  }
  @override
  Future<ResponseModel> submitOffer(int id, List<PrescriptionOfferLine> available, List<PrescriptionUnavailableLine> unavailable) async {
    submittedId = id;
    submittedLines = available;
    submittedUnavailable = unavailable;
    return submitResult;
  }
}

PrescriptionRequestModel _request(int id, {String? status}) => PrescriptionRequestModel(id: id, status: status);
PrescriptionMedicineModel _medicine(int itemId, {dynamic variant, int? stock = 5}) => PrescriptionMedicineModel(itemId: itemId, variant: variant, stock: stock, name: 'm$itemId');

void main() {
  tearDown(Get.reset);

  group('menu entry', () {
    Future<List<String>> titles(WidgetTester tester, String moduleType, {bool prescriptionOrder = true}) async {
      Get.put<AuthController>(_FakeAuth());
      Get.put<ProfileController>(_FakeProfile(moduleType, prescriptionOrder: prescriptionOrder));
      Get.put<SplashController>(_FakeSplash());
      await tester.pumpWidget(const GetMaterialApp(home: Scaffold(body: SingleChildScrollView(child: MenuScreen()))));
      return tester.widgetList<MenuButtonWidget>(find.byType(MenuButtonWidget)).map((button) => button.menu.title).toList();
    }

    testWidgets('pharmacy shows the prescription request list', (tester) async {
      expect(await titles(tester, 'pharmacy'), contains('prescription_request_list'));
    });

    testWidgets('pharmacy with prescription_order off hides it', (tester) async {
      expect(await titles(tester, 'pharmacy', prescriptionOrder: false), isNot(contains('prescription_request_list')));
    });

    testWidgets('opening the menu refreshes the profile', (tester) async {
      await titles(tester, 'pharmacy');
      expect((Get.find<ProfileController>() as _FakeProfile).profileLoads, 1);
    });

    for(final String moduleType in ['food', 'grocery', 'ecommerce']) {
      testWidgets('$moduleType hides it', (tester) async {
        expect(await titles(tester, moduleType), isNot(contains('prescription_request_list')));
      });
    }
  });

  group('repository', () {
    test('list reads the enveloped rows and pagination total', () async {
      final _FakeApiClient api = _FakeApiClient(const Response(statusCode: 200, body: {
        'identical_code': 'default_200', 'message': 'ok', 'errors': [],
        'content': {'data': [{'id': 3, 'status': 'pending', 'images': ['a.png', 5]}, 'junk'], 'pagination': {'total': 21}},
      }));
      final result = await PrescriptionRequestRepository(apiClient: api).getRequestList(offset: 2);
      expect(api.uri, '/api/v1/vendor/prescription-requests?limit=10&offset=2');
      expect(result!.requests.single.id, 3);
      expect(result.requests.single.images, ['a.png']);
      expect(result.totalSize, 21);
    });

    test('list reads the legacy total_size shape', () async {
      final _FakeApiClient api = _FakeApiClient(const Response(statusCode: 200, body: {
        'total_size': '4', 'data': [{'id': '7'}],
      }));
      final result = await PrescriptionRequestRepository(apiClient: api).getRequestList(offset: 1);
      expect(result!.requests.single.id, 7);
      expect(result.totalSize, 4);
    });

    test('a failed list is null', () async {
      final _FakeApiClient api = _FakeApiClient(const Response(statusCode: 500));
      expect(await PrescriptionRequestRepository(apiClient: api).getRequestList(offset: 1), isNull);
    });

    test('details 200 parses and 404 is not found', () async {
      final _FakeApiClient api = _FakeApiClient(const Response(statusCode: 200, body: {
        'id': 9, 'can_submit_offer': 1, 'customer': {'name': 'Alice'},
        'offer': {'id': 1, 'available_items': [{'item_id': '4', 'quantity': '2', 'price': '20.5'}]},
      }));
      final PrescriptionRequestRepository repository = PrescriptionRequestRepository(apiClient: api);
      final ok = await repository.getRequestDetails(9);
      expect(api.uri, '/api/v1/vendor/prescription-requests/9');
      expect(api.handleError, isFalse);
      expect(ok.request!.canSubmitOffer, isTrue);
      expect(ok.request!.customer!.name, 'Alice');
      expect(ok.request!.offer!.availableItems!.single.quantity, 2);
      expect(ok.request!.offer!.availableItems!.single.price, 20.5);

      api.response = const Response(statusCode: 404);
      final missing = await repository.getRequestDetails(9);
      expect(missing.isNotFound, isTrue);
      expect(missing.request, isNull);
    });

    test('medicines encode the search and read both lists', () async {
      final _FakeApiClient api = _FakeApiClient(const Response(statusCode: 200, body: {
        'alternatives': [{'item_id': 6, 'stock': 3}],
        'others': [{'item_id': 4, 'variant': 'Red', 'stock': '0'}],
      }));
      final PrescriptionRequestRepository repository = PrescriptionRequestRepository(apiClient: api);
      final medicines = await repository.getMedicines(9, search: 'cold & flu');
      expect(api.uri, '/api/v1/vendor/prescription-requests/9/medicines?search=cold+%26+flu');
      expect(medicines!.alternatives.single.itemId, 6);
      expect(medicines.others.single.itemId, 4);
      expect(medicines.others.single.variant, 'Red');
      expect(medicines.others.single.stock, 0);

      await repository.getMedicines(9, forItemId: 12);
      expect(api.uri, '/api/v1/vendor/prescription-requests/9/medicines?search=&for_item_id=12');

      api.response = const Response(statusCode: 200, body: {});
      final empty = await repository.getMedicines(9);
      expect(empty!.alternatives, isEmpty);
      expect(empty.others, isEmpty);
    });

    test('offer details parse unavailable items with their alternatives', () {
      final PrescriptionOfferModel offer = PrescriptionOfferModel.fromJson({
        'unavailable_items': [{'name': 'Omeprazole 20 mg', 'item_id': null, 'quantity': 1,
          'alternatives': [{'item_id': '700', 'quantity': '2', 'price': '9.5'}]}],
      });
      final PrescriptionOfferItemModel item = offer.unavailableItems!.single;
      expect(item.name, 'Omeprazole 20 mg');
      expect(item.itemId, isNull);
      expect(item.alternatives!.single.itemId, 700);
      expect(item.alternatives!.single.quantity, 2);
      expect(item.alternatives!.single.price, 9.5);
      expect(offer.toJson()['unavailable_items'][0]['alternatives'][0]['item_id'], 700);
    });

    test('offer posts without handling errors and returns the server message', () async {
      final _FakeApiClient api = _FakeApiClient(const Response(statusCode: 422, statusText: 'Stock is not enough'));
      final ResponseModel result = await PrescriptionRequestRepository(apiClient: api).submitOffer(9, {'available': []});
      expect(api.uri, '/api/v1/vendor/prescription-requests/9/offer');
      expect(api.handleError, isFalse);
      expect(result.isSuccess, isFalse);
      expect(result.message, 'Stock is not enough');
    });
  });

  test('service builds the exact offer body', () async {
    final _FakeRepository repository = _FakeRepository();
    await PrescriptionRequestService(prescriptionRequestRepositoryInterface: repository).submitOffer(9, [
      PrescriptionOfferLine(medicine: _medicine(4, variant: 'Red'), quantity: 2),
      PrescriptionOfferLine(medicine: _medicine(5)),
    ], [
      PrescriptionUnavailableLine(name: '  Omeprazole 20 mg ', alternatives: [PrescriptionOfferLine(medicine: _medicine(700), quantity: 3)]),
      PrescriptionUnavailableLine(name: 'Zinc'),
      PrescriptionUnavailableLine(name: 'Napa', medicine: _medicine(636, variant: '10mg', stock: 0)),
    ]);
    expect(repository.body, {
      'available': [
        {'item_id': 4, 'variant': 'Red', 'quantity': 2},
        {'item_id': 5, 'variant': null, 'quantity': 1},
      ],
      'unavailable': [
        {'name': 'Omeprazole 20 mg', 'alternatives': [{'item_id': 700, 'variant': null, 'quantity': 3}]},
        {'name': 'Zinc', 'alternatives': []},
        {'item_id': 636, 'variant': '10mg', 'alternatives': []},
      ],
    });
  });

  group('controller', () {
    late _FakeService service;
    late PrescriptionRequestController controller;
    setUp(() {
      service = _FakeService();
      controller = PrescriptionRequestController(prescriptionRequestServiceInterface: service);
    });

    test('appends pages, skips a loaded page and replaces on page 1', () async {
      service.pages = {
        1: (requests: [_request(1)], totalSize: 11),
        2: (requests: [_request(2)], totalSize: 11),
      };
      await controller.getRequestList(offset: 1);
      await controller.getRequestList(offset: 2);
      await controller.getRequestList(offset: 2);
      expect(controller.requestList!.map((r) => r.id), [1, 2]);
      expect(service.requestedPages, [1, 2]);
      expect(controller.offset, 2);
      expect(controller.totalSize, 11);

      await controller.getRequestList(offset: 1);
      expect(controller.requestList!.map((r) => r.id), [1]);
    });

    test('a failed first page ends loading', () async {
      await controller.getRequestList(offset: 1, reload: true);
      expect(controller.requestList, isEmpty);
    });

    test('details not found, and a silent reload keeps what is shown', () async {
      service.details = (request: null, isNotFound: true);
      await controller.getRequestDetails(9);
      expect(controller.requestNotFound, isTrue);
      expect(controller.requestDetails, isNull);

      service.details = (request: _request(9), isNotFound: false);
      await controller.getRequestDetails(9);
      expect(controller.requestNotFound, isFalse);
      expect(controller.requestDetails!.id, 9);

      controller.addOfferLine(_medicine(1));
      service.details = (request: null, isNotFound: false);
      await controller.getRequestDetails(9, reload: false);
      expect(controller.requestDetails!.id, 9);
      expect(controller.offerLines, hasLength(1));

      await controller.getRequestDetails(9);
      expect(controller.offerLines, isEmpty);
    });

    test('offer lines: add, duplicate, variant, out of stock, cap, no stock, remove', () {
      expect(controller.addOfferLine(_medicine(1, variant: 'Red', stock: 2)), isTrue);
      expect(controller.addOfferLine(_medicine(1, variant: 'Red')), isFalse);
      expect(controller.addOfferLine(_medicine(1, variant: 'Blue')), isTrue);
      expect(controller.addOfferLine(_medicine(2, stock: 0)), isTrue);
      expect(controller.unavailableLines.single.medicine?.itemId, 2);
      expect(controller.addOfferLine(_medicine(2, stock: 0)), isFalse);
      expect(controller.addOfferLine(_medicine(3, stock: null)), isTrue);
      expect(controller.isAdded(_medicine(1, variant: 'Red')), isTrue);

      controller.incrementQuantity(0);
      controller.incrementQuantity(0);
      expect(controller.offerLines[0].quantity, 2);

      for(int i = 0; i < 20; i++) {
        controller.incrementQuantity(2);
      }
      expect(controller.offerLines[2].quantity, 21);

      controller.decrementQuantity(0);
      expect(controller.offerLines[0].quantity, 1);
      controller.decrementQuantity(0);
      expect(controller.offerLines.map((l) => l.medicine.variant), ['Blue', null]);
    });

    test('a stale search result is dropped', () async {
      final Completer<List<PrescriptionMedicineModel>?> slow = Completer();
      service.medicines = {'a': slow.future, 'ab': Future.value([_medicine(2)])};

      final Future<void> first = controller.searchMedicines(9, 'a');
      await controller.searchMedicines(9, 'ab');
      slow.complete([_medicine(1)]);
      await first;

      expect(controller.medicineList!.map((m) => m.itemId), [2]);
    });

    test('a repeated search shows the cached list at once and refreshes it in the background', () async {
      service.medicines = {'': Future.value([_medicine(1)])};
      await controller.searchMedicines(9, '');

      final Completer<List<PrescriptionMedicineModel>?> refresh = Completer();
      service.medicines = {'': refresh.future};
      final Future<void> second = controller.searchMedicines(9, '');
      expect(controller.medicineList!.map((m) => m.itemId), [1]); // no loader

      refresh.complete([_medicine(1), _medicine(2)]);
      await second;
      expect(controller.medicineList!.map((m) => m.itemId), [1, 2]);

      service.medicines = {};
      await controller.searchMedicines(9, ''); // a failed refresh keeps the cached list
      expect(controller.medicineList!.map((m) => m.itemId), [1, 2]);

      await controller.searchMedicines(10, ''); // another request starts fresh
      expect(controller.medicineList, isEmpty);
    });

    test('a search for alternatives passes for_item_id and caches it apart from the plain search', () async {
      service.medicines = {'': Future.value([_medicine(1)])};
      await controller.searchMedicines(9, '');
      await controller.searchMedicines(9, '', forItemId: 636);
      expect(service.medicineCalls.map((call) => call.forItemId), [null, 636]);
      expect(controller.medicineList!.single.itemId, 1);
    });

    test('unavailable-name suggestions are the out-of-stock medicines only', () async {
      service.medicines = {'na': Future.value([_medicine(1, stock: 0), _medicine(2, stock: 5), _medicine(3, stock: 0)])};
      expect((await controller.searchOutOfStockMedicines(9, 'na')).map((m) => m.itemId), [1, 3]);
      service.medicines['']= Future.value([_medicine(4, stock: 0), _medicine(5, stock: 2)]);
      // A blank name (field just focused) lists every out-of-stock medicine.
      expect((await controller.searchOutOfStockMedicines(9, '  ')).map((m) => m.itemId), [4]);
      expect(service.medicineCalls.last.search, '');
    });

    test('picking an out-of-stock medicine for an unavailable entry', () {
      controller.addUnavailableLine();
      controller.addUnavailableLine();
      final PrescriptionMedicineModel napa = _medicine(636, stock: 0);
      expect(controller.selectUnavailableMedicine(0, napa), isTrue);
      expect(controller.unavailableLines[0].medicine, napa);
      expect(controller.unavailableLines[0].name, 'm636');
      expect(controller.isAdded(napa), isTrue);
      expect(controller.selectUnavailableMedicine(1, napa), isFalse); // once per offer
      expect(controller.unavailableLines[1].medicine, isNull);
    });

    test('a failed search shows the empty state', () async {
      await controller.searchMedicines(9, 'x');
      expect(controller.medicineList, isEmpty);
      expect(controller.alternativeMedicineList, isEmpty);
    });

    test('a search fills both lists', () async {
      service.medicines = {'': Future.value([_medicine(2)])};
      service.alternatives = [_medicine(3)];
      await controller.searchMedicines(9, '');
      expect(controller.medicineList!.map((m) => m.itemId), [2]);
      expect(controller.alternativeMedicineList!.map((m) => m.itemId), [3]);
    });

    test('unavailable lines: add, rename, remove keeps the other keys, 50 cap, reload clears', () async {
      controller.addUnavailableLine();
      controller.addUnavailableLine();
      controller.setUnavailableName(1, 'Zinc');
      final int secondKey = controller.unavailableLines[1].key;
      expect(controller.unavailableLines[0].key, isNot(secondKey));

      controller.removeUnavailableLine(0);
      expect(controller.unavailableLines.single.name, 'Zinc');
      expect(controller.unavailableLines.single.key, secondKey);

      for(int i = 0; i < 60; i++) {
        controller.addUnavailableLine();
      }
      expect(controller.unavailableLines, hasLength(PrescriptionRequestController.maxUnavailableLines));

      service.details = (request: _request(9), isNotFound: false);
      await controller.getRequestDetails(9);
      expect(controller.unavailableLines, isEmpty);
    });

    test('alternatives: duplicates across the offer, out of stock, 10 cap, stepper', () {
      controller.addOfferLine(_medicine(1));
      controller.addUnavailableLine();
      controller.addUnavailableLine();

      expect(controller.addAlternative(0, _medicine(1)), isFalse);
      expect(controller.addAlternative(0, _medicine(2, stock: 0)), isFalse);
      expect(controller.addAlternative(0, _medicine(3, stock: 2)), isTrue);
      expect(controller.addAlternative(1, _medicine(3)), isFalse);
      expect(controller.addOfferLine(_medicine(3)), isFalse);
      expect(controller.isAdded(_medicine(3)), isTrue);

      controller.incrementAlternative(0, 0);
      controller.incrementAlternative(0, 0);
      expect(controller.unavailableLines[0].alternatives[0].quantity, 2);
      controller.decrementAlternative(0, 0);
      expect(controller.unavailableLines[0].alternatives[0].quantity, 1);
      controller.decrementAlternative(0, 0);
      expect(controller.unavailableLines[0].alternatives, isEmpty);

      for(int i = 10; i < 25; i++) {
        controller.addAlternative(1, _medicine(i));
      }
      expect(controller.unavailableLines[1].alternatives, hasLength(PrescriptionRequestController.maxAlternatives));
    });
  });

  group('submit', () {
    late _FakeService service;
    late PrescriptionRequestController controller;

    Future<void> pump(WidgetTester tester) async {
      service = _FakeService();
      controller = PrescriptionRequestController(prescriptionRequestServiceInterface: service);
      await tester.pumpWidget(const GetMaterialApp(home: Scaffold()));
    }

    Future<void> settleSnackbar(WidgetTester tester) async {
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();
    }

    testWidgets('no lines shows a snackbar and calls nothing', (tester) async {
      await pump(tester);
      expect(await controller.submitOffer(9), isFalse);
      expect(service.submittedLines, isNull);
      await tester.pump();
      expect(find.text('please_add_at_least_one_medicine'), findsOneWidget);
      await settleSnackbar(tester);
    });

    testWidgets('a blank unavailable name shows a snackbar and calls nothing', (tester) async {
      await pump(tester);
      controller.addOfferLine(_medicine(1));
      controller.addUnavailableLine();
      controller.setUnavailableName(0, '   ');
      expect(await controller.submitOffer(9), isFalse);
      expect(service.submittedLines, isNull);
      await tester.pump();
      expect(find.text('please_enter_unavailable_medicine_name'), findsOneWidget);
      await settleSnackbar(tester);
    });

    testWidgets('a picked unavailable medicine needs no typed name', (tester) async {
      await tester.pumpWidget(const GetMaterialApp(home: SizedBox()));
      final _FakeService service = _FakeService();
      final PrescriptionRequestController controller = PrescriptionRequestController(prescriptionRequestServiceInterface: service);
      controller.addUnavailableLine();
      controller.selectUnavailableMedicine(0, _medicine(636, stock: 0));
      controller.setUnavailableName(0, '');
      expect(await controller.submitOffer(9), isTrue);
      expect(service.submittedUnavailable!.single.toJson()['item_id'], 636);
      await tester.pump(const Duration(seconds: 4));
    });

    testWidgets('only unavailable medicines can be submitted, and success clears them', (tester) async {
      await pump(tester);
      controller.addUnavailableLine();
      controller.setUnavailableName(0, 'Omeprazole');
      controller.addAlternative(0, _medicine(700));
      service.details = (request: _request(9, status: 'submitted'), isNotFound: false);

      expect(await controller.submitOffer(9), isTrue);
      expect(service.submittedLines, isEmpty);
      expect(service.submittedUnavailable!.single.name, 'Omeprazole');
      expect(service.submittedUnavailable!.single.alternatives.single.medicine.itemId, 700);
      expect(controller.unavailableLines, isEmpty);
      await settleSnackbar(tester);
    });

    testWidgets('success clears lines, refreshes details and replaces the list row', (tester) async {
      await pump(tester);
      service.pages = {1: (requests: [_request(8), _request(9, status: 'assigned')], totalSize: 2)};
      await controller.getRequestList(offset: 1);
      controller.addOfferLine(_medicine(1));
      service.details = (request: _request(9, status: 'submitted'), isNotFound: false);

      expect(await controller.submitOffer(9), isTrue);
      expect(service.submittedLines!.single.medicine.itemId, 1);
      expect(controller.offerLines, isEmpty);
      expect(controller.requestDetails!.status, 'submitted');
      expect(controller.requestList!.map((r) => r.status), [null, 'submitted']);
      expect(controller.isSubmitting, isFalse);
      await tester.pump();
      expect(find.text('Offer submitted'), findsOneWidget);
      await settleSnackbar(tester);
    });

    testWidgets('failure keeps the lines and shows the server message', (tester) async {
      await pump(tester);
      service.submitResult = ResponseModel(false, 'Stock is not enough');
      controller.addOfferLine(_medicine(1));

      expect(await controller.submitOffer(9), isFalse);
      expect(controller.offerLines, hasLength(1));
      expect(controller.isSubmitting, isFalse);
      await tester.pump();
      expect(find.text('Stock is not enough'), findsOneWidget);
      await settleSnackbar(tester);
    });
  });

  group('screens', () {
    testWidgets('list shows the card with status and the image count', (tester) async {
      final _FakeService service = _FakeService()..pages = {1: (requests: [
        PrescriptionRequestModel(id: 1, status: 'not_accepted', images: ['a', 'b', 'c'], customer: PrescriptionCustomerModel(name: 'Alice')),
      ], totalSize: 1)};
      Get.put(PrescriptionRequestController(prescriptionRequestServiceInterface: service));
      await tester.pumpWidget(const GetMaterialApp(home: PrescriptionRequestListScreen()));
      await tester.pump();
      expect(find.text('Alice'), findsOneWidget);
      expect(find.text('not_accepted'), findsOneWidget);
      expect(find.text('+2'), findsOneWidget);
    });

    testWidgets('details with lines shows the steppers and the action bar', (tester) async {
      Get.put<SplashController>(_FakeSplash());
      final _FakeService service = _FakeService()..details = (request: PrescriptionRequestModel(
        id: 9, canSubmitOffer: true, images: ['a'], customer: PrescriptionCustomerModel(name: 'Alice', phone: '0123'),
      ), isNotFound: false);
      final PrescriptionRequestController controller = Get.put(PrescriptionRequestController(prescriptionRequestServiceInterface: service));
      await tester.pumpWidget(const GetMaterialApp(home: PrescriptionRequestDetailsScreen(requestId: 9)));
      await tester.pump();
      await tester.pump();
      controller.addOfferLine(_medicine(1));
      await tester.pump();
      expect(find.text('add_available_medicine'), findsOneWidget);
      expect(find.text('m1'), findsOneWidget);
      expect(find.text('submit'), findsOneWidget);
    });

    testWidgets('the medicine dropdown runs the first search, shows both sections and adds the pick', (tester) async {
      Get.put<SplashController>(_FakeSplash());
      final _FakeService service = _FakeService()
        ..details = (request: PrescriptionRequestModel(id: 9, canSubmitOffer: true), isNotFound: false)
        ..medicines = {'': Future.value([_medicine(7)])}
        ..alternatives = [_medicine(8)];
      final PrescriptionRequestController controller = Get.put(PrescriptionRequestController(prescriptionRequestServiceInterface: service));
      await tester.pumpWidget(const GetMaterialApp(home: PrescriptionRequestDetailsScreen(requestId: 9)));
      await tester.pump();
      await tester.pump();
      await tester.tap(find.text('select_medicine'));
      await tester.pump();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(tester.takeException(), isNull);
      expect(find.byType(Dialog), findsNothing);
      expect(find.text('search_by_item_name'), findsOneWidget);
      expect(find.text('alternative_medicine'), findsOneWidget);
      // The other medicines follow the alternatives without a heading of their own.
      expect(find.text('others'), findsNothing);
      expect(find.text('m7'), findsOneWidget);

      await tester.tap(find.text('m7'));
      await tester.pump();
      expect(controller.offerLines.single.medicine.itemId, 7);
      expect(find.text('search_by_item_name'), findsNothing);
      expect(find.text('m7'), findsOneWidget);
    });

    testWidgets('the dropdown opens below its field, scrolling the page when there is no room', (tester) async {
      tester.view.physicalSize = const Size(360, 560);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      Get.put<SplashController>(_FakeSplash());
      final _FakeService service = _FakeService()
        ..details = (request: PrescriptionRequestModel(id: 9, canSubmitOffer: true, images: ['a']), isNotFound: false)
        ..medicines = {'': Future.value([_medicine(7)])};
      final PrescriptionRequestController controller = Get.put(PrescriptionRequestController(prescriptionRequestServiceInterface: service));
      await tester.pumpWidget(const GetMaterialApp(home: PrescriptionRequestDetailsScreen(requestId: 9)));
      await tester.pump();
      await tester.pump();
      // Bring the field just inside the bottom edge, where the dropdown has no room below it.
      final ScrollPosition position = tester.state<ScrollableState>(
        find.descendant(of: find.byType(SingleChildScrollView), matching: find.byType(Scrollable)).first,
      ).position;
      position.jumpTo(position.pixels + tester.getCenter(find.text('select_medicine')).dy - 440);
      await tester.pumpAndSettle();
      final double startTop = tester.getTopLeft(find.text('select_medicine')).dy;
      expect(startTop, greaterThan(400));

      await tester.tap(find.text('select_medicine'));
      await tester.pump();
      expect(find.text('search_by_item_name'), findsOneWidget); // shows at once, not after the scroll
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(controller.isMedicineDropdownOpen, isTrue);
      expect(tester.getTopLeft(find.text('select_medicine')).dy, lessThan(startTop)); // the page scrolled up
      double fieldBottom = tester.getBottomLeft(find.text('select_medicine')).dy;
      expect(tester.getTopLeft(find.text('search_by_item_name')).dy, greaterThan(fieldBottom));
      expect(tester.getBottomLeft(find.text('m7')).dy, lessThanOrEqualTo(560));

      // The keyboard opens: the page scrolls further so the whole list sits above it.
      tester.view.viewInsets = const FakeViewPadding(bottom: 200);
      await tester.pumpAndSettle();
      fieldBottom = tester.getBottomLeft(find.text('select_medicine')).dy;
      expect(tester.getTopLeft(find.text('search_by_item_name')).dy, greaterThan(fieldBottom));
      expect(tester.getBottomLeft(find.text('m7')).dy, lessThanOrEqualTo(360));
      tester.view.resetViewInsets();
      await tester.pumpAndSettle();

      await tester.tapAt(const Offset(5, 80)); // outside the dropdown
      await tester.pumpAndSettle();
      expect(find.text('search_by_item_name'), findsNothing);
      expect(controller.isMedicineDropdownOpen, isFalse);
    });

    testWidgets('the dropdown closes when its search field loses focus or the keyboard is dismissed', (tester) async {
      Get.put<SplashController>(_FakeSplash());
      final _FakeService service = _FakeService()
        ..details = (request: PrescriptionRequestModel(id: 9, canSubmitOffer: true), isNotFound: false)
        ..medicines = {'': Future.value([_medicine(7)])};
      final PrescriptionRequestController controller = Get.put(PrescriptionRequestController(prescriptionRequestServiceInterface: service));
      await tester.pumpWidget(const GetMaterialApp(home: PrescriptionRequestDetailsScreen(requestId: 9)));
      await tester.pump();
      await tester.pump();
      Future<void> openAndFocus() async {
        await tester.tap(find.text('select_medicine'));
        await tester.pumpAndSettle();
        await tester.showKeyboard(find.widgetWithText(TextField, 'search_by_item_name'));
        tester.view.viewInsets = const FakeViewPadding(bottom: 250);
        await tester.pumpAndSettle();
        expect(find.text('search_by_item_name'), findsOneWidget);
      }

      // Unfocused (keyboard "done", or focus moved elsewhere).
      await openAndFocus();
      FocusManager.instance.primaryFocus?.unfocus();
      tester.view.resetViewInsets();
      await tester.pumpAndSettle();
      expect(find.text('search_by_item_name'), findsNothing);
      expect(controller.isMedicineDropdownOpen, isFalse);

      // Keyboard hidden while the field keeps focus (Android back button).
      await openAndFocus();
      tester.view.resetViewInsets();
      await tester.pumpAndSettle();
      expect(find.text('search_by_item_name'), findsNothing);
      expect(controller.isMedicineDropdownOpen, isFalse);
    });

    testWidgets('closing the dropdown cancels a search still waiting to fire', (tester) async {
      Get.put<SplashController>(_FakeSplash());
      final _FakeService service = _FakeService()
        ..details = (request: PrescriptionRequestModel(id: 9, canSubmitOffer: true), isNotFound: false)
        ..medicines = {'': Future.value([_medicine(7)]), 'ome': Future.value([_medicine(8)])};
      final PrescriptionRequestController controller = Get.put(PrescriptionRequestController(prescriptionRequestServiceInterface: service));
      await tester.pumpWidget(const GetMaterialApp(home: PrescriptionRequestDetailsScreen(requestId: 9)));
      await tester.pump();
      await tester.pump();
      await tester.tap(find.text('select_medicine'));
      await tester.pumpAndSettle();

      await tester.enterText(find.widgetWithText(TextField, 'search_by_item_name'), 'ome');
      await tester.pump(const Duration(milliseconds: 100));
      await tester.tapAt(const Offset(5, 80));
      await tester.pump(const Duration(seconds: 1));
      expect(controller.medicineSearch, '');
      expect(controller.medicineList!.single.itemId, 7);
    });

    testWidgets('+ Add shows an unavailable entry whose name reaches the controller', (tester) async {
      Get.put<SplashController>(_FakeSplash());
      final _FakeService service = _FakeService()
        ..details = (request: PrescriptionRequestModel(id: 9, canSubmitOffer: true), isNotFound: false);
      final PrescriptionRequestController controller = Get.put(PrescriptionRequestController(prescriptionRequestServiceInterface: service));
      await tester.pumpWidget(const GetMaterialApp(home: PrescriptionRequestDetailsScreen(requestId: 9)));
      await tester.pump();
      await tester.pump();
      expect(find.text('add_unavailable_medicine'), findsOneWidget);

      await tester.tap(find.text('add'));
      await tester.pump();
      expect(find.byType(UnavailableMedicineEntryWidget), findsOneWidget);
      expect(find.text('+ alternative_medicine'), findsOneWidget);

      await tester.enterText(find.descendant(of: find.byType(UnavailableMedicineEntryWidget), matching: find.byType(TextField)), 'Omeprazole');
      expect(controller.unavailableLines.single.name, 'Omeprazole');
    });

    testWidgets('the unavailable name suggests out-of-stock medicines; a pick shows a row with only delete', (tester) async {
      Get.put<SplashController>(_FakeSplash());
      final _FakeService service = _FakeService()
        ..details = (request: PrescriptionRequestModel(id: 9, canSubmitOffer: true), isNotFound: false)
        ..medicines = {'Na': Future.value([_medicine(636, stock: 0), _medicine(637, stock: 4)])};
      final PrescriptionRequestController controller = Get.put(PrescriptionRequestController(prescriptionRequestServiceInterface: service));
      await tester.pumpWidget(const GetMaterialApp(home: PrescriptionRequestDetailsScreen(requestId: 9)));
      await tester.pump();
      await tester.pump();
      await tester.tap(find.text('add'));
      await tester.pump();

      final Finder nameField = find.descendant(of: find.byType(UnavailableMedicineEntryWidget), matching: find.byType(TextField));
      await tester.showKeyboard(nameField);
      await tester.enterText(nameField, 'Na');
      await tester.pumpAndSettle();
      expect(find.text('m636'), findsOneWidget);
      expect(find.text('m637'), findsNothing); // in stock: not a suggestion

      await tester.tap(find.text('m636'));
      await tester.pumpAndSettle();
      expect(controller.unavailableLines.single.medicine?.itemId, 636);
      expect(find.descendant(of: find.byType(UnavailableMedicineEntryWidget), matching: find.byType(TextField)), findsNothing);
      expect(find.text('unavailable_medicine'), findsOneWidget);
      expect(find.byType(QuantityButtonWidget), findsOneWidget); // only the delete, no count

      await tester.tap(find.byType(QuantityButtonWidget));
      await tester.pump();
      expect(controller.unavailableLines, isEmpty);
    });

    testWidgets('+ Add scrolls to the new card, and typing scrolls the suggestions above the keyboard', (tester) async {
      tester.view.physicalSize = const Size(360, 560);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      Get.put<SplashController>(_FakeSplash());
      final _FakeService service = _FakeService()
        ..details = (request: PrescriptionRequestModel(id: 9, canSubmitOffer: true, images: ['a']), isNotFound: false)
        ..medicines = {'Na': Future.value([_medicine(636, stock: 0), _medicine(638, stock: 0)])};
      Get.put(PrescriptionRequestController(prescriptionRequestServiceInterface: service));
      await tester.pumpWidget(const GetMaterialApp(home: PrescriptionRequestDetailsScreen(requestId: 9)));
      await tester.pump();
      await tester.pump();

      final ScrollPosition position = tester.state<ScrollableState>(
        find.descendant(of: find.byType(SingleChildScrollView), matching: find.byType(Scrollable)).first,
      ).position;
      final double bottomBarTop = tester.getTopLeft(find.text('submit')).dy;

      // Add three entries; each new card ends up fully visible above the bottom bar.
      for(int i = 0; i < 3; i++) {
        await tester.ensureVisible(find.text('add'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('add'));
        await tester.pumpAndSettle();
        final Rect card = tester.getRect(find.byType(UnavailableMedicineEntryWidget).last);
        expect(card.bottom, lessThanOrEqualTo(bottomBarTop));
        expect(card.top, greaterThanOrEqualTo(0));
      }
      expect(position.pixels, greaterThan(0));

      // Typing with a 200px keyboard: the suggestions open below the field and fit above the keyboard.
      final Finder nameField = find.descendant(of: find.byType(UnavailableMedicineEntryWidget).last, matching: find.byType(TextField));
      await tester.showKeyboard(nameField);
      tester.view.viewInsets = const FakeViewPadding(bottom: 200);
      await tester.pumpAndSettle();
      await tester.enterText(nameField, 'Na');
      await tester.pump(const Duration(milliseconds: 500)); // past the package's search debounce
      await tester.pumpAndSettle();
      final Finder suggestionCard = find.byWidgetPredicate((widget) => widget is Material && widget.elevation == 6);
      expect(find.text('m636'), findsOneWidget);
      expect(tester.getTopLeft(suggestionCard).dy, greaterThanOrEqualTo(tester.getBottomLeft(nameField).dy));
      expect(tester.getBottomLeft(suggestionCard).dy, lessThanOrEqualTo(560 - 200));
      // Both suggestions are fully shown, not clipped into a squeezed box.
      expect(tester.getBottomLeft(find.text('m638')).dy, lessThanOrEqualTo(tester.getBottomLeft(suggestionCard).dy));

      tester.view.resetViewInsets();
      await tester.pumpAndSettle();
    });

    testWidgets('a name with no out-of-stock match draws no empty suggestion box', (tester) async {
      Get.put<SplashController>(_FakeSplash());
      final _FakeService service = _FakeService()
        ..details = (request: PrescriptionRequestModel(id: 9, canSubmitOffer: true), isNotFound: false)
        ..medicines = {'Na': Future.value([_medicine(636, stock: 0)]), 'Napa 20mg': Future.value([_medicine(637, stock: 5)])};
      Get.put(PrescriptionRequestController(prescriptionRequestServiceInterface: service));
      await tester.pumpWidget(const GetMaterialApp(home: PrescriptionRequestDetailsScreen(requestId: 9)));
      await tester.pump();
      await tester.pump();
      await tester.tap(find.text('add'));
      await tester.pump();
      final Finder nameField = find.descendant(of: find.byType(UnavailableMedicineEntryWidget), matching: find.byType(TextField));
      final Finder suggestionCard = find.byWidgetPredicate((widget) => widget is Material && widget.elevation == 6);
      await tester.showKeyboard(nameField);

      await tester.enterText(nameField, 'Na');
      await tester.pumpAndSettle();
      expect(suggestionCard, findsOneWidget);

      // Only an in-stock match: no suggestions, and no empty card left behind.
      await tester.enterText(nameField, 'Napa 20mg');
      await tester.pump(const Duration(milliseconds: 500)); // past the package's search debounce
      await tester.pumpAndSettle();
      expect(find.byType(MedicineTileWidget), findsNothing);
      expect(suggestionCard, findsNothing);

      // Leaving the field leaves nothing behind either.
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(suggestionCard, findsNothing);
    });

    testWidgets('name suggestions open on focus, narrow while typing and close when the name is done', (tester) async {
      Get.put<SplashController>(_FakeSplash());
      final _FakeService service = _FakeService()
        ..details = (request: PrescriptionRequestModel(id: 9, canSubmitOffer: true), isNotFound: false)
        ..medicines = {
          '': Future.value([_medicine(636, stock: 0), _medicine(640, stock: 0)]),
          'Na': Future.value([_medicine(636, stock: 0)]),
        };
      Get.put(PrescriptionRequestController(prescriptionRequestServiceInterface: service));
      await tester.pumpWidget(const GetMaterialApp(home: PrescriptionRequestDetailsScreen(requestId: 9)));
      await tester.pump();
      await tester.pump();
      await tester.tap(find.text('add'));
      await tester.pumpAndSettle();
      final Finder nameField = find.descendant(of: find.byType(UnavailableMedicineEntryWidget), matching: find.byType(TextField));

      // Focusing alone already shows every out-of-stock medicine.
      await tester.tap(nameField);
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pumpAndSettle();
      expect(find.text('m636'), findsOneWidget);
      expect(find.text('m640'), findsOneWidget);

      // Typing narrows them; the keyboard's Done closes them.
      await tester.enterText(nameField, 'Na');
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pumpAndSettle();
      expect(find.text('m636'), findsOneWidget);
      expect(find.text('m640'), findsNothing);
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(find.byType(MedicineTileWidget), findsNothing);

      // Focusing again reopens them, for the text already in the field.
      await tester.tap(nameField);
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pumpAndSettle();
      expect(find.text('m636'), findsOneWidget);

      // The keyboard hidden with the field still focused (Android back) closes them.
      tester.view.viewInsets = const FakeViewPadding(bottom: 250);
      await tester.pumpAndSettle();
      tester.view.resetViewInsets();
      await tester.pumpAndSettle();
      expect(find.byType(MedicineTileWidget), findsNothing);
    });

    testWidgets('text that is not picked stays as the typed name, and a tap outside unfocuses it', (tester) async {
      Get.put<SplashController>(_FakeSplash());
      final _FakeService service = _FakeService()
        ..details = (request: PrescriptionRequestModel(id: 9, canSubmitOffer: true), isNotFound: false);
      final PrescriptionRequestController controller = Get.put(PrescriptionRequestController(prescriptionRequestServiceInterface: service));
      await tester.pumpWidget(const GetMaterialApp(home: PrescriptionRequestDetailsScreen(requestId: 9)));
      await tester.pump();
      await tester.pump();
      await tester.tap(find.text('add'));
      await tester.pump();

      final Finder nameField = find.descendant(of: find.byType(UnavailableMedicineEntryWidget), matching: find.byType(TextField));
      await tester.showKeyboard(nameField);
      await tester.enterText(nameField, 'Omeprazole 20 mg');
      await tester.pumpAndSettle();
      bool nameHasFocus() => tester.widget<EditableText>(find.descendant(of: nameField, matching: find.byType(EditableText))).focusNode.hasFocus;
      expect(nameHasFocus(), isTrue);

      await tester.tap(find.text('add_unavailable_medicine'));
      await tester.pumpAndSettle();
      expect(nameHasFocus(), isFalse);
      expect(controller.unavailableLines.single.name, 'Omeprazole 20 mg');
      expect(controller.unavailableLines.single.medicine, isNull);
    });

    testWidgets('opening request B over A keeps A: back restores its details and offer, and Submit sends it to A', (tester) async {
      Get.put<SplashController>(_FakeSplash());
      final _FakeService service = _FakeService();
      service.detailsById[9] = (request: PrescriptionRequestModel(id: 9, canSubmitOffer: true, customer: PrescriptionCustomerModel(name: 'Alice')), isNotFound: false);
      service.detailsById[10] = (request: PrescriptionRequestModel(id: 10, canSubmitOffer: true, customer: PrescriptionCustomerModel(name: 'Bob')), isNotFound: false);
      final PrescriptionRequestController controller = Get.put(PrescriptionRequestController(prescriptionRequestServiceInterface: service));
      await tester.pumpWidget(const GetMaterialApp(home: PrescriptionRequestDetailsScreen(requestId: 9)));
      await tester.pumpAndSettle();
      controller.addOfferLine(_medicine(1));
      controller.addUnavailableLine();
      controller.setUnavailableName(0, 'Zinc');
      await tester.pumpAndSettle();
      expect(find.text('Alice'), findsOneWidget);

      // A push opens request B on top.
      Get.to(() => const PrescriptionRequestDetailsScreen(requestId: 10));
      await tester.pumpAndSettle();
      expect(find.text('Bob'), findsOneWidget);
      expect(controller.offerLines, isEmpty);

      // Back to A: its details and the unfinished offer are as they were.
      Get.back();
      await tester.pumpAndSettle();
      expect(find.text('Alice'), findsOneWidget);
      expect(find.text('Bob'), findsNothing);
      expect(controller.requestDetails!.id, 9);
      expect(controller.offerLines.single.medicine.itemId, 1);
      expect(controller.unavailableLines.single.name, 'Zinc');

      await tester.tap(find.text('submit'));
      await tester.pumpAndSettle();
      expect(service.submittedId, 9);
      expect(service.submittedLines!.single.medicine.itemId, 1);
      await tester.pump(const Duration(seconds: 5)); // let the success snackbar finish
      Get.closeAllSnackbars();
      await tester.pumpAndSettle();
    });

    testWidgets('details with an offer is read-only', (tester) async {
      Get.put<SplashController>(_FakeSplash());
      final _FakeService service = _FakeService()..details = (request: PrescriptionRequestModel(
        id: 9, canSubmitOffer: false, offer: PrescriptionOfferModel(availableItems: [PrescriptionOfferItemModel(name: 'Paracetamol', quantity: 2)]),
      ), isNotFound: false);
      Get.put(PrescriptionRequestController(prescriptionRequestServiceInterface: service));
      await tester.pumpWidget(const GetMaterialApp(home: PrescriptionRequestDetailsScreen(requestId: 9)));
      await tester.pump();
      await tester.pump();
      expect(find.text('available_medicine'), findsOneWidget);
      expect(find.text('Paracetamol'), findsOneWidget);
      expect(find.text('unavailable_medicine'), findsNothing);
      expect(find.text('submit'), findsNothing);
    });

    testWidgets('details with an offer shows unavailable medicines and their alternatives', (tester) async {
      Get.put<SplashController>(_FakeSplash());
      final _FakeService service = _FakeService()..details = (request: PrescriptionRequestModel(
        id: 9, canSubmitOffer: false, offer: PrescriptionOfferModel(unavailableItems: [PrescriptionOfferItemModel(
          name: 'Omeprazole 20 mg', alternatives: [PrescriptionOfferItemModel(name: 'Esomeprazole', quantity: 1)],
        )]),
      ), isNotFound: false);
      Get.put(PrescriptionRequestController(prescriptionRequestServiceInterface: service));
      await tester.pumpWidget(const GetMaterialApp(home: PrescriptionRequestDetailsScreen(requestId: 9)));
      await tester.pump();
      await tester.pump();
      expect(find.text('available_medicine'), findsNothing);
      expect(find.text('unavailable_medicine'), findsNWidgets(2));
      expect(find.text('Omeprazole 20 mg'), findsOneWidget);
      expect(find.text('alternative_medicine'), findsOneWidget);
      expect(find.text('Esomeprazole'), findsOneWidget);
    });
  });
}
