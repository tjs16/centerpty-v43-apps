import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:sixam_mart_delivery/common/widgets/custom_button_widget.dart';
import 'package:sixam_mart_delivery/features/profile/domain/models/profile_model.dart';
import 'package:sixam_mart_delivery/features/ride_module/add_vehicle/screens/add_vehicle_screen.dart';
import 'package:sixam_mart_delivery/util/dimensions.dart';
import 'package:sixam_mart_delivery/util/images.dart';
import 'package:sixam_mart_delivery/util/styles.dart';

/// Why the driver is not getting ride requests, on the home screen.
///
/// A rider only takes rides on a vehicle that an admin has approved and left active, and every step
/// short of that is something they can do nothing about unless they are told. So each state says
/// what it is and, where there is something to do, offers it: no vehicle is a form to fill, a denied
/// one is a form to correct, and a request waiting on an admin — or a vehicle an admin has switched
/// off — is a message and no button, because there is nothing for the driver to press.
///
/// Says nothing at all for an approved, active vehicle: then the home screen has a ride to show.
class VehicleAddWidget extends StatelessWidget {
  final Vehicle? vehicle;
  const VehicleAddWidget({super.key, this.vehicle});

  /// Whether the home screen has to say something about this vehicle, rather than show the ride.
  static bool needsNotice(Vehicle? vehicle) {
    return vehicle == null
        || vehicle.vehicleRequestStatus != 'approved'
        || vehicle.isActive != 1;
  }

  @override
  Widget build(BuildContext context) {
    final Vehicle? vehicle = this.vehicle;
    if(!needsNotice(vehicle)) return const SizedBox();

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
        color: Theme.of(context).cardColor,
        boxShadow: [BoxShadow(color: Theme.of(context).disabledColor.withValues(alpha: 0.3), blurRadius: 10)],
      ),
      // Side margins to match the cards around it — the home column pads only vertically.
      margin: const EdgeInsets.only(
        bottom: Dimensions.paddingSizeLarge,
        left: Dimensions.paddingSizeDefault,
        right: Dimensions.paddingSizeDefault,
      ),
      padding: const EdgeInsets.all(Dimensions.paddingSizeLarge),
      width: double.infinity,
      child: vehicle == null ? _AddVehicle() : _VehicleNotice(vehicle: vehicle),
    );
  }
}

/// No vehicle on the account at all.
class _AddVehicle extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Column(children: [

      Text('add_vehicle_information'.tr, style: robotoBold.copyWith(fontSize: Dimensions.fontSizeLarge)),
      const SizedBox(height: Dimensions.paddingSizeSmall),

      Text('to_get_ride_request'.tr, textAlign: TextAlign.center, style: robotoRegular.copyWith(
        fontSize: Dimensions.fontSizeDefault,
        color: Theme.of(context).textTheme.bodyLarge!.color!.withValues(alpha: 0.7),
      )),
      const SizedBox(height: Dimensions.paddingSizeLarge),

      Image.asset(Images.rideImage, height: 150),
      const SizedBox(height: Dimensions.paddingSizeLarge),

      CustomButtonWidget(
        height: 40, width: 200,
        buttonText: 'add_vehicle_info'.tr,
        onPressed: () => Get.to(() => const AddVehicleScreen()),
      ),
    ]);
  }
}

/// A vehicle that is on the account but cannot be driven on yet.
class _VehicleNotice extends StatelessWidget {
  final Vehicle vehicle;
  const _VehicleNotice({required this.vehicle});

  @override
  Widget build(BuildContext context) {
    final bool isDenied = vehicle.vehicleRequestStatus == 'denied';
    final bool isPending = vehicle.vehicleRequestStatus == 'pending';

    // An approved vehicle an admin has switched off. Nothing is wrong with what the driver sent, so
    // it is not put to them as a rejection.
    final String title = isDenied ? 'vehicle_request_denied'.tr
        : isPending ? 'vehicle_approval_pending'.tr
        : 'vehicle_not_active'.tr;

    /// The admin's own words on a denied vehicle. Shown only while the request is denied: the note
    /// is kept on the record after a resend, and printing it next to a pending request would show
    /// the driver a reason that has already been answered.
    final String message = isDenied ? (vehicle.denyNote?.isNotEmpty ?? false)
            ? vehicle.denyNote! : 'after_approval_vehicle_information'.tr
        : isPending ? 'after_approval_vehicle_information'.tr
        : 'vehicle_not_active_message'.tr;

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [

      Row(children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: robotoBold.copyWith(
              fontSize: Dimensions.fontSizeLarge,
              color: isDenied ? Theme.of(context).colorScheme.error : null,
            )),
            const SizedBox(height: Dimensions.paddingSizeExtraSmall),

            Text(message, style: robotoRegular.copyWith(
              fontSize: Dimensions.fontSizeDefault,
              color: Theme.of(context).textTheme.bodyLarge!.color!.withValues(alpha: 0.7),
            )),
          ]),
        ),
        Image.asset(Images.rideImage, width: 80),
      ]),

      // Only a denied vehicle has something for the driver to do: correcting it and sending it again
      // is the same update call, and it puts the request back to pending.
      if(isDenied) ...[
        const SizedBox(height: Dimensions.paddingSizeDefault),
        CustomButtonWidget(
          height: 40,
          buttonText: 'edit_vehicle'.tr,
          onPressed: () => Get.to(() => AddVehicleScreen(vehicleInfo: vehicle)),
        ),
      ],

    ]);
  }
}

// SUMMARY
// The home screen's answer to "why am I not getting rides": no vehicle, a vehicle waiting on an
// admin, one that was turned down — with the admin's reason and a way to correct it — or one that
// has been switched off. Silent for an approved, active vehicle, which is when the home screen has
// a ride to show instead.
