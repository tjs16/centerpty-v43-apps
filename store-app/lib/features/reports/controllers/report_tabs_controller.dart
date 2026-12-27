import 'package:get/get.dart';
import 'package:sixam_mart_store/features/reports/domain/models/report_tab_model.dart';
import 'package:sixam_mart_store/features/reports/domain/services/report_service_interface.dart';

/// The business level's report tabs (`business/report-tabs`) and what the vendor picked on them.
/// A report screen reads [tabKey] and [storeId] when it loads, through `ReportScopeHelper`.
class ReportTabsController extends GetxController implements GetxService {
  final ReportServiceInterface reportServiceInterface;
  ReportTabsController({required this.reportServiceInterface});

  /// True once the first load has finished, whether or not it brought tabs.
  bool _isLoaded = false;
  bool get isLoaded => _isLoaded;

  /// Null until loaded or when the call failed; empty when the vendor has none.
  List<ReportTabModel>? _tabs;
  List<ReportTabModel>? get tabs => _tabs;

  int _tabIndex = 0;

  /// The picked store of the open tab; null means all of the tab's stores.
  int? _storeId;
  int? get storeId => _storeId;

  ReportTabModel? get selectedTab => (_tabs != null && _tabs!.isNotEmpty) ? _tabs![_tabIndex.clamp(0, _tabs!.length - 1)] : null;

  /// `order` until the tabs arrive: the report the vendor always had.
  String get tabKey => selectedTab?.key ?? 'order';

  /// One tab means there is nothing to switch between, so the tab bar stays hidden.
  bool get showTabBar => (_tabs?.length ?? 0) > 1;

  Future<void> getReportTabs() async {
    final String? previousKey = selectedTab?.key;
    final List<ReportTabModel>? loadedTabs = await reportServiceInterface.getReportTabs();
    _isLoaded = true;
    // A rental or service tab with no store has nothing to report on, so it is dropped. The order tab
    // stays even without stores: the backend shows it for a vendor who has none yet.
    final List<ReportTabModel>? tabs = loadedTabs?.where((tab) => tab.key == 'order' || tab.stores.isNotEmpty).toList();
    if(tabs != null) {
      _tabs = tabs;
      // Keep the open tab when it is still there, otherwise start on the first.
      final int index = previousKey == null ? 0 : tabs.indexWhere((tab) => tab.key == previousKey);
      _tabIndex = index < 0 ? 0 : index;
      if(selectedTab != null && !selectedTab!.stores.any((store) => store.id == _storeId)) {
        _storeId = null;
      }
    }
    update();
  }

  void selectTab(int index) {
    if(index == _tabIndex) return;
    _tabIndex = index;
    _storeId = null;
    update();
  }

  void selectStore(int? storeId) {
    _storeId = storeId;
    update();
  }

  /// Forgets the pick, so the next visit starts from the first tab and all stores.
  void reset() {
    _isLoaded = false;
    _tabs = null;
    _tabIndex = 0;
    _storeId = null;
  }
}
