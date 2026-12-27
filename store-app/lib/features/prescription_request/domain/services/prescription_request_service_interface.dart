import 'package:sixam_mart_store/common/models/response_model.dart';
import 'package:sixam_mart_store/features/prescription_request/domain/models/prescription_medicine_model.dart';
import 'package:sixam_mart_store/features/prescription_request/domain/models/prescription_request_model.dart';

abstract class PrescriptionRequestServiceInterface {
  Future<({List<PrescriptionRequestModel> requests, int? totalSize})?> getRequestList({required int offset, int limit = 10});
  Future<({PrescriptionRequestModel? request, bool isNotFound})> getRequestDetails(int id);
  Future<({List<PrescriptionMedicineModel> alternatives, List<PrescriptionMedicineModel> others})?> getMedicines(int id, {String search = '', int? forItemId});
  Future<ResponseModel> submitOffer(int id, List<PrescriptionOfferLine> available, List<PrescriptionUnavailableLine> unavailable);
}
