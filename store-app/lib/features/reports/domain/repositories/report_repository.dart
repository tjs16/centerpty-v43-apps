import 'package:get/get.dart';
import 'package:sixam_mart_store/api/api_client.dart';
import 'package:sixam_mart_store/features/reports/domain/models/earning_report_model.dart';
import 'package:sixam_mart_store/features/reports/domain/models/expense_model.dart';
import 'package:sixam_mart_store/features/reports/domain/models/report_tab_model.dart';
import 'package:sixam_mart_store/features/reports/domain/models/tax_report_model.dart';
import 'package:sixam_mart_store/features/reports/domain/repositories/report_repository_interface.dart';
import 'package:sixam_mart_store/features/reports/helper/report_scope_helper.dart';
import 'package:sixam_mart_store/util/app_constants.dart';
import 'package:sixam_mart_store/api/api_response.dart';

class ReportRepository implements ReportRepositoryInterface {
  final ApiClient apiClient;
  ReportRepository({required this.apiClient});

  @override
  Future<ExpenseBodyModel?> getExpenseList({required int offset, required int? storeId, required String? from, required String? to,  required String? searchText}) async {
    ExpenseBodyModel? expenseModel;
    Response response = await apiClient.getData('${AppConstants.expenseListUri}?limit=10&offset=$offset&from=$from&to=$to&search=${searchText ?? ''}${storeId != null ? '&store_id=$storeId' : ''}${ReportScopeHelper.query('order')}');
    if(response.statusCode == 200){
      expenseModel = ExpenseBodyModel.fromJson(response.contentMap);
    }
    return expenseModel;
  }

  @override
  Future<TaxReportModel?> getTaxReport({required int offset, required int? storeId, required String? from, required String? to}) async {
    TaxReportModel? taxReportModel;
    Response response = await apiClient.getData('${AppConstants.getTaxReportUri}?limit=10&offset=$offset&from=$from&to=$to${storeId != null ? '&store_id=$storeId' : ''}${ReportScopeHelper.query('order')}');
    if(response.statusCode == 200){
      taxReportModel = TaxReportModel.fromJson(response.contentMap);
    }
    return taxReportModel;
  }

  @override
  Future<EarningReportModel?> getEarningReport({required int offset, required int? storeId, required String? from, required String? to, required String type}) async {
    EarningReportModel? earningReportModel;
    Response response = await apiClient.getData('${AppConstants.earningReportUri}?offset=$offset&limit=10${(from != null && to != null && from.isNotEmpty && to.isNotEmpty) ? '&filter=custom&from=$from&to=$to' : ''}&type=$type${storeId != null ? '&store_id=$storeId' : ''}${ReportScopeHelper.query('order')}');
    if(response.statusCode == 200) {
      earningReportModel = EarningReportModel.fromJson(response.contentMap);
    }
    return earningReportModel;
  }

  @override
  Future<List<ReportTabModel>?> getReportTabs() async {
    List<ReportTabModel>? tabs;
    // handleError: false so a vendor without access just gets no tabs instead of an error snackbar.
    Response response = await apiClient.getData(AppConstants.reportTabsUri, handleError: false);
    if(response.statusCode == 200 && response.contentMap['tabs'] is List) {
      tabs = (response.contentMap['tabs'] as List).whereType<Map>()
          .map((tab) => ReportTabModel.fromJson(Map<String, dynamic>.from(tab))).toList();
    }
    return tabs;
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
