import 'package:sixam_mart_store/common/models/response_model.dart';
import 'package:sixam_mart_store/features/prescription_request/domain/models/prescription_medicine_model.dart';
import 'package:sixam_mart_store/features/prescription_request/domain/models/prescription_request_model.dart';
import 'package:sixam_mart_store/features/prescription_request/domain/repositories/prescription_request_repository_interface.dart';
import 'package:sixam_mart_store/features/prescription_request/domain/services/prescription_request_service_interface.dart';

class PrescriptionRequestService implements PrescriptionRequestServiceInterface {
  final PrescriptionRequestRepositoryInterface prescriptionRequestRepositoryInterface;
  PrescriptionRequestService({required this.prescriptionRequestRepositoryInterface});

  @override
  Future<({List<PrescriptionRequestModel> requests, int? totalSize})?> getRequestList({required int offset, int limit = 10}) async {
    return await prescriptionRequestRepositoryInterface.getRequestList(offset: offset, limit: limit);
  }

  @override
  Future<({PrescriptionRequestModel? request, bool isNotFound})> getRequestDetails(int id) async {
    return await prescriptionRequestRepositoryInterface.getRequestDetails(id);
  }

  @override
  Future<({List<PrescriptionMedicineModel> alternatives, List<PrescriptionMedicineModel> others})?> getMedicines(int id, {String search = '', int? forItemId}) async {
    return await prescriptionRequestRepositoryInterface.getMedicines(id, search: search, forItemId: forItemId);
  }

  @override
  Future<ResponseModel> submitOffer(int id, List<PrescriptionOfferLine> available, List<PrescriptionUnavailableLine> unavailable) async {
    return await prescriptionRequestRepositoryInterface.submitOffer(id, {
      'available': available.map((line) => line.toJson()).toList(),
      'unavailable': unavailable.map((line) => line.toJson()).toList(),
    });
  }
}
