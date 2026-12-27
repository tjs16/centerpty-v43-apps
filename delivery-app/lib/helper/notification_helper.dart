import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_foreground_task/flutter_foreground_task.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sixam_mart_delivery/common/widgets/level_congratulations_dialog_widget.dart';
import 'package:sixam_mart_delivery/features/auth/controllers/auth_controller.dart';
import 'package:sixam_mart_delivery/features/chat/controllers/chat_controller.dart';
import 'package:sixam_mart_delivery/features/dashboard/screens/dashboard_screen.dart';
import 'package:sixam_mart_delivery/features/delivery_module/order/controllers/order_controller.dart';
import 'package:sixam_mart_delivery/features/delivery_module/order/screens/order_screen.dart';
import 'package:sixam_mart_delivery/features/my_account/screens/my_account_screen.dart';
import 'package:sixam_mart_delivery/features/notification/controllers/notification_controller.dart';
import 'package:sixam_mart_delivery/features/notification/domain/models/notification_body_model.dart';
import 'package:sixam_mart_delivery/features/profile/controllers/profile_controller.dart';
import 'package:sixam_mart_delivery/features/ride_module/add_vehicle/screens/vehicle_details_screen.dart';
import 'package:sixam_mart_delivery/features/ride_module/map/controllers/ride_map_controller.dart';
import 'package:sixam_mart_delivery/features/ride_module/map/screens/map_screen.dart';
import 'package:sixam_mart_delivery/features/ride_module/review/screens/review_screen.dart';
import 'package:sixam_mart_delivery/features/ride_module/ride_order/controllers/ride_controller.dart';
import 'package:sixam_mart_delivery/features/ride_module/ride_order/domain/models/trip_details_model.dart';
import 'package:sixam_mart_delivery/features/ride_module/ride_order/screens/pending_ride_list_screen.dart';
import 'package:sixam_mart_delivery/features/ride_module/ride_order/screens/ride_details_screen.dart';
import 'package:sixam_mart_delivery/features/ride_module/safety/controllers/safety_alert_controller.dart';
import 'package:sixam_mart_delivery/features/splash/controllers/splash_controller.dart';
import 'package:sixam_mart_delivery/helper/active_ride_registry.dart';
import 'package:sixam_mart_delivery/helper/custom_print_helper.dart';
import 'package:sixam_mart_delivery/helper/pusher_helper.dart';
import 'package:sixam_mart_delivery/helper/ride_background_location_service.dart';
import 'package:sixam_mart_delivery/helper/ride_helper.dart';
import 'package:sixam_mart_delivery/helper/route_helper.dart';
import 'package:sixam_mart_delivery/util/app_constants.dart';
import 'package:sixam_mart_delivery/util/enums.dart';

class NotificationHelper {

  static Future<void> initialize(FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin) async {
    var androidInitialize = const AndroidInitializationSettings('notification_icon');
    var iOSInitialize = const DarwinInitializationSettings();
    var initializationSettings = InitializationSettings(android: androidInitialize, iOS: iOSInitialize);
    flutterLocalNotificationsPlugin.resolvePlatformSpecificImplementation < AndroidFlutterLocalNotificationsPlugin>()!.requestNotificationsPermission();
    flutterLocalNotificationsPlugin.initialize(settings: initializationSettings, onDidReceiveNotificationResponse: (load) async{
      try{
        if(load.payload!.isNotEmpty){
          NotificationBodyModel payload = NotificationBodyModel.fromJson(jsonDecode(load.payload!));
          if (kDebugMode) {
            debugPrint('Payload data -----> ${payload.toJson().toString()}');
          }
          if(payload.notificationType ==  NotificationType.ride_request) {
            notificationToRoute(payload);
            return;
          }

          final Map<NotificationType, Function> notificationActions = {
            NotificationType.order: () => Get.toNamed(RouteHelper.getOrderDetailsRoute(payload.orderId, fromNotification: true)),
            NotificationType.order_request: () => Get.toNamed(RouteHelper.getMainRoute('order-request')),
            NotificationType.block: () => Get.offAllNamed(RouteHelper.getSignInRoute()),
            NotificationType.unblock: () => Get.offAllNamed(RouteHelper.getSignInRoute()),
            NotificationType.otp: () => null,
            NotificationType.unassign: () => Get.to(const DashboardScreen(pageIndex: 1)),
            NotificationType.message: () => Get.toNamed(RouteHelper.getChatRoute(notificationBody: payload, conversationId: payload.conversationId, fromNotification: true)),
            NotificationType.withdraw: () => Get.toNamed(RouteHelper.getMyAccountRoute()),
            NotificationType.general: () => Get.toNamed(RouteHelper.getNotificationRoute(fromNotification: true)),
          };

          notificationActions[payload.notificationType]?.call();
        }
      }catch(_){}
      return;
    });

    FirebaseMessaging.onMessage.listen(handleForegroundMessage);

    FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
      if (kDebugMode) {
        debugPrint("onOpenApp message type:${message.data['type']}");
      }
      try{
        if(message.data.isNotEmpty){
          NotificationBodyModel notificationBody = convertNotification(message.data)!;
          if (message.data['type'] == 'ride_request') {
            notificationToRoute(notificationBody, fromSplash: true);
            return;
          }

          final Map<NotificationType, Function> notificationActions = {
            NotificationType.order: () => Get.toNamed(RouteHelper.getOrderDetailsRoute(int.parse(message.data['order_id']), fromNotification: true)),
            NotificationType.order_request: () {
              if(isDeliveryManActive()){
                return Get.toNamed(RouteHelper.getMainRoute('order-request'));
              }
            },
            NotificationType.block: () => Get.offAllNamed(RouteHelper.getSignInRoute()),
            NotificationType.unblock: () => Get.offAllNamed(RouteHelper.getSignInRoute()),
            NotificationType.otp: () => null,
            NotificationType.unassign: () => Get.to(const DashboardScreen(pageIndex: 1)),
            NotificationType.message: () => Get.toNamed(RouteHelper.getChatRoute(notificationBody: notificationBody, conversationId: notificationBody.conversationId, fromNotification: true)),
            NotificationType.withdraw: () => Get.toNamed(RouteHelper.getMyAccountRoute()),
            NotificationType.general: () => Get.toNamed(RouteHelper.getNotificationRoute(fromNotification: true)),
            NotificationType.ride_request: () => Get.to(()=> RideDetailsScreen(rideId: notificationBody.rideRequestId ?? "")),
          };

          notificationActions[notificationBody.notificationType]?.call();
        }
      }catch (_) {}
    });
  }


  /// Both transports land here: a Firebase data message, and the same payload from the
  /// delivery man's socket channel. The server sends each notification over one of them only,
  /// so the `notification_id` check drops the rare copy that arrives on both.
  static Future<void> handleForegroundMessage(RemoteMessage message) async {
    final String transport = '${message.data['transport'] ?? (message.messageId != null ? 'firebase' : 'reverb')}';
    // Two identical chat messages are two notifications, so chat is never deduplicated.
    final bool isFirstDelivery = message.data['type'] == 'message' || _isFirstDelivery(message.data['notification_id']?.toString());
    customPrint('====> Notification via $transport'
        ' | type: ${message.data['type']} | action: ${message.data['action']} | order: ${message.data['order_id']} | id: ${message.data['notification_id']}'
        '${isFirstDelivery ? '' : ' | duplicate, dropped'}');
    if(!isFirstDelivery) {
      return;
    }
    _foregroundMessageController.add(message);
    final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin = FlutterLocalNotificationsPlugin();

    if (kDebugMode) {
      debugPrint("onMessage message type:${message.data['type']}");
      debugPrint("onMessage message:${message.data}");
    }

    if(message.data['type'] == 'maintenance'){
      Get.find<SplashController>().getConfigData();
    }
    if(message.data['type'] == 'message' && Get.currentRoute.startsWith(RouteHelper.chatScreen)){
      if(Get.find<AuthController>().isLoggedIn()) {
        final ChatController chatController = Get.find<ChatController>();
        final Object? conversationId = message.data['conversation_id'];
        final bool isOpenChat = chatController.messageModel?.conversation?.id.toString() == conversationId.toString();
        // While a channel is live its frames bring the change, so the API is only asked when it is not.
        if(!PusherHelper.isChatListLive) {
          chatController.getConversationList(1);
        }
        if(!isOpenChat) {
          customPrint('====> Chat banner via $transport | conversation: $conversationId | another chat, showing banner');
          NotificationHelper.showNotification(message, flutterLocalNotificationsPlugin);
        }else if(PusherHelper.isConversationLive(conversationId)) {
          customPrint('====> Chat banner via $transport | conversation: $conversationId | open chat is live, message.sent adds the message');
        }else {
          customPrint('====> Chat banner via $transport | conversation: $conversationId | open chat not on the socket, reloading it from the API');
          chatController.getMessages(
            1, NotificationBodyModel(
            notificationType: NotificationType.message,
            customerId: message.data['sender_type'] == AppConstants.user ? 0 : null,
            vendorId: message.data['sender_type'] == AppConstants.vendor ? 0 : null,
            adminId: message.data['sender_type'] == AppConstants.admin ? 0 : null,
          ),
            null, int.parse(conversationId.toString()),
          );
        }
      }
    }else if(message.data['type'] == 'maintenance'){
    }else if(message.data['type'] == 'message' && Get.currentRoute.startsWith(RouteHelper.conversationListScreen)) {
      if(PusherHelper.isChatListLive) {
        // The row already moves to the top with its badge from chat-list.updated.
        customPrint('====> Chat banner via $transport | conversation: ${message.data['conversation_id']} | inbox is live, chat-list.updated updates the row');
      }else {
        customPrint('====> Chat banner via $transport | conversation: ${message.data['conversation_id']} | inbox not on the socket, reloading it from the API');
        if(Get.find<AuthController>().isLoggedIn()) {
          Get.find<ChatController>().getConversationList(1);
        }
        NotificationHelper.showNotification(message, flutterLocalNotificationsPlugin);
      }
    }else if(message.data['type'] == 'otp'){
      NotificationHelper.showNotification(message, flutterLocalNotificationsPlugin);
    }else if(message.data['type'] == 'deliveryman_referral'){
      NotificationHelper.showNotification(message, flutterLocalNotificationsPlugin);
    }else {
      String? type = message.data['type'];

      if(message.data['type'] == 'message' && Get.currentRoute.startsWith('/MapScreen')) {
        Get.find<RideController>().setRideGetMessage(true);
      }

        if (type != 'assign' && type != 'new_order' && type != 'order_request') {
          NotificationHelper.showNotification(message, flutterLocalNotificationsPlugin);

          /// A ride push has nothing to say about the delivery module's orders. Refreshing them on
          /// every one of them is four calls that can only come back unchanged — and it is what a
          /// ride event used to do instead of touching the ride, when no handler claimed it below.
          if (type != 'ride_request') {
            Get.find<OrderController>().getRunningOrders(1, status: 'all');
            Get.find<OrderController>().getOrderCount(Get.find<OrderController>().orderType);
            Get.find<OrderController>().getLatestOrders();
            Get.find<NotificationController>().getNotificationList();
          }
        }
      }

    if (message.data['action'] == "driver_new_ride_request") {

      debugPrint("Connected =====> Connection get from Notification/ Current Pusher Status=====> ${Get.find<SplashController>().pusherConnectionStatus}");

      RideHelper.onNewRideRequest(message.data['ride_request_id']?.toString());

      }
      else if (message.data['action'] == "driver_new_shared_ride_request") {

        RideHelper.showSharedRideOffer(message.data['ride_request_id']?.toString());

      }
      else if (message.data['action'] == "driver_shared_ride_partner_cancelled") {
        // One passenger left the car. The journey carries on for whoever is still aboard, so the
        // ride is re-read and the stop that just went away comes off the route and the map.
        RideHelper.onSharedPartnerCancelled(message.data['ride_request_id']?.toString());

      }
      else if (message.data['action'] == "driver_trip_request_canceled") {

      _whenRideWithdrawn(message.data['ride_request_id']?.toString(), whenNothingHeld: () {
        Get.find<RideController>().getPendingRideRequestList(1);
        Get.find<RiderMapController>().setRideCurrentState(RideState.initial);
      });

    }
    else if (message.data['action'] == "trip_completed") {
      _whenRideComplete(message);

    }
    else if (message.data['action'] == "driver_bid_accepted") {
      ///Bid Ride Accepted in this case....
      _whenCustomerBidAccept(message);

      }
      else if (message.data['action'] == "coupon_removed" || message.data['action'] == "coupon_applied") {
        // A coupon change is a bill event, not a ride event: re-read the figures and leave the live
        // map alone. The fare call that used to stand here also reset the map, which took the route
        // and the pins away from a driver still carrying the passenger.
        RideHelper.refreshRideFor(message.data['ride_request_id']?.toString());

    }
    else if ((message.data['action'] == "payment_successful" || message.data['action'] == "driver_payment_successful") && message.data['type'] == "ride_request") {
      RideHelper.onLegPaid(message.data['ride_request_id']?.toString());

    }
    else if (message.data['action'] == "driver_customer_canceled_trip") {
      debugPrint("Connected =====> Connection get from Notification/ Current Pusher Status=====> ${Get.find<SplashController>().pusherConnectionStatus}");
      _whenCustomerCancelTrip(message);

    }
    else if (message.data['action'] == "another_driver_assigned") {
      _whenCustomerCancelTrip(message, isAnotherDriverAssigned: true);

    }
    else if ((message.data['action'] == "customer_trip_completed" || message.data['action'] == "customer_trip_canceled" || message.data['action'] == "another_driver_assigned")) {
      debugPrint("Connected =====> Connection get from Notification/ Current Pusher Status=====> ${Get.find<SplashController>().pusherConnectionStatus}");

      RideHelper.onPassengerLeftTrip(message.data['ride_request_id']?.toString());
    }
    else if (message.data['type'] != 'message' && checkContainsAction(message.data['action'])) {
      Get.find<ProfileController>().getProfile().then((value) {
        if (value != null) {
          Get.find<RiderMapController>().setRideCurrentState(RideState.initial);
          Get.offAllNamed(RouteHelper.getInitialRoute());
        }
      });

    }
    else if(message.data['action'] == "customer_rejected_bid"){
      if((Get.find<RideController>().ongoingRide ?? []).isEmpty){
        Get.offAllNamed(RouteHelper.getInitialRoute());
      }else{
        if(Get.currentRoute == '/RideRequestScreen'){
          Get.back();
        }
      }

    }
    else if(message.data['action'] == 'identity_image_approved' || message.data['action'] == 'identity_image_rejected'){
      Get.find<ProfileController>().getProfile();

    }
    else if(message.data['action'] == 'other_level_up'){
      _whenDriverLevelUp(message);

    }
    else if(message.data['action'] == "other_withdraw_request_rejected" || message.data['action'] == "other_withdraw_request_approved"){
      Get.find<ProfileController>().getProfile();
    }
    else if(message.data['action'] == "other_withdraw_request_settled"){
      Get.find<ProfileController>().getProfile();
    }
    else if(message.data['action'] == "other_admin_collected_cash"){
      Get.find<ProfileController>().getProfile();
    }
    else if(message.data['action'] == 'trip_canceled'){
      _whenRideWithdrawn(message.data['ride_request_id']?.toString(), whenNothingHeld: () {
        Get.offAllNamed(RouteHelper.getInitialRoute());
      });

    }
    else if(message.data['action'] == 'other_safety_problem_resolved'){
      Get.find<SafetyAlertController>().getSafetyAlertDetails(message.data['ride_request_id']);

    }
    else if( message.data['action'] == "customer_payment_successful" || message.data['action'] == 'driver_payment_successful'){
      debugPrint("Connected =====> Connection get from Notification/ Current Pusher Status=====> ${Get.find<SplashController>().pusherConnectionStatus}");
      RideHelper.onLegPaid(message.data['ride_request_id']?.toString());
    }
    else if( message.data['action'] =="customer_another_driver_assigned"){
      debugPrint("Connected =====> Connection get from Notification/ Current Pusher Status=====> ${Get.find<SplashController>().pusherConnectionStatus}");
      _whenRideWithdrawn(message.data['ride_request_id']?.toString(), whenNothingHeld: () {
        Get.find<RiderMapController>().setRideCurrentState(RideState.initial);
        Get.offAllNamed(RouteHelper.getInitialRoute());
      });
    }



  }

  static final StreamController<RemoteMessage> _foregroundMessageController = StreamController<RemoteMessage>.broadcast();

  /// Every foreground notification that passed the duplicate check, from either transport.
  /// Listen here instead of [FirebaseMessaging.onMessage], which never sees a socket notification.
  static Stream<RemoteMessage> get onForegroundMessage => _foregroundMessageController.stream;

  static const Duration _seenNotificationLifetime = Duration(hours: 24);
  static const int _seenNotificationLimit = 500;

  /// True the first time a `notification_id` arrives, false for every repeat within 24 hours.
  /// Kept in storage, since a Firebase copy can land after the app restarts.
  static bool _isFirstDelivery(String? notificationId) {
    if(notificationId == null || notificationId.isEmpty) {
      return true;
    }
    final SharedPreferences sharedPreferences = Get.find<SharedPreferences>();
    final int now = DateTime.now().millisecondsSinceEpoch;
    final Map<String, int> seen = {};
    for(final String entry in sharedPreferences.getStringList(AppConstants.notificationSeenList) ?? <String>[]) {
      final int separator = entry.lastIndexOf(':');
      if(separator < 0) {
        continue;
      }
      final int seenAt = int.tryParse(entry.substring(separator + 1)) ?? 0;
      if(now - seenAt <= _seenNotificationLifetime.inMilliseconds) {
        seen[entry.substring(0, separator)] = seenAt;
      }
    }
    if(seen.containsKey(notificationId)) {
      return false;
    }
    seen[notificationId] = now;
    final List<MapEntry<String, int>> entries = seen.entries.toList()..sort((a, b) => a.value.compareTo(b.value));
    final List<MapEntry<String, int>> kept = entries.length > _seenNotificationLimit ? entries.sublist(entries.length - _seenNotificationLimit) : entries;
    sharedPreferences.setStringList(AppConstants.notificationSeenList, [for(final MapEntry<String, int> entry in kept) '${entry.key}:${entry.value}']);
    return true;
  }

  static Future<void> clearSeenNotifications() async {
    await Get.find<SharedPreferences>().remove(AppConstants.notificationSeenList);
  }


  static Future<void> notificationToRoute(NotificationBodyModel data, {bool fromSplash = false, String? userName}) async {

    if (data.action == "driver_new_ride_request") {

      Get.find<RideController>().ongoingTripList().then((value){
        if((Get.find<RideController>().ongoingRide ?? []).isEmpty){
          Get.find<RideController>().getRideDetailBeforeAccept(data.rideRequestId!).then((value) {
            if (value.statusCode == 200) {
              Get.find<RideController>().getPendingRideRequestList(1, limit: 100);
              Get.find<RiderMapController>().getPickupToDestinationPolyline();
              Get.find<RiderMapController>().setRideCurrentState(RideState.pending);
              Get.find<RideController>().updateRoute(false, notify: true);

              _toRoute(fromSplash, const MapScreen());

            }
          });

        }else{
          if(Get.currentRoute != '/RideRequestScreen' && AppConstants.appMode == AppMode.delivery){
            _toRoute(fromSplash, const OrderScreen(index: 1));
          }else if(AppConstants.appMode == AppMode.ride){
            _toRoute(fromSplash, RideRequestScreen(onTap: (){},));
          }
        }
      });


    }
    else if (data.action == "driver_new_shared_ride_request") {
      await RideHelper.showSharedRideOffer(data.rideRequestId);
    }
    else if (data.action == "driver_shared_ride_partner_cancelled") {
      // Tapping "one passenger cancelled" belongs on the ride it is about. Unclaimed, it fell to the
      // dashboard at the end of this chain.
      await RideHelper.onSharedPartnerCancelled(data.rideRequestId);
    }
    else if (data.action == "driver_bid_accepted") {
      ///Bid Ride Accepted in this case....
      Get.find<RideController>().getRideDetails(data.rideRequestId!).then((value) {
        if (value != null) {
          Get.find<RideController>().syncActiveRide();
          Get.find<RiderMapController>().setRideCurrentState(RideState.accepted);
          Get.find<RideController>().updateRoute(false, notify: true);
          _toRoute(fromSplash, const MapScreen());
        }
      });
    }
    else if (data.action == "driver_registration_vehicle_request_approved") {
      _toRoute(fromSplash, const VehicleDetailsScreen());
    }
    else if (data.action == "driver_customer_canceled_trip" || data.action== "customer_another_driver_assigned") {
      _whenRideWithdrawn(data.rideRequestId, whenNothingHeld: () {
        Get.find<RideController>().getPendingRideRequestList(1).then((value) {
          Get.find<RideController>().tripDetail = null;
          Get.find<RideController>().syncActiveRide();
          if (value?.statusCode == 200) {
            Get.find<RiderMapController>().setRideCurrentState(RideState.initial);
            Get.offAllNamed(RouteHelper.getInitialRoute());
          }
        });
      });

    }
    else if (checkContainsAction(data.action)) {
      Get.find<ProfileController>().getProfile().then((value) {
        if (value != null) {
          Get.find<RiderMapController>().setRideCurrentState(RideState.initial);
        }
      });

      if(fromSplash){
        Get.offAllNamed(RouteHelper.getInitialRoute());
      }


    }
    else if(data.action == "other_withdraw_request_rejected" || data.action == "other_withdraw_request_approved" ||
        data.action== "other_admin_collected_cash" || data.action == "other_withdraw_request_reversed") {
      _toRoute(fromSplash, const MyAccountScreen());

    }
    else if(data.action == "other_withdraw_request_settled") {
      _toRoute(fromSplash, const MyAccountScreen());
    }
    else if(data.action == "customer_rejected_bid"){
      Get.offAllNamed(RouteHelper.getInitialRoute());
    }
    else if(data.action == "other_review_from_customer"){
      _toRoute(fromSplash, const ReviewScreen());

    }
    else if(data.action == 'identity_image_approved' || data.action == 'identity_image_rejected'){

      if(fromSplash){
        Get.offAllNamed(RouteHelper.getInitialRoute());
      }
    }
    else if(data.action == 'other_level_up'){

      Get.find<ProfileController>().getProfileLevelInfo();

      _toRoute(fromSplash, const DashboardScreen(pageIndex: 3,));

      Future.delayed(Duration(seconds: 3), (){
        showDialog(
          context: Get.context!,
          barrierDismissible: false,
          builder: (_) => LevelCongratulationsDialogWidget(
            levelName: data.nextLevel ?? "",
            rewardType: data.rewardType ?? "",
            reward: data.rewardAmount ?? "",
          ),
        );
      });

    }
    else if(data.action == 'driver_tips_from_customer' || data.action == 'customer_payment_successful' || data.action == 'driver_payment_successful'){
      _toRoute(fromSplash, RideDetailsScreen(rideId: data.rideRequestId!));
    }
    else if(data.notificationType == NotificationType.safety_alert
        || data.action == 'other_safety_problem_resolved'
        || data.action == 'other_safety_alert_sent'){
      /// This read `&&` against two different literals, so it was never true and both actions fell
      /// through to the dashboard redirect at the end of the chain.
      if(data.rideRequestId == null) return;

      RideHelper.refreshRideFor(data.rideRequestId).then((value) {
        if (value != null) {
          if(Get.find<RideController>().tripDetail?.currentStatus == 'ongoing'){
            if(Get.currentRoute != '/MapScreen') {
              Get.find<RiderMapController>().setRideCurrentState(RideState.ongoing);
              _toRoute(fromSplash, const MapScreen());
            }
          }else{
            if(Get.currentRoute != '/RideDetailsScreen') {
              _toRoute(fromSplash, RideDetailsScreen(rideId: data.rideRequestId!));
            }
          }
        }
      });

    }
    else {
      Get.offAll(() => const DashboardScreen(pageIndex: 0,));
    }

  }

  static Future _toRoute(bool fromSplash, Widget page) async {
    if(fromSplash) {
      await Get.offAll(() => page);

    }else {
      await Get.to(() => page);
    }
  }

  static void _whenRideComplete(RemoteMessage message){
    Get.find<SafetyAlertController>().cancelDriverNeedSafetyStream();

    final String? rideRequestId = message.data['ride_request_id']?.toString();

    /// One read, by the pairing when this leg is one of the journey's own — the ride was settled as
    /// it was completed, so what comes back already carries the final bill.
    RideHelper.refreshRideFor(rideRequestId).then((RideDetails? ride) {
      if(ride == null) return;

      final bool stillCarrying = RideHelper.isLiveStatus(RideHelper.commonRideStatus(ride));

      /// A shared journey outlives one passenger's leg. Taking the map down here is what put the
      /// driver on a summary screen with the other passenger still in the car; the finished leg
      /// gets its own screen over the map instead, and only if the backend has split it out.
      if(stillCarrying){
        RideHelper.showSplitLegDetails(rideRequestId);
        return;
      }

      Get.find<RiderMapController>().setRideCurrentState(RideState.initial);
      if(rideRequestId != null) {
        Get.to(() => RideDetailsScreen(rideId: rideRequestId));
      }
    });
  }

  static void _whenDriverLevelUp(RemoteMessage message){
    Get.find<ProfileController>().getProfileLevelInfo();
    Future.delayed(Duration(seconds: 3),(){
      final BuildContext? dialogContext = Get.context;
      if(dialogContext == null) {return;}
      showDialog(
        context: dialogContext,
        barrierDismissible: false,
        builder: (_) => LevelCongratulationsDialogWidget(
          levelName: message.data['next_level'] ?? '',
          rewardType: message.data['reward_type'] ?? '',
          reward: '${message.data['reward_amount'] ?? ''}',
        ),
      );
    });
  }

  static bool checkContainsAction(String? action){
    const List<String> actions = ['driver_registration_vehicle_request_approved','driver_registration_vehicle_request_denied','vehicle_update_approved','driver_registration_vehicle_request_denied'];
    return action != null && actions.contains(action);
  }

  static void _whenSafetyAlertChanged(String? rideRequestId) async {
    if(rideRequestId == null || rideRequestId.isEmpty) return;

    final SafetyAlertController safetyAlertController = Get.find<SafetyAlertController>();

    await RideHelper.refreshRideFor(rideRequestId);

    if(safetyAlertController.myAlert == null) {
      safetyAlertController.getSafetyAlertDetails(rideRequestId);
    } else {
      safetyAlertController.update();
    }
  }


  /// A ride went away from the customer's side or to another driver — `driver_trip_request_canceled`,
  /// `trip_canceled`, `customer_another_driver_assigned`, and the tap on one of these.
  ///
  /// These used to reset the map and send the driver home whichever ride they named, so a pending
  /// request cancelled by its customer took the route, the pins and the meters off the ride being
  /// driven. Now only the ride the event names is touched:
  /// - one of the driven journey's own legs goes through [RideHelper.onPassengerLeftTrip], which
  ///   keeps the map for whoever is still aboard;
  /// - any other ride, while one is held or driven, only refreshes the lists and takes its own
  ///   request sheet down — the screen is never reset under a live ride;
  /// - with no ride held at all there is no screen to protect, and [whenNothingHeld] does what the
  ///   handler always did.
  static Future<void> _whenRideWithdrawn(String? rideRequestId, {required VoidCallback whenNothingHeld}) async {
    final RideController rideController = Get.find<RideController>();

    if(rideController.ownsDrivenLeg(rideRequestId)) {
      await RideHelper.onPassengerLeftTrip(rideRequestId);
      return;
    }

    if(rideController.tripDetail != null || ActiveRideRegistry.instance.hasLiveRide) {
      // The same claim as the socket copy, so the lists refresh once per event (D-29).
      if(!RideHelper.claimEvent('passenger_left', rideRequestId)) return;
      RideHelper.dismissRequestSheet(rideRequestId);
      await rideController.ongoingTripList();
      await rideController.getPendingRideRequestList(1, limit: 100);
      return;
    }

    whenNothingHeld();
  }

  static void _whenCustomerCancelTrip(RemoteMessage message, {bool isAnotherDriverAssigned = false}){
    /// The event names one passenger's leg. On a shared ride the journey survives it, so the ride is
    /// re-read by its pairing id and the screen follows that payload rather than this id.
    ///
    /// The driver is shown the ride either way: a customer who cancels a ride that was accepted —
    /// or taken by another driver — leaves a cancellation fee to settle, and that is on the details
    /// screen. It used to be shown only when another driver had taken over, so an ordinary
    /// cancellation left the driver on a map with nothing on it.
    RideHelper.onPassengerLeftTrip(message.data['ride_request_id']?.toString());
  }

  static void _whenCustomerBidAccept(RemoteMessage message){
    Get.find<RideController>().ongoingTripList().then((value){
      if((Get.find<RideController>().ongoingRide ?? []).length <= 1){
        Get.find<RideController>().getRideDetails(message.data['ride_request_id']).then((value) {
          if (value != null) {
            Get.find<RideController>().syncActiveRide();
            Get.find<RiderMapController>().setRideCurrentState(RideState.accepted);
            Get.find<RideController>().updateRoute(false, notify: true);
            Get.to(() => const MapScreen());
          }
        });

      }else{
        if(Get.currentRoute == '/RideRequestScreen'){
          Get.back();
        }
      }
    });
  }

  static Future<void> showNotification(RemoteMessage message, FlutterLocalNotificationsPlugin fln) async {
    // iOS draws FCM banners itself; socket notifications have no messageId, so they are drawn here.
    final bool drawnBySystem = GetPlatform.isIOS && message.messageId != null;
    if(!drawnBySystem) {
      String? title;
      String? body;
      String? image;
      NotificationBodyModel? notificationBody = convertNotification(message.data);

      title = message.data['title'];
      body = message.data['body'];
      image = (message.data['image'] != null && message.data['image'].isNotEmpty) ? message.data['image'].startsWith('http') ? message.data['image']
        : '${AppConstants.baseUrl}/storage/app/public/notification/${message.data['image']}' : null;

      final int id = _localNotificationId(message.data);

      if(image != null && image.isNotEmpty) {
        try{
          await showBigPictureNotificationHiddenLargeIcon(title, body, notificationBody, image, fln, id: id);
        }catch(e) {
          await showBigTextNotification(title, body ?? '', notificationBody, fln, id: id);
        }
      }else {
        await showBigTextNotification(title, body ?? '', notificationBody, fln, id: id);
      }
    }
  }

  /// Local notification ids sit from here up, clear of the foreground services' small fixed ids
  /// (256, 257) that share the app's notification space.
  static const int _localNotificationIdBase = 1 << 30;

  /// The shade id for a notification: from its `notification_id`, else its `order_id`, so a new
  /// notification no longer replaces the one before it (all of them used to be id 0), while two
  /// copies of the same notification still land on one entry (D-32).
  static int _localNotificationId(Map<String, dynamic> data) {
    final String key = '${data['notification_id'] ?? data['order_id'] ?? ''}';
    if(key.isEmpty || key == 'null') {
      return 0;
    }
    final int raw = int.tryParse(key) ?? key.hashCode;
    return _localNotificationIdBase | (raw & (_localNotificationIdBase - 1));
  }

  static Future<void> showBigTextNotification(String? title, String body, NotificationBodyModel? notificationBody, FlutterLocalNotificationsPlugin fln, {int id = 0}) async {
    BigTextStyleInformation bigTextStyleInformation = BigTextStyleInformation(
      body, htmlFormatBigText: true,
      contentTitle: title, htmlFormatContentTitle: true,
    );
    AndroidNotificationDetails androidPlatformChannelSpecifics = AndroidNotificationDetails(
      '6ammart', AppConstants.appName, importance: Importance.max,
      styleInformation: bigTextStyleInformation, priority: Priority.max, playSound: true,
      sound: const RawResourceAndroidNotificationSound('notification'),
    );
    NotificationDetails platformChannelSpecifics = NotificationDetails(android: androidPlatformChannelSpecifics);
    await fln.show(id: id, title: title, body: body, notificationDetails: platformChannelSpecifics, payload: notificationBody != null ? jsonEncode(notificationBody.toJson()) : null);
  }

  static Future<void> showBigPictureNotificationHiddenLargeIcon(String? title, String? body, NotificationBodyModel? notificationBody, String image, FlutterLocalNotificationsPlugin fln, {int id = 0}) async {
    // One download serves both the large icon and the big picture: it used to fetch the same file twice.
    final String imagePath = await _downloadAndSaveFile(image, 'notificationImage');
    final BigPictureStyleInformation bigPictureStyleInformation = BigPictureStyleInformation(
      FilePathAndroidBitmap(imagePath), hideExpandedLargeIcon: true,
      contentTitle: title, htmlFormatContentTitle: true,
      summaryText: body, htmlFormatSummaryText: true,
    );
    final AndroidNotificationDetails androidPlatformChannelSpecifics = AndroidNotificationDetails(
      '6ammart', AppConstants.appName,
      largeIcon: FilePathAndroidBitmap(imagePath), priority: Priority.max, playSound: true,
      styleInformation: bigPictureStyleInformation, importance: Importance.max,
      sound: const RawResourceAndroidNotificationSound('notification'),
    );
    final NotificationDetails platformChannelSpecifics = NotificationDetails(android: androidPlatformChannelSpecifics);
    await fln.show(id: id, title: title, body: body, notificationDetails: platformChannelSpecifics, payload: notificationBody != null ? jsonEncode(notificationBody.toJson()) : null);
  }

  /// A slow image server must not hold the notification back: past this the caller shows it as text.
  static const Duration _imageDownloadTimeout = Duration(seconds: 10);

  static Future<String> _downloadAndSaveFile(String url, String fileName) async {
    final Directory directory = await getApplicationDocumentsDirectory();
    final String filePath = '${directory.path}/$fileName';
    final http.Response response = await http.get(Uri.parse(url)).timeout(_imageDownloadTimeout);
    final File file = File(filePath);
    await file.writeAsBytes(response.bodyBytes);
    return filePath;
  }

  static NotificationBodyModel? convertNotification(Map<String, dynamic> data){
    final type = data['type'];
    final orderId = data['order_id'];
    final rideRequestId = data['ride_request_id'];
    final action = data['action'];
    final nextLevel = data['next_level'];
    final rewardAmount = data['reward_amount'];
    final rewardType = data['reward_type'];

    switch (type) {
      case 'cash_collect':
        return NotificationBodyModel(notificationType: NotificationType.general);
      case 'unassign':
        return NotificationBodyModel(notificationType: NotificationType.unassign);
      case 'order_status':
        return NotificationBodyModel(orderId: int.tryParse('$orderId'), notificationType: NotificationType.order);
      case 'order_request':
        return NotificationBodyModel(orderId: int.tryParse('$orderId'), notificationType: NotificationType.order_request);
      case 'block':
        return NotificationBodyModel(notificationType: NotificationType.block);
      case 'unblock':
        return NotificationBodyModel(notificationType: NotificationType.unblock);
      case 'otp':
        return NotificationBodyModel(notificationType: NotificationType.otp);
      case 'message':
        return _handleMessageNotification(data);
      case 'withdraw':
        return NotificationBodyModel(notificationType: NotificationType.withdraw);
      case 'deliveryman_referral':
        return NotificationBodyModel(notificationType: NotificationType.general);
      case 'ride_request':
        return NotificationBodyModel(
            notificationType: NotificationType.ride_request,
            rideRequestId: rideRequestId, action: action, nextLevel: nextLevel, rewardAmount: rewardAmount, rewardType: rewardType
        );
      default:
        return NotificationBodyModel(notificationType: NotificationType.general);
    }
  }

  static NotificationBodyModel _handleMessageNotification(Map<String, dynamic> data) {
    final conversationId = data['conversation_id'];
    final senderType = data['sender_type'];

    return NotificationBodyModel(
      conversationId: (conversationId != null && conversationId.isNotEmpty) ? int.parse(conversationId) : null,
      notificationType: NotificationType.message,
      type: senderType == AppConstants.user ? AppConstants.user : AppConstants.vendor,
    );
  }

}


final AudioPlayer _audioPlayer = AudioPlayer();

/// Background FCM message handler
@pragma('vm:entry-point')
Future<void> myBackgroundMessageHandler(RemoteMessage message) async {
  WidgetsFlutterBinding.ensureInitialized();
  customPrint("onBackground: ${message.data}");

  final notificationBody = NotificationHelper.convertNotification(message.data);

  if (notificationBody != null && (notificationBody.notificationType == NotificationType.order || notificationBody.notificationType == NotificationType.order_request)) {

    // The app has one foreground-service slot, and the location service may be holding it —
    // restarting the service here would take it over and stop the driver's location. It rings the
    // order on its next tick instead.
    if(await RideBackgroundLocationService.isHoldingServiceSlot()) {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      await prefs.setString(AppConstants.pendingOrderAlert, jsonEncode({
        'order_id': notificationBody.orderId,
        'type': notificationBody.notificationType!.name,
        'ring_started_at': DateTime.now().millisecondsSinceEpoch,
      }));
      customPrint('order alert handed to the location service');
      return;
    }

    FlutterForegroundTask.initCommunicationPort();
    await _initService();
    await _startService(notificationBody.orderId?.toString(), notificationBody.notificationType!);
  }
}

/// Initialize Foreground Service
@pragma('vm:entry-point')
Future<void> _initService() async {
  FlutterForegroundTask.init(
    androidNotificationOptions: AndroidNotificationOptions(
      channelId: '6ammart',
      channelName: 'Foreground Service Notification',
      channelDescription: 'This notification appears when the foreground service is running.',
      onlyAlertOnce: false,
    ),
    iosNotificationOptions: const IOSNotificationOptions(
      showNotification: false,
      playSound: false,
    ),
    foregroundTaskOptions: ForegroundTaskOptions(
      eventAction: ForegroundTaskEventAction.repeat(5000),
      autoRunOnBoot: false,
      autoRunOnMyPackageReplaced: false,
      allowWakeLock: true,
      allowWifiLock: true,
    ),
  );
}

/// Start Foreground Service
@pragma('vm:entry-point')
Future<ServiceRequestResult> _startService(String? orderId, NotificationType notificationType) async {
  if (await FlutterForegroundTask.isRunningService) {
    return FlutterForegroundTask.restartService();
  } else {
    return FlutterForegroundTask.startService(
      serviceId: 256,
      // Explicit: left out, the plugin takes every type in the manifest, location included.
      serviceTypes: const [ForegroundServiceTypes.remoteMessaging],
      notificationTitle: notificationType == NotificationType.order_request ? 'Order Notification' : 'You have been assigned a new order ($orderId)',
      notificationText: notificationType == NotificationType.order_request ? 'New order request arrived, you can confirm this.' : 'Open app and check order details.',
      callback: startCallback,
    );
  }
}

/// Stop Foreground Service
@pragma('vm:entry-point')
Future<ServiceRequestResult> stopService() async {
  try {
    await _audioPlayer.stop();
    await _audioPlayer.dispose();
  } catch (e) {
    customPrint('Audio dispose error: $e');
  }
  return FlutterForegroundTask.stopService();
}

/// Foreground Service entry point
@pragma('vm:entry-point')
void startCallback() {
  FlutterForegroundTask.setTaskHandler(MyTaskHandler());
}

/// Foreground Service Task Handler
class MyTaskHandler extends TaskHandler {
  AudioPlayer? _localPlayer;
  DateTime? _ringStartedAt;

  void _playAudio() {
    _localPlayer?.play(AssetSource('notification.mp3'));
  }

  @override
  Future<void> onStart(DateTime timestamp, TaskStarter starter) async {
    _localPlayer = AudioPlayer();
    _ringStartedAt = timestamp;
    _playAudio();
  }

  @override
  void onRepeatEvent(DateTime timestamp) {
    // A new-order ring stops itself at the cap instead of replaying until
    // the notification is tapped or the system kills the service.
    final DateTime? startedAt = _ringStartedAt;
    if(startedAt != null && timestamp.difference(startedAt) >= AppConstants.orderRingMaxDuration) {
      stopService();
      return;
    }
    _playAudio();
  }

  @override
  Future<void> onDestroy(DateTime timestamp, bool isTimeout) async {
    await _localPlayer?.dispose();
    await stopService();
  }

  @override
  void onReceiveData(Object data) {
    _playAudio();
  }

  @override
  void onNotificationButtonPressed(String id) {
    customPrint('onNotificationButtonPressed: $id');
    if (id == '1') {
      FlutterForegroundTask.launchApp('/');
    }
    stopService();
  }

  @override
  void onNotificationPressed() {
    customPrint('onNotificationPressed');
    FlutterForegroundTask.launchApp('/');
    stopService();
  }

  @override
  void onNotificationDismissed() {
    FlutterForegroundTask.updateService(
      notificationTitle: 'You got a new order!',
      notificationText: 'Open app and check order details.',
    );
  }
}