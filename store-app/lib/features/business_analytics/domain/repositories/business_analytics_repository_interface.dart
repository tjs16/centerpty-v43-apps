import 'package:sixam_mart_store/features/business_analytics/domain/models/business_analytics_model.dart';
import 'package:sixam_mart_store/features/business_analytics/domain/models/business_overview_model.dart';
import 'package:sixam_mart_store/interface/repository_interface.dart';

abstract class BusinessAnalyticsRepositoryInterface implements RepositoryInterface {
  Future<BusinessAnalyticsModel?> getBusinessAnalytics(String period);
  Future<BusinessEarningChartModel?> getEarningChart(String period);
  Future<List<BusinessTopItemModel>?> getTopItems(String uri);
}
