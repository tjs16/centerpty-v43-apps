import 'package:sixam_mart_store/api/api_checker.dart';
import 'package:sixam_mart_store/api/api_client.dart';
import 'package:sixam_mart_store/api/api_response.dart';
import 'package:sixam_mart_store/common/models/response_model.dart';
import 'package:sixam_mart_store/features/prescription_request/domain/models/prescription_medicine_model.dart';
import 'package:sixam_mart_store/features/prescription_request/domain/models/prescription_request_model.dart';
import 'package:sixam_mart_store/features/prescription_request/domain/repositories/prescription_request_repository_interface.dart';
import 'package:sixam_mart_store/helper/data_parser_helper.dart';
import 'package:sixam_mart_store/util/app_constants.dart';
import 'package:get/get.dart';

class PrescriptionRequestRepository implements PrescriptionRequestRepositoryInterface {
  final ApiClient apiClient;
  PrescriptionRequestRepository({required this.apiClient});

  @override
  Future<({List<PrescriptionRequestModel> requests, int? totalSize})?> getRequestList({required int offset, int limit = 10}) async {
    Response response = await apiClient.getData('${AppConstants.prescriptionRequestUri}?limit=$limit&offset=$offset');
    if(response.statusCode == 200) {
      final List<PrescriptionRequestModel> requests = response.dataList.whereType<Map>()
          .map((request) => PrescriptionRequestModel.fromJson(Map<String, dynamic>.from(request))).toList();
      final int? totalSize = response.pagination?.total ?? DataParserHelper.parseInt(response.contentMap['total_size'], keepDefaultZero: false);
      return (requests: requests, totalSize: totalSize);
    }
    return null;
  }

  @override
  Future<({PrescriptionRequestModel? request, bool isNotFound})> getRequestDetails(int id) async {
    Response response = await apiClient.getData('${AppConstants.prescriptionRequestUri}/$id', handleError: false);
    if(response.statusCode == 200) {
      return (request: PrescriptionRequestModel.fromJson(response.contentMap), isNotFound: false);
    }
    if(response.statusCode == 404) {
      return (request: null, isNotFound: true);
    }
    ApiChecker.checkApi(response);
    return (request: null, isNotFound: false);
  }

  @override
  Future<({List<PrescriptionMedicineModel> alternatives, List<PrescriptionMedicineModel> others})?> getMedicines(int id, {String search = '', int? forItemId}) async {
    Response response = await apiClient.getData('${AppConstants.prescriptionRequestUri}/$id/medicines?search=${Uri.encodeQueryComponent(search)}'
        '${forItemId != null ? '&for_item_id=$forItemId' : ''}');
    if(response.statusCode == 200) {
      return (alternatives: _parseMedicines(response.contentMap['alternatives']), others: _parseMedicines(response.contentMap['others']));
    }
    return null;
  }

  List<PrescriptionMedicineModel> _parseMedicines(dynamic medicines) {
    return medicines is List ? medicines.whereType<Map>()
        .map((medicine) => PrescriptionMedicineModel.fromJson(Map<String, dynamic>.from(medicine))).toList() : [];
  }

  @override
  Future<ResponseModel> submitOffer(int id, Map<String, dynamic> body) async {
    Response response = await apiClient.postData('${AppConstants.prescriptionRequestUri}/$id/offer', body, handleError: false);
    if(response.statusCode == 200) {
      return ResponseModel(true, response.successMessage);
    }
    return ResponseModel(false, response.statusText);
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
