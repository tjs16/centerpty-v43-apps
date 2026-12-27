import 'package:get/get.dart';
import 'package:sixam_mart_store/api/api_client.dart';
import 'package:sixam_mart_store/features/reports/controllers/report_tabs_controller.dart';

/// What the report calls send to say which stores a report covers.
class ReportScopeHelper {
  ReportScopeHelper._();

  /// Business level is the one with no `storeId` header: the reports cover the vendor's stores.
  static bool get isBusinessLevel => Get.find<ApiClient>().storeId == null;

  /// `&tab=<tab>[&store_id=<id>]` at business level, empty inside a store, where the store's own
  /// module decides the report and `tab` is ignored.
  static String query(String tab) {
    if(!isBusinessLevel) return '';
    final int? storeId = Get.isRegistered<ReportTabsController>() ? Get.find<ReportTabsController>().storeId : null;
    return '&tab=$tab${storeId != null ? '&store_id=$storeId' : ''}';
  }
}
