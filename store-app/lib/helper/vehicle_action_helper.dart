import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:sixam_mart_store/common/widgets/custom_snackbar_widget.dart';
import 'package:sixam_mart_store/features/rental_module/profile/domain/models/taxi_profile_model.dart';

class VehicleActionHelper {

  /// A rental store can only add vehicles once it has a pickup zone (set in Store Config).
  /// Runs [action] when [store] has one, otherwise tells the vendor where to set it.
  /// A [store] that is not loaded (null, e.g. one under review whose profile is refused) is not
  /// blocked, so the vendor can still prepare vehicles there.
  static void runIfPickupZoneSet(Store? store, VoidCallback action) {
    if(store?.isPickupZoneMissing ?? false) {
      showCustomSnackBar('set_pickup_location_before_adding_vehicle'.tr);
    } else {
      action();
    }
  }
}
