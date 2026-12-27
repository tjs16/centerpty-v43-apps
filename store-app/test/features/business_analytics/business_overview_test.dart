import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:sixam_mart_store/common/widgets/custom_image_widget.dart';
import 'package:sixam_mart_store/features/business_analytics/controllers/business_analytics_controller.dart';
import 'package:sixam_mart_store/features/business_analytics/domain/models/business_overview_model.dart';
import 'package:sixam_mart_store/features/business_analytics/domain/services/business_analytics_service_interface.dart';
import 'package:sixam_mart_store/features/business_analytics/widgets/business_gross_sales_widget.dart';
import 'package:sixam_mart_store/features/business_analytics/widgets/business_top_items_widget.dart';
import 'package:sixam_mart_store/features/auth/controllers/auth_controller.dart';
import 'package:sixam_mart_store/features/home/controllers/provider_my_stores_controller.dart';
import 'package:sixam_mart_store/features/home/domain/models/provider_my_store_model.dart';
import 'package:sixam_mart_store/features/profile/controllers/profile_controller.dart';
import 'package:sixam_mart_store/features/profile/domain/models/profile_model.dart';
import 'package:sixam_mart_store/helper/route_helper.dart';
import 'package:sixam_mart_store/util/dimensions.dart';
import 'package:syncfusion_flutter_charts/charts.dart';

class _FakeService implements BusinessAnalyticsServiceInterface {
  final Map<String, Completer<BusinessEarningChartModel?>> charts = {};
  List<BusinessTopItemModel>? items;
  @override
  Future<BusinessEarningChartModel?> getEarningChart(String period) => (charts[period] = Completer()).future;
  @override
  Future<List<BusinessTopItemModel>?> getTopItems(String uri) async => items;
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeAuth extends GetxController implements AuthController {
  _FakeAuth(this.selectedStoreId, this.moduleType);
  @override
  int? selectedStoreId;
  String moduleType;
  @override
  String getModuleType() => moduleType;
  @override
  Future<void> switchToStore({required int storeId, required int? moduleId, required String? moduleType, bool isPending = false, String page = 'home'}) async {
    selectedStoreId = storeId;
    this.moduleType = moduleType ?? '';
  }
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeProfile extends GetxController implements ProfileController {
  _FakeProfile({this.loads = true});
  final bool loads;
  @override
  ProfileModel? profileModel;
  @override
  Future<void> getProfile() async => profileModel = loads ? ProfileModel() : null;
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeStores extends GetxController implements ProviderMyStoresController {
  @override
  List<ProviderMyStoreModel>? get storeList => [ProviderMyStoreModel(id: 46, moduleId: 1, moduleType: 'food', approvalStatus: 'approved')];
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  test('parses the documented chart and item replies', () {
    final chart = BusinessEarningChartModel.fromJson({'period': 'this_week', 'total': 1250.5, 'labels': ['Mon', 'Tue'], 'values': [0, 550.5]});
    expect(chart.labels, ['Mon', 'Tue']);
    expect(chart.values, [0, 550.5]);

    final item = BusinessTopItemModel.fromJson({'id': 812, 'name': 'Burger', 'image_full_url': null, 'order_count': 96, 'avg_rating': 4.6});
    expect(item.orderCount, 96);
    expect(item.avgRating, 4.6);
  });

  test('a slow reply for a period the user left does not replace the current chart', () async {
    final service = _FakeService();
    final controller = BusinessAnalyticsController(businessAnalyticsServiceInterface: service);

    final first = controller.getEarningChart(period: 'today');
    final second = controller.getEarningChart(period: 'this_year');
    service.charts['this_year']!.complete(BusinessEarningChartModel(period: 'this_year', labels: ['Jan'], values: [1]));
    await second;
    service.charts['today']!.complete(BusinessEarningChartModel(period: 'today', labels: ['0'], values: [2]));
    await first;

    expect(controller.earningChart!.period, 'this_year');
  });

  test('a failed first load ends loading instead of shimmering forever', () async {
    final service = _FakeService();
    final controller = BusinessAnalyticsController(businessAnalyticsServiceInterface: service);

    final load = controller.getEarningChart();
    service.charts['overall']!.complete(null);
    await load;
    await controller.getTopItems();

    expect(controller.earningChart!.labels, isEmpty);
    expect(controller.topSellingItems, isEmpty);
    expect(controller.topRatedItems, isEmpty);
  });

  testWidgets('gross sales draws a chart, and hides when there is nothing to chart', (tester) async {
    final service = _FakeService();
    final controller = Get.put(BusinessAnalyticsController(businessAnalyticsServiceInterface: service));
    addTearDown(Get.reset);
    await tester.pumpWidget(const GetMaterialApp(home: Scaffold(body: BusinessGrossSalesWidget())));
    expect(find.text('gross_sales'), findsOneWidget);
    expect(find.byType(SfCartesianChart), findsNothing);

    final load = controller.getEarningChart();
    service.charts['overall']!.complete(BusinessEarningChartModel(labels: ['1', '2'], values: [100, 2500]));
    await load;
    await tester.pumpAndSettle();
    expect(find.byType(SfCartesianChart), findsOneWidget);
    expect(tester.takeException(), isNull);

    final empty = controller.getEarningChart(period: 'today');
    service.charts['today']!.complete(BusinessEarningChartModel());
    await empty;
    await tester.pumpAndSettle();
    expect(find.text('gross_sales'), findsNothing);
  });

  test('parses the earnings and commission series of the earning chart', () {
    final chart = BusinessEarningChartModel.fromJson({
      'period': 'overall', 'total': 56041.81, 'labels': ['Jan', 'Feb', 'Mar'],
      'values': [7499.1, 6852.46, 73.8],
      'commission_total': 66677.69, 'commission_values': [2105.8, '58986.02', 0],
    });
    expect(chart.commissionTotal, 66677.69);
    expect(chart.commissionValues, [2105.8, 58986.02, 0]);

    final old = BusinessEarningChartModel.fromJson({'labels': ['Jan'], 'values': [1]});
    expect(old.commissionValues, isEmpty);
  });

  testWidgets('gross sales draws earnings and commission as two series, each in the legend', (tester) async {
    final service = _FakeService();
    final controller = Get.put(BusinessAnalyticsController(businessAnalyticsServiceInterface: service));
    addTearDown(Get.reset);
    await tester.pumpWidget(const GetMaterialApp(home: Scaffold(body: BusinessGrossSalesWidget())));

    final load = controller.getEarningChart();
    service.charts['overall']!.complete(BusinessEarningChartModel(
      labels: ['Jan', 'Feb'], values: [100, 2500], commissionTotal: 30, commissionValues: [10, 20],
    ));
    await load;
    await tester.pumpAndSettle();

    expect(tester.widget<SfCartesianChart>(find.byType(SfCartesianChart)).series.length, 2);
    expect(find.text('earnings'), findsOneWidget);
    expect(find.text('commission_given'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a reply without commission draws only the earnings series', (tester) async {
    final service = _FakeService();
    final controller = Get.put(BusinessAnalyticsController(businessAnalyticsServiceInterface: service));
    addTearDown(Get.reset);
    await tester.pumpWidget(const GetMaterialApp(home: Scaffold(body: BusinessGrossSalesWidget())));

    final load = controller.getEarningChart();
    service.charts['overall']!.complete(BusinessEarningChartModel(labels: ['Jan', 'Feb'], values: [100, 2500]));
    await load;
    await tester.pumpAndSettle();

    expect(tester.widget<SfCartesianChart>(find.byType(SfCartesianChart)).series.length, 1);
    expect(find.text('commission_given'), findsNothing);
  });

  Future<void> pump(WidgetTester tester, List<BusinessTopItemModel>? items, {bool showRating = false}) async {
    await tester.pumpWidget(GetMaterialApp(home: Scaffold(body: SingleChildScrollView(
      child: BusinessTopItemsWidget(title: 'title', items: items, showRating: showRating),
    ))));
  }

  Future<void> tapCard(WidgetTester tester, String moduleType, BusinessTopItemModel item) async {
    Get.put<AuthController>(_FakeAuth(1, moduleType));
    Get.put<ProfileController>(_FakeProfile()..profileModel = ProfileModel());
    await tester.pumpWidget(GetMaterialApp(
      getPages: [
        GetPage(name: RouteHelper.itemDetails, page: () => const Text('item details')),
        GetPage(name: RouteHelper.serviceDetails, page: () => const Text('service details')),
      ],
      home: Scaffold(body: SingleChildScrollView(child: BusinessTopItemsWidget(title: 'title', items: [item]))),
    ));
    await tester.tap(find.text(item.name!));
    await tester.pumpAndSettle();
  }

  testWidgets('a card opens its item details in its store', (tester) async {
    await tapCard(tester, 'pharmacy', BusinessTopItemModel(id: 5, storeId: 1, name: 'item'));
    expect(find.text('item details'), findsOneWidget);
    Get.reset();
  });

  testWidgets('a service card opens its service details', (tester) async {
    await tapCard(tester, 'service', BusinessTopItemModel(id: 5, storeId: 1, name: 'item'));
    expect(find.text('service details'), findsOneWidget);
    Get.reset();
  });

  testWidgets('a card with no store id does nothing', (tester) async {
    await tapCard(tester, 'pharmacy', BusinessTopItemModel(id: 5, name: 'item'));
    expect(find.text('item details'), findsNothing);
    Get.reset();
  });

  Future<void> tapFromProviderHome(WidgetTester tester, {bool profileLoads = true}) async {
    final BusinessTopItemModel item = BusinessTopItemModel.fromJson({
      'id': 316, 'name': 'Idli', 'image_full_url': null, 'order_count': 19, 'avg_rating': 3.8, 'rating_count': 4,
      'store': {'id': 46, 'name': 'Hungry Puppets'},
    });
    Get.put<AuthController>(_FakeAuth(null, ''));
    Get.put<ProfileController>(_FakeProfile(loads: profileLoads));
    Get.put<ProviderMyStoresController>(_FakeStores());
    await tester.pumpWidget(GetMaterialApp(
      getPages: [GetPage(name: RouteHelper.itemDetails, page: () => Text('details ${Get.parameters['id']}'))],
      home: Scaffold(body: SingleChildScrollView(child: BusinessTopItemsWidget(title: 'title', items: [item]))),
    ));
    await tester.tap(find.text('Idli'));
    await tester.pumpAndSettle();
  }

  testWidgets('from the provider home, a card opens its store and then its item', (tester) async {
    await tapFromProviderHome(tester);
    expect(Get.find<AuthController>().selectedStoreId, 46);
    expect(find.text('details 316'), findsOneWidget);
    Get.reset();
  });

  testWidgets('a store profile that fails to load opens no details', (tester) async {
    await tapFromProviderHome(tester, profileLoads: false);
    expect(find.textContaining('details'), findsNothing);
    Get.reset();
  });

  test('the store id is read from the nested store', () {
    expect(BusinessTopItemModel.fromJson({'id': 316, 'store': {'id': 46, 'name': 'Hungry Puppets'}}).storeId, 46);
    expect(BusinessTopItemModel.fromJson({'id': 5}).storeId, isNull);
  });

  testWidgets('an empty list hides the section', (tester) async {
    await pump(tester, []);
    expect(find.text('title'), findsNothing);
  });

  testWidgets('the image fills the card width', (tester) async {
    await pump(tester, [BusinessTopItemModel(name: 'item', orderCount: 1)]);
    final double cardWidth = tester.getSize(find.byType(GridView)).width / 2;
    expect(tester.getSize(find.byType(CustomImageWidget)).width, closeTo(cardWidth, Dimensions.paddingSizeSmall));
  });

  testWidgets('shows at most four items with the right badge', (tester) async {
    final items = List.generate(10, (i) => BusinessTopItemModel(name: 'item $i', orderCount: 236, avgRating: 4.7));
    await pump(tester, items);
    expect(find.text('236 sold'), findsNWidgets(4));

    await pump(tester, items, showRating: true);
    expect(find.text('4.7'), findsNWidgets(4));
  });
}
