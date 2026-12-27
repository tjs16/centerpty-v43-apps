import 'package:get/get.dart';
import 'package:sixam_mart_store/api/api_client.dart';
import 'package:sixam_mart_store/api/api_response.dart';
import 'package:sixam_mart_store/features/business_analytics/domain/models/business_analytics_model.dart';
import 'package:sixam_mart_store/features/business_analytics/domain/models/business_overview_model.dart';
import 'package:sixam_mart_store/features/business_analytics/domain/repositories/business_analytics_repository_interface.dart';
import 'package:sixam_mart_store/util/app_constants.dart';

class BusinessAnalyticsRepository implements BusinessAnalyticsRepositoryInterface {
  final ApiClient apiClient;
  BusinessAnalyticsRepository({required this.apiClient});

  @override
  Future<BusinessAnalyticsModel?> getBusinessAnalytics(String period) async {
    BusinessAnalyticsModel? businessAnalytics;
    Response response = await apiClient.getData('${AppConstants.businessAnalyticsUri}?period=$period');
    if(response.statusCode == 200) {
      businessAnalytics = BusinessAnalyticsModel.fromJson(response.contentMap);
    }
    return businessAnalytics;
  }

  @override
  Future<BusinessEarningChartModel?> getEarningChart(String period) async {
    // handleError off here and below: a failed section just hides, without an error toast over the home.
    BusinessEarningChartModel? earningChart;
    Response response = await apiClient.getData('${AppConstants.businessEarningChartUri}?period=$period', handleError: false);
    if(response.statusCode == 200) {
      earningChart = BusinessEarningChartModel.fromJson(response.contentMap);
    }
    return earningChart;
  }

  @override
  Future<List<BusinessTopItemModel>?> getTopItems(String uri) async {
    List<BusinessTopItemModel>? items;
    Response response = await apiClient.getData(uri, handleError: false);
    if(response.statusCode == 200) {
      items = [];
      final dynamic list = response.contentMap['items'];
      if(list is List) {
        for(final item in list) {
          items.add(BusinessTopItemModel.fromJson(item));
        }
      }
    }
    return items;
  }

  @override
  Future add(value) {
    throw UnimplementedError();
  }

  @override
  Future delete(int? id) {
    throw UnimplementedError();
  }

  @override
  Future get(int? id) {
    throw UnimplementedError();
  }

  @override
  Future getList() {
    throw UnimplementedError();
  }

  @override
  Future update(Map<String, dynamic> body) {
    throw UnimplementedError();
  }

}
