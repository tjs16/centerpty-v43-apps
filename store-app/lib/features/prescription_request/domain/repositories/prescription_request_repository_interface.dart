import 'package:sixam_mart_store/interface/repository_interface.dart';

abstract class PrescriptionRequestRepositoryInterface implements RepositoryInterface {
  Future<dynamic> getRequestList({required int offset, int limit});
  Future<dynamic> getRequestDetails(int id);
  Future<dynamic> getMedicines(int id, {String search, int? forItemId});
  Future<dynamic> submitOffer(int id, Map<String, dynamic> body);
}
