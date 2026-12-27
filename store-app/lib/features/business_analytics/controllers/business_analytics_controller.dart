import 'package:get/get.dart';
import 'package:sixam_mart_store/features/business_analytics/domain/models/business_analytics_model.dart';
import 'package:sixam_mart_store/features/business_analytics/domain/models/business_overview_model.dart';
import 'package:sixam_mart_store/features/business_analytics/domain/services/business_analytics_service_interface.dart';
import 'package:sixam_mart_store/util/app_constants.dart';

class BusinessAnalyticsController extends GetxController implements GetxService {
  final BusinessAnalyticsServiceInterface businessAnalyticsServiceInterface;
  BusinessAnalyticsController({required this.businessAnalyticsServiceInterface});

  /// The `period` values `GET business/analytics` accepts; `overall` is the design's default.
  static const List<String> periods = ['overall', 'today', 'this_week', 'this_month', 'this_year'];

  BusinessAnalyticsModel? _businessAnalytics;
  BusinessAnalyticsModel? get businessAnalytics => _businessAnalytics;

  /// Drops what was loaded for the other level, so the next screen shows its shimmer instead of
  /// another store's (or the business's) numbers. No notify: the route is being replaced anyway.
  void clearBusinessAnalytics() {
    _businessAnalytics = null;
    _earningChart = null;
    _topSellingItems = null;
    _topRatedItems = null;
  }

  String _period = periods.first;
  String get period => _period;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  Future<void> getBusinessAnalytics({String? period}) async {
    _period = period ?? _period;
    _isLoading = true;
    update();
    BusinessAnalyticsModel? businessAnalytics = await businessAnalyticsServiceInterface.getBusinessAnalytics(_period);
    if(businessAnalytics != null) {
      _businessAnalytics = businessAnalytics;
    }
    _isLoading = false;
    update();
  }

  BusinessEarningChartModel? _earningChart;
  BusinessEarningChartModel? get earningChart => _earningChart;

  String _chartPeriod = periods.first;
  String get chartPeriod => _chartPeriod;

  List<BusinessTopItemModel>? _topSellingItems;
  List<BusinessTopItemModel>? get topSellingItems => _topSellingItems;

  List<BusinessTopItemModel>? _topRatedItems;
  List<BusinessTopItemModel>? get topRatedItems => _topRatedItems;

  Future<void> getEarningChart({String? period}) async {
    _chartPeriod = period ?? _chartPeriod;
    final String requestedPeriod = _chartPeriod;
    update();
    BusinessEarningChartModel? earningChart = await businessAnalyticsServiceInterface.getEarningChart(requestedPeriod);
    // A slower reply for a period the user has already left must not overwrite the current one.
    if(requestedPeriod != _chartPeriod) {
      return;
    }
    // Nothing to show after a first failure: an empty chart hides the section instead of shimmering forever.
    _earningChart = earningChart ?? _earningChart ?? BusinessEarningChartModel();
    update();
  }

  Future<void> getTopItems() async {
    final List<List<BusinessTopItemModel>?> items = await Future.wait([
      businessAnalyticsServiceInterface.getTopItems(AppConstants.businessTopSellingItemsUri),
      businessAnalyticsServiceInterface.getTopItems(AppConstants.businessTopRatedItemsUri),
    ]);
    _topSellingItems = items[0] ?? _topSellingItems ?? [];
    _topRatedItems = items[1] ?? _topRatedItems ?? [];
    update();
  }

}
