import 'package:sixam_mart_delivery/features/address/domain/models/zone_model.dart';

abstract class AddressServiceInterface {
  Future<List<ZoneModel>?> getZoneList();
}