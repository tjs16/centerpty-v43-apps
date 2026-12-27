import 'package:flutter_test/flutter_test.dart';
import 'package:sixam_mart_store/features/reports/controllers/report_tabs_controller.dart';
import 'package:sixam_mart_store/features/reports/domain/models/report_tab_model.dart';
import 'package:sixam_mart_store/features/reports/domain/services/report_service_interface.dart';

class _FakeReportService implements ReportServiceInterface {
  List<ReportTabModel>? tabs;
  _FakeReportService(this.tabs);

  @override
  Future<List<ReportTabModel>?> getReportTabs() async => tabs;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

// Shape of the example in vendor-app-report-flow.md (section 2, step 1).
final Map<String, dynamic> _json = {
  'tabs': [
    {'key': 'order', 'label': 'Order modules', 'stores': [{'id': 46, 'name': 'Hungry Puppets'}, {'id': 47, 'name': 'Pizza Hub'}]},
    {'key': 'rental', 'label': 'Rental module', 'stores': [{'id': 115, 'name': 'City Cars'}]},
    {'key': 'service', 'label': 'Service module', 'stores': [{'id': 201, 'name': 'Fix It'}]},
  ],
};

List<ReportTabModel> _tabs() => (_json['tabs'] as List).map((tab) => ReportTabModel.fromJson(tab as Map<String, dynamic>)).toList();

void main() {
  test('a tab and its stores are parsed', () {
    final tabs = _tabs();
    expect(tabs.map((tab) => tab.key), ['order', 'rental', 'service']);
    expect(tabs.first.label, 'Order modules');
    expect(tabs.first.stores.map((store) => store.id), [46, 47]);
    expect(tabs[1].stores.single.name, 'City Cars');
  });

  test('a tab with no stores key parses to an empty list', () {
    expect(ReportTabModel.fromJson({'key': 'order', 'label': 'Order modules'}).stores, isEmpty);
  });

  test('before the tabs load, the order report is the default and no tab bar shows', () {
    final controller = ReportTabsController(reportServiceInterface: _FakeReportService(null));
    expect(controller.isLoaded, isFalse);
    expect(controller.tabKey, 'order');
    expect(controller.showTabBar, isFalse);
  });

  test('a failed load still ends loading and keeps the order report', () async {
    final controller = ReportTabsController(reportServiceInterface: _FakeReportService(null));
    await controller.getReportTabs();
    expect(controller.isLoaded, isTrue);
    expect(controller.tabKey, 'order');
  });

  test('three tabs show the bar; picking a tab clears the store pick', () async {
    final controller = ReportTabsController(reportServiceInterface: _FakeReportService(_tabs()));
    await controller.getReportTabs();
    expect(controller.showTabBar, isTrue);
    controller.selectStore(47);
    expect(controller.storeId, 47);
    controller.selectTab(1);
    expect(controller.tabKey, 'rental');
    expect(controller.storeId, isNull);
  });

  test('a rental or service tab with no stores is dropped, the order tab stays', () async {
    final tabs = [
      ReportTabModel(key: 'order', label: 'Order modules', stores: []),
      ReportTabModel(key: 'rental', label: 'Rental module', stores: []),
      ReportTabModel(key: 'service', label: 'Service module', stores: [ReportTabStore(id: 201, name: 'Fix It')]),
    ];
    final controller = ReportTabsController(reportServiceInterface: _FakeReportService(tabs));
    await controller.getReportTabs();
    expect(controller.tabs!.map((tab) => tab.key), ['order', 'service']);
    expect(controller.showTabBar, isTrue);
  });

  test('a single tab hides the tab bar', () async {
    final controller = ReportTabsController(reportServiceInterface: _FakeReportService([_tabs().first]));
    await controller.getReportTabs();
    expect(controller.showTabBar, isFalse);
    expect(controller.tabKey, 'order');
  });

  test('reloading drops a tab the vendor no longer has and a store that left the tab', () async {
    final service = _FakeReportService(_tabs());
    final controller = ReportTabsController(reportServiceInterface: service);
    await controller.getReportTabs();
    controller.selectTab(2);
    service.tabs = [_tabs().first, _tabs()[1]];
    await controller.getReportTabs();
    expect(controller.tabKey, 'order');
    expect(controller.storeId, isNull);
  });

  test('reset forgets the pick and the loaded state', () async {
    final controller = ReportTabsController(reportServiceInterface: _FakeReportService(_tabs()));
    await controller.getReportTabs();
    controller.selectTab(1);
    controller.selectStore(115);
    controller.reset();
    expect(controller.isLoaded, isFalse);
    expect(controller.tabs, isNull);
    expect(controller.storeId, isNull);
    expect(controller.tabKey, 'order');
  });
}
