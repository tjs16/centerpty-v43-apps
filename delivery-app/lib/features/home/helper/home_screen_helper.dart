
import 'package:get/get.dart';
import 'package:sixam_mart_delivery/features/ride_module/ride_order/controllers/ride_controller.dart';
import 'package:sixam_mart_delivery/features/ride_module/ride_order/domain/models/trip_details_model.dart';
import 'package:sixam_mart_delivery/helper/active_ride_registry.dart';
import 'package:sixam_mart_delivery/helper/pusher_helper.dart';

class HomeScreenHelper {




  void pendingListPusherImplementation(){
    _retainLiveTripChannels();
  }


  void ongoingLastRidePusherImplementation(){
    _retainLiveTripChannels();
  }

  /// Drops the channels of every trip that is no longer pending or ongoing.
  ///
  /// Every ongoing trip is kept whatever its status, since one still awaiting payment listens for it,
  /// and so is the ride on screen and the one the trackers are on, which a list can lag behind.
  void _retainLiveTripChannels(){
    final RideController rideController = Get.find<RideController>();
    final List<RideDetails>? pending = rideController.pendingRideRequestModel?.data;
    final List<RideDetails>? ongoing = rideController.ongoingRide;
    // Each list only answers for itself, so nothing is dropped until both have been read — and the
    // pending one by a read that succeeded: a failed one empties it, which says nothing about the
    // requests still on the driver's screen.
    if(pending == null || ongoing == null || !rideController.pendingListFresh) return;

    final ActiveRideRegistry registry = ActiveRideRegistry.instance;
    PusherHelper.retainTripChannels(<String?>[
      ...pending.map((RideDetails ride) => ride.id),
      ...ongoing.map((RideDetails ride) => ride.id),
      rideController.tripDetail?.id,
      rideController.sharedRideOffer?.id,
      ...rideController.subscribableLegIds,
      ...registry.legs.map((leg) => leg.id),
    ].whereType<String>());
  }
}
