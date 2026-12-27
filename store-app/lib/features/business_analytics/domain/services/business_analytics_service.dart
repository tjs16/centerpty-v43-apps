import 'package:sixam_mart_store/features/business_analytics/domain/models/business_analytics_model.dart';
import 'package:sixam_mart_store/features/business_analytics/domain/models/business_overview_model.dart';
import 'package:sixam_mart_store/features/business_analytics/domain/repositories/business_analytics_repository_interface.dart';
import 'package:sixam_mart_store/features/business_analytics/domain/services/business_analytics_service_interface.dart';

class BusinessAnalyticsService implements BusinessAnalyticsServiceInterface {
  final BusinessAnalyticsRepositoryInterface businessAnalyticsRepositoryInterface;
  BusinessAnalyticsService({required this.businessAnalyticsRepositoryInterface});

  @override
  Future<BusinessAnalyticsModel?> getBusinessAnalytics(String period) async {
    return await businessAnalyticsRepositoryInterface.getBusinessAnalytics(period);
  }

  @override
  Future<BusinessEarningChartModel?> getEarningChart(String period) async {
    return await businessAnalyticsRepositoryInterface.getEarningChart(period);
  }

  @override
  Future<List<BusinessTopItemModel>?> getTopItems(String uri) async {
    return await businessAnalyticsRepositoryInterface.getTopItems(uri);
  }

}
