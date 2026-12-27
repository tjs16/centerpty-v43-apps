import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' show Route;
import 'package:get/get.dart';
import 'package:sixam_mart_delivery/common/widgets/custom_loader.dart';
import 'package:sixam_mart_delivery/features/delivery_module/order/screens/order_request_screen.dart';
import 'package:sixam_mart_delivery/features/ride_module/map/controllers/ride_map_controller.dart';
import 'package:sixam_mart_delivery/features/ride_module/map/screens/map_screen.dart';
import 'package:sixam_mart_delivery/features/ride_module/map/widgets/shared_ride_offer_sheet_widget.dart';
import 'package:sixam_mart_delivery/features/ride_module/ride_order/controllers/ride_controller.dart';
import 'package:sixam_mart_delivery/features/ride_module/ride_order/screens/ongoing_ride_list_screen.dart';
import 'package:sixam_mart_delivery/features/ride_module/ride_order/screens/pending_ride_list_screen.dart';
import 'package:sixam_mart_delivery/features/ride_module/safety/controllers/safety_alert_controller.dart';
import 'package:sixam_mart_delivery/helper/active_ride_registry.dart';
import 'package:sixam_mart_delivery/helper/request_alert_helper.dart';
import 'package:sixam_mart_delivery/helper/route_helper.dart';
import 'package:sixam_mart_delivery/util/app_constants.dart';
import 'package:sixam_mart_delivery/util/enums.dart';
import '../features/ride_module/ride_order/domain/models/trip_details_model.dart';
import '../features/ride_module/ride_order/screens/ride_details_screen.dart';

class RideHelper{

  /// Events this app has already acted on, by name and ride id, with the time they landed.
  static final Map<String, DateTime> _handledEvents = {};

  /// How long an event is remembered. Long enough for the slower of the two transports to arrive,
  /// short enough that a genuinely new event about the same ride is not swallowed.
  static const Duration _eventWindow = Duration(seconds: 30);

  /// Claims an event for handling, once.
  ///
  /// Every ride event reaches the app twice — over the websocket and as a push — and the app used to
  /// pick a winner by asking whether the socket was connected. That answer is a guess: the status
  /// flag says `Connected` while a subscription that was never made delivers nothing, and then
  /// neither path acts and the driver sees no request at all. So both paths act now, and this is
  /// what keeps the second one from showing a second sheet: whichever arrives first claims the
  /// event, the other is dropped.
  static bool claimEvent(String name, String? rideRequestId) {
    if(rideRequestId == null || rideRequestId.isEmpty){
      return false;
    }

    final DateTime now = DateTime.now();
    _handledEvents.removeWhere((_, DateTime at) => now.difference(at) > _eventWindow);

    final String key = '$name:$rideRequestId';
    if(_handledEvents.containsKey(key)){
      return false;
    }

    _handledEvents[key] = now;
    return true;
  }

  /// Puts a new ride request in front of the driver: the sound, the request on the map, and the
  /// accept sheet that opens with it.
  ///
  /// Shared by both transports so the driver sees the same thing whichever one delivered it.
  static Future<void> onNewRideRequest(String? rideRequestId) async {
    if(!claimEvent('new_ride_request', rideRequestId)){
      debugPrint('drop from here: ${rideRequestId} 101');
      return;
    }

    final RideController rideController = Get.find<RideController>();
    await rideController.ongoingTripList();

    /// Already carrying a ride, so the request cannot take over the screen. On the map it is a 2nd
    /// passenger for the ride in progress and opens the offer sheet; elsewhere the pending list opens.
    if((rideController.ongoingRide ?? []).isNotEmpty){
      if(Get.currentRoute == '/MapScreen'){
        rideController.getPendingRideRequestList(1, limit: 100);
        RequestAlertHelper.playOnce();
        await showSharedRideOffer(rideRequestId);
      } else if(AppConstants.appMode == AppMode.delivery){
        Get.to(() => OrderRequestScreen(onTap: (){}));
      } else {
        Get.to(() => RideRequestScreen(onTap: (){}));
      }
      return;
    }

    rideController.getPendingRideRequestList(1);
    RequestAlertHelper.playOnce();

    final Response response = await rideController.getRideDetailBeforeAccept(rideRequestId!);
    if(response.statusCode != 200){
      return;
    }

    final RiderMapController mapController = Get.find<RiderMapController>();
    mapController.getPickupToDestinationPolyline();
    mapController.setRideCurrentState(RideState.pending);
    mapController.setMarkersInitialPosition(bindLocation: true);
    rideController.updateRoute(false, notify: true);
    Get.to(() => const MapScreen());
  }

  /// The backend's `eta_seconds` for a stop, put into words.
  ///
  /// The only figure on a stop that does not arrive already worded — its distance does, and is
  /// shown as it comes. Nothing is estimated here: the seconds are the backend's, and this only
  /// decides whether to say them in seconds, minutes or hours.
  static String? stopEtaText(int? etaSeconds) {
    if(etaSeconds == null || etaSeconds < 0) return null;

    if(etaSeconds < 60) {
      return '$etaSeconds ${etaSeconds == 1 ? 'second'.tr : 'seconds'.tr}';
    }

    final int minutes = etaSeconds ~/ 60;
    if(minutes < 60) {
      return '$minutes ${minutes == 1 ? 'minute'.tr : 'minutes'.tr}';
    }

    final int hours = minutes ~/ 60;
    final int remainder = minutes % 60;
    final String hourText = '$hours ${hours == 1 ? 'hour'.tr : 'hours'.tr}';
    return remainder == 0 ? hourText
        : '$hourText $remainder ${remainder == 1 ? 'minute'.tr : 'minutes'.tr}';
  }

  static String commonRideStatus(RideDetails rideDetails){
    return rideDetails.sharedRide?.currentStatus ?? rideDetails.currentStatus ?? '';
  }

  static String rideIdsLabel(RideDetails? rideDetails){
    // A pairing shows one id, its own, not one per leg.
    final String? id = rideDetails?.id ?? rideDetails?.passengers?.firstOrNull?.rideRequestId;
    return id == null ? '' : '#$id';
  }

  static String specificRideStatus(RideDetails rideDetails, {bool isPassengerA = true}){
    if(isPassengerA){
      if((rideDetails.passengers?.length ?? 0) > 0) {
        return rideDetails.passengers?[0].currentStatus ?? '';
      }
      return '';
    }
    else{
      if((rideDetails.passengers?.length ?? 0) > 1){
        return rideDetails.passengers?[1].currentStatus ?? '';
      }
      return '';
    }
  }

  /// Whether a ride or a leg is still running — not yet completed, and not cancelled.
  static bool isLiveStatus(String status) => status == AppConstants.accepted
      || status == AppConstants.outForPickup || status == AppConstants.ongoing;

  /// Whether the point a map label marks has already been driven to.
  ///
  /// One rule for every ride: a pickup is behind the car once that passenger is aboard, a
  /// destination once their ride is over. Pass the leg's status on a shared ride and the trip's on
  /// an ordinary one — the question is the same either way.
  static bool isPointPassed(String rideStatus, {required bool isPickup}){
    if(rideStatus == AppConstants.completed || rideStatus == AppConstants.cancelled){
      return true;
    }
    return isPickup && rideStatus == AppConstants.ongoing;
  }

  static bool commonRidePaymentStatus(RideDetails rideDetails){
    // `is_shared_ride` is the type the ride was booked as, so it reads true before anyone has joined
    // and after a partner leaves. Only the legs themselves say there is more than one bill, and
    // `every` over an empty list would answer paid.
    final List<RidePassenger> passengers = rideDetails.passengers ?? [];
    if(passengers.isNotEmpty){
      return passengers.every((passenger) => passenger.paymentStatus == AppConstants.paid);
    }
    return rideDetails.paymentStatus == AppConstants.paid;
  }

  static bool commonRidePayableFareZero(RideDetails rideDetails){

    final List<RidePassenger> passengers = rideDetails.passengers ?? [];
    if(passengers.isNotEmpty){
      return passengers.every((passenger) => passenger.paidFare == 0);
    }

    return (rideDetails.paidFare == 0);
  }

  static bool specificRidePaymentStatus(RideDetails rideDetails, {bool isPassengerA = true}){
    if(isPassengerA){
      if((rideDetails.passengers?.length ?? 0) > 0) {
        return rideDetails.passengers?[0].paymentStatus == AppConstants.paid;
      }
      return false;
    }
    else{
      if((rideDetails.passengers?.length ?? 0) > 1){
        return rideDetails.passengers?[1].paymentStatus == AppConstants.paid;
      }
      return false;
    }
  }

  /// [ride] is one already taken in as `tripDetail` (an accept that answered with it), so it is not read again.
  static void navigateToNextScreen({String? id, RideDetails? ride}) async {
    RideDetails? rideDetails = ride;

    if(rideDetails == null) {
      Get.dialog(const CustomLoaderWidget());

      // Read without touching `tripDetail`: that is what the map draws, and a finished ride opened from
      // history written there stayed on the map afterwards. Only a ride still running becomes it.
      final RideController rideController = Get.find<RideController>();
      rideDetails = await rideController.fetchRideDetails(id!);
      if(rideDetails != null){
        final String status = commonRideStatus(rideDetails);
        if(status != AppConstants.completed && status != AppConstants.cancelled) {
          rideDetails = await rideController.getRideDetails(id) ?? rideDetails;
        }
      }

      if(Get.isDialogOpen!) {
        // Not Get.back: with a snackbar showing it closes that and leaves the loader.
        navigator?.pop();
      }
    }
    if(rideDetails != null){
      // On a shared ride one passenger finishing does not finish the trip, so where the driver is
      // sent — and the state the map opens in — follow the ride as a whole, never the tapped leg.
      final String rideStatus = commonRideStatus(rideDetails);

      bool isRunning = rideStatus != AppConstants.completed && rideStatus != AppConstants.cancelled;
      if(isRunning){

        /// Only a ride that is still running, and only inside this branch.
        ///
        /// Outside it this method also opens a ride that has **ended** — a payment-success
        /// notification for another trip comes through here when the ongoing list is empty, which
        /// it is whenever the live ride is merely `accepted`. Syncing there handed the trackers a
        /// finished ride, `isLive` answered false, the registry cleared itself, and the ride the
        /// driver was actually on stopped reporting and stopped metering.
        Get.find<RideController>().syncActiveRide();

        if(rideStatus == AppConstants.accepted){
          Get.find<RiderMapController>().setRideCurrentState(RideState.accepted);
        } else if(rideStatus == AppConstants.ongoing){
          Get.find<SafetyAlertController>().checkDriverNeedSafety();
          Get.find<RiderMapController>().setRideCurrentState(RideState.ongoing);
        } else {
          Get.find<RiderMapController>().setRideCurrentState(RideState.outForPickup);
        }

        Get.find<RiderMapController>().setMarkersInitialPosition();
        Get.to(() => const MapScreen(fromScreen: 'splash'));

      }else if(rideStatus == AppConstants.pending && AppConstants.appMode == AppMode.delivery){
        Get.to(() =>  OrderRequestScreen(onTap: (){}));
      }else{
        // The sheet works its own state out from the ride's alert now, so there is nothing to
        // seed here — and nothing to forget to seed on the other branches.
        final RideDetails ride = rideDetails;
        Get.to(()=> RideDetailsScreen(rideId: ride.id!, rideDetails: ride));
      }
    }
  }

  /// Closes this dialog itself. Get.back closes whatever is on top: a snackbar, or a screen a payment event opened.
  static void closeDialogRoute(Route? route) {
    if(route == null || !route.isActive) return;
    route.isCurrent ? route.navigator!.pop() : route.navigator!.removeRoute(route);
  }

  /// Puts a request to join the ride in progress in front of the driver.
  ///
  /// The offer only means anything while there is a ride to join and a seat to join it in, so a
  /// driver between rides — or already carrying two passengers — is left alone.
  static Future<void> showSharedRideOffer(String? rideRequestId) async {
    // Push and pusher can both deliver the same offer, close enough that both would open a sheet.
    if(rideRequestId == null || !claimEvent('shared_ride_offer', rideRequestId)){
      return;
    }

    final RideController rideController = Get.find<RideController>();
    final RideDetails? trip = rideController.tripDetail;

    // The server decides who gets offered what, so the ride only has to be one the driver has taken
    // on and not yet finished — and one with a seat still free.
    final String rideStatus = trip == null ? '' : commonRideStatus(trip);
    final bool isCarryingRide = rideStatus.isNotEmpty && rideStatus != AppConstants.pending
        && rideStatus != AppConstants.completed && rideStatus != AppConstants.cancelled;

    if(!isCarryingRide || ((rideController.tripDetail?.passengers?.length ?? 0) >= 2)){
      debugPrint("--------------> ${rideStatus} ${trip?.id} block from here: ${rideController.tripDetail?.passengers?.length ?? 0}");
      return;
    }

    // The same offer arrives again on a retried push, and a second sheet over the first would leave
    // the driver answering one of them into a closed screen.
    if((Get.isBottomSheetOpen ?? false) && rideController.sharedRideOffer?.id == rideRequestId){
      return;
    }

    final RideDetails? offer = await rideController.getSharedRideOffer(rideRequestId);
    if(offer?.id == null){
      return;
    }

    await Get.bottomSheet(
      SharedRideOfferSheetWidget(offer: offer!),
      isScrollControlled: true,
    );
    rideController.clearSharedRideOffer();
  }

  /// Takes a request the customer has called off back off the driver's screen.
  ///
  /// The accept/reject sheet is the shared-ride offer. A request on an ordinary ride is drawn inside
  /// the map's own sheet instead, and that one goes when the trip it is drawn from is cleared.
  ///
  /// Only for the leg the event named, and only while that is the offer on screen: the sheet is
  /// closed by popping, and popping anything else would take away whatever the driver is actually
  /// looking at.
  static void dismissRequestSheet(String? rideRequestId) {
    if(rideRequestId == null) return;

    final RideController rideController = Get.find<RideController>();
    _dropRequestOverDrivenRide(rideController, rideRequestId);
    if(rideController.sharedRideOffer?.id != rideRequestId) return;

    if(Get.isBottomSheetOpen ?? false) {
      Get.back();
    }
    rideController.clearSharedRideOffer();
  }

  /// A pending request opened over a ride still being driven, now withdrawn.
  ///
  /// That request goes when its trip is cleared, but here the trip in hand is not the tracked one,
  /// so nothing clears it and its Accept stayed live. The tracked ride is put back in its place,
  /// and a map still showing the request is left the way rejecting it from there leaves it.
  static void _dropRequestOverDrivenRide(RideController rideController, String rideRequestId) {
    final RideDetails? shown = rideController.tripDetail;
    if(shown?.id != rideRequestId || rideController.holdsTrackedJourney) return;
    if(commonRideStatus(shown!) != AppConstants.pending) return;

    rideController.refreshTrackedJourney();
    _leavePendingRequestView();
  }

  /// A map still drawing a pending request is left the way rejecting the request from there leaves
  /// it: home, where the live ride's card is, rather than the request card redrawn over that ride.
  static void _leavePendingRequestView() {
    final RiderMapController mapController = Get.find<RiderMapController>();
    if(mapController.currentRideState != RideState.pending) return;

    Get.offAllNamed(RouteHelper.getInitialRoute());
    mapController.setRideCurrentState(RideState.initial);
  }

  /// A passenger's leg ended from their side — they cancelled, they were completed, or another
  /// driver took them.
  ///
  /// On a shared ride that does not end the journey, so the ride is re-read by its pairing id rather
  /// than by the leg the event named: once a pairing breaks the server stops reporting the partner
  /// on the cancelled leg's payload, and that leg is often the one `tripDetail` is holding. What
  /// comes back decides the screen — the driver only leaves the map if nobody is left in the car.
  /// A passenger on a shared ride called it off, and the driver is carrying the other one.
  ///
  /// The id in this push names the passenger who **left**, never the one still aboard — so it can
  /// say which journey moved, but it must not be used to read that journey back. Fetching by it
  /// returns a cancelled leg, and the ride still being driven would be torn down on the strength of
  /// it.
  static Future<void> onSharedPartnerCancelled(String? rideRequestId) async {
    final RideController rideController = Get.find<RideController>();

    if(rideController.tripDetail != null) {
      // The journey is in hand. Re-read it by its pairing id and redraw without the stop that just
      // went away — the safety and check-in machinery stays up, because the ride has not ended.
      final RideDetails? trip = await rideController.refreshJourney();
      if(trip == null) return;

      // The remaining leg may be at another stage than the one that left, so the view follows it.
      if(isLiveStatus(commonRideStatus(trip))) {
        await Get.find<RiderMapController>().syncRoutesWithTripStatus();
      }
      rideController.updateRideController();

      // The partner's cancellation is their leg ending: if it owed nothing it has been split out,
      // and its bill goes over the map while the ride carries on underneath.
      showSplitLegDetails(rideRequestId);
      return;
    }

    // Nothing loaded — a tap from the tray, or a cold start. Ask what is still open rather than
    // trusting an id that points at the leg which just ended.
    await rideController.ongoingTripList();

    for(final RideDetails ride in rideController.ongoingRide ?? <RideDetails>[]) {
      if(isLiveStatus(commonRideStatus(ride)) && ride.id != null) {
        navigateToNextScreen(id: ride.id!);
        return;
      }
    }
  }

  /// [showDetailsWhenOver] sends the driver to the leg's details screen once the journey has ended —
  /// where a cancellation fee is settled. Callers that only want the map torn down pass false; a
  /// leg that has split out of a still-running journey shows its bill either way.
  ///
  /// Reported over the websocket and as a push, and claimed once between them.
  static Future<void> onPassengerLeftTrip(String? rideRequestId, {bool showDetailsWhenOver = true}) async {
    if(!claimEvent('passenger_left', rideRequestId)){
      return;
    }

    // The claim above answers for the id, so from here it is known.
    final String legId = rideRequestId!;
    final RideController rideController = Get.find<RideController>();

    // Before anything else: the driver may be looking at this very request, and a sheet left up is
    // one they can still accept.
    dismissRequestSheet(legId);

    // Nothing is loaded when the push arrives on a cold start, and then the leg named in the event
    // is the only handle there is.
    final bool holdsARide = rideController.tripDetail != null;

    // Not a leg of the ride being driven — some other trip on the driver's list moved, so refresh
    // the lists and leave the screen alone. Asked of the tracked ride, not of whatever `tripDetail`
    // was read last: a pending request opened over the live ride is not the live ride.
    if((holdsARide || ActiveRideRegistry.instance.hasLiveRide) && !rideController.ownsDrivenLeg(legId)){
      await rideController.ongoingTripList();
      await rideController.getPendingRideRequestList(1, limit: 100);
      return;
    }

    Get.find<SafetyAlertController>().cancelDriverNeedSafetyStream();

    // The ride being driven, but another one is in hand: read the tracked journey back by the
    // registry's id, since [RideController.refreshJourney] would re-read the other ride instead.
    final bool readsTrackedJourney = holdsARide && !rideController.holdsTrackedJourney;
    if(readsTrackedJourney) await rideController.refreshTrackedJourney();

    final RideDetails? trip = readsTrackedJourney
        ? rideController.tripDetail
        : holdsARide
            ? await rideController.refreshJourney()
            : await rideController.getRideDetails(legId, reload: true);

    // `refreshJourney` syncs on its own; the others are a cold start holding no ride yet, and the
    // tracked journey read back over another ride.
    if(!holdsARide || readsTrackedJourney) rideController.syncActiveRide();

    final bool stillCarrying = trip != null && isLiveStatus(commonRideStatus(trip));

    if(stillCarrying){
      if(!holdsARide){
        // Cold start with a ride still running: there is no screen to keep, so open the one this
        // ride belongs on.
        navigateToNextScreen(id: trip.id!);
        return;
      }

      // The map was drawing the other ride's request, which would now be redrawn as this one.
      if(readsTrackedJourney) _leavePendingRequestView();

      // Someone is still aboard. Keep the map and redraw it without the stop that just went away.
      await rideController.remainingDistance(trip.id!);
      Get.find<RiderMapController>().setMarkersInitialPosition();
      rideController.updateRideController();

      // The passenger who left has their own bill to show, as long as the journey has let them go.
      showSplitLegDetails(legId);
      return;
    }

    // The journey is over for everybody.
    rideController.clearTrip();
    await rideController.getPendingRideRequestList(1);
    await rideController.getLastRideDetail();
    Get.find<RiderMapController>().setRideCurrentState(RideState.initial);

    /// A request the driver never took on leaves them where they are: there is nothing to settle,
    /// and the screen they were on is still the screen they chose. The dead request itself is
    /// already gone — the sheet was dismissed above, the trip cleared and the map put back to
    /// `initial`.
    if(showDetailsWhenOver && _hasDetailsToShow(trip)) {
      Get.offAll(() => RideDetailsScreen(rideId: legId));
    }
  }

  /// Whether the ride that just ended has a details screen worth opening.
  ///
  /// The screen exists to settle what the ride left behind — a fare, or a cancellation fee — so it
  /// is opened on the ride's own state rather than on the fact that an event arrived.
  ///
  /// Null is a request the driver never took on: `details` answers 404 for it, because the server
  /// shows a trip only to the driver who has a claim on it. `pending` is the same thing seen from
  /// the other side — a request still looking for a driver. Either way the screen would open on an
  /// empty page, and the driver is sent home instead.
  static bool _hasDetailsToShow(RideDetails? trip) {
    if(trip == null) return false;

    final String status = commonRideStatus(trip);
    return status == AppConstants.completed || status == AppConstants.cancelled;
  }

  /// Re-reads the ride an event is about.
  ///
  /// By the pairing whenever the event names one of this journey's own legs: `details` by the
  /// pairing answers with the whole journey, and a leg that has been split out of it simply stops
  /// being listed — which is all the screens need to know. Reading by the leg's own id instead
  /// would put that one leg in place of the journey the driver is still driving. Only a ride this
  /// journey knows nothing about is read by its own id.
  static Future<RideDetails?> refreshRideFor(String? rideRequestId) async {
    final RideController rideController = Get.find<RideController>();

    if(rideRequestId == null || rideRequestId.isEmpty || rideController.ownsLeg(rideRequestId)){
      return rideController.refreshJourney();
    }
    return rideController.getRideDetails(rideRequestId);
  }

  /// Shows a leg's own details over the map, once the backend has split it out of the journey.
  ///
  /// A leg that owes nothing is settled and unpaired the moment it ends, so it stops being one of
  /// this journey's own — and whichever passenger that was, A or B, their bill is what the driver
  /// is looking for. The map keeps whoever is still aboard underneath, so coming back lands on the
  /// live ride rather than on a journey that has moved on.
  ///
  /// A leg that still owes money is not split by the backend: it stays a tab on the journey and is
  /// settled from there, so nothing is shown for it here.
  static void showSplitLegDetails(String? rideRequestId) {
    debugPrint("------------>> $rideRequestId");

    if(rideRequestId == null || rideRequestId.isEmpty){
      return;
    }
    debugPrint("------------>>> $rideRequestId");
    if(Get.find<RideController>().ownsLeg(rideRequestId)){
      return;
    }

    debugPrint("------------>>>> $rideRequestId");
    RideDetailsScreen page() => RideDetailsScreen(rideId: rideRequestId);

    // Replaced rather than stacked when a details screen is already open, or a back press lands on
    // a bill this event has just made stale.
    Get.currentRoute == '/RideDetailsScreen' ? Get.off(page) : Get.to(page);
  }

  /// A leg has been paid for.
  ///
  /// Reported over the websocket and as a push, and claimed once. [onRidePaymentSuccess] settles
  /// the lists and the screen — it re-reads the journey when a shared ride is still running — and
  /// then the paid leg's own bill is shown if the backend has split it out of that journey; see
  /// [showSplitLegDetails].
  static Future<void> onLegPaid(String? rideRequestId) async {
    if(!claimEvent('payment_successful', rideRequestId)){
      return;
    }

    await onRidePaymentSuccess(rideRequestId!);
    showSplitLegDetails(rideRequestId);
  }

  static Future<void> onRidePaymentSuccess(String rideId) async {
    final RideController rideController = Get.find<RideController>();
    await rideController.ongoingTripList();

    final RideDetails? trip = rideController.tripDetail;
    final bool isCurrentTrip = trip != null && (trip.id == rideId
        || (trip.passengers?.any((passenger) => passenger.rideRequestId == rideId) ?? false));

    // A shared ride settles one leg at a time, so the first payment leaves the trip running. Closing
    // the stack here would take the map away from a driver who is still carrying the other
    // passenger. Asked of the legs, not of `is_shared_ride`, which a solo ride booked as shareable
    // also reports.
    if(isCurrentTrip && !rideController.endsTheRide(rideId)){
      await rideController.refreshJourney();
      return;
    }

    // Its bill is already open (a cancel fee being collected): refresh it there rather than push a copy.
    if(isCurrentTrip && Get.currentRoute == '/RideDetailsScreen'){
      // A single ride's bill is re-read by its own id: the pairing id outlives a split, and reading
      // by it answered with the leg that split off earlier, putting the other passenger's bill here.
      trip.passengers == null ? await rideController.getRideDetails(rideId) : await rideController.refreshJourney();
      return;
    }

    if((rideController.ongoingRide ?? []).isEmpty){
      navigateToNextScreen(id: rideId);
      return;
    }
    Get.offAll(() => const OngoingRideScreen());
  }

}

// SUMMARY
// Ride-wide helpers shared by the driver screens and the push and websocket handlers: reading a
// ride's status and payment state either for the trip as a whole or for one passenger's leg, telling
// whether a map label's point has already been driven past, sending the driver to the screen a ride
// in its current state belongs on, and settling a payment-received event without disturbing a shared
// ride that is still running.

