abstract class BogoOfferServiceInterface {
  Future<dynamic> getBogoOfferList(String offset, {String? search, String? type});
  Future<dynamic> getBogoOfferDetails(int offerId, {bool silent = false});
  Future<dynamic> joinBogoOffer(int offerId, List<Map<String, dynamic>> buyItems, List<Map<String, dynamic>> getItems);
  Future<dynamic> resubmitBogoOffer(int offerId, List<Map<String, dynamic>> buyItems, List<Map<String, dynamic>> getItems);
  Future<dynamic> leaveBogoOffer(int offerId);
  Future<dynamic> respondToBogoOffer(int offerId, {required String status, String? rejectionReason});
  Future<dynamic> getBogoOfferItems({String? search});
}
