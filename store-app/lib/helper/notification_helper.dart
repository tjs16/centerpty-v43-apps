import 'dart:convert';
import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_foreground_task/flutter_foreground_task.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sixam_mart_store/common/widgets/custom_bottom_sheet_widget.dart';
import 'package:sixam_mart_store/features/advertisement/controllers/advertisement_controller.dart';
import 'package:sixam_mart_store/features/auth/controllers/auth_controller.dart';
import 'package:sixam_mart_store/features/bogo_offer/controllers/bogo_offer_controller.dart';
import 'package:sixam_mart_store/features/chat/controllers/chat_controller.dart';
import 'package:sixam_mart_store/features/dashboard/widgets/new_request_dialog_widget.dart';
import 'package:sixam_mart_store/features/happy_hour/controllers/happy_hour_controller.dart';
import 'package:sixam_mart_store/features/home/controllers/provider_my_stores_controller.dart';
import 'package:sixam_mart_store/features/home/domain/models/provider_my_store_model.dart';
import 'package:sixam_mart_store/features/notification/controllers/notification_controller.dart';
import 'package:sixam_mart_store/features/notification/domain/models/notification_body_model.dart';
import 'package:sixam_mart_store/features/notification/domain/models/notification_model.dart';
import 'package:sixam_mart_store/features/order/controllers/order_controller.dart';
import 'package:sixam_mart_store/features/prescription_request/controllers/prescription_request_controller.dart';
import 'package:sixam_mart_store/features/prescription_request/widgets/prescription_assigned_bottom_sheet_widget.dart';
import 'package:sixam_mart_store/features/profile/controllers/profile_controller.dart';
import 'package:sixam_mart_store/features/rental_module/chat/controllers/taxi_chat_controller.dart';
import 'package:sixam_mart_store/features/rental_module/chat/screens/taxi_chat_screen.dart';
import 'package:sixam_mart_store/features/rental_module/profile/controllers/taxi_profile_controller.dart';
import 'package:sixam_mart_store/features/rental_module/trips/controllers/trip_controller.dart';
import 'package:sixam_mart_store/features/rental_module/trips/screens/trip_details_screen.dart';
import 'package:sixam_mart_store/features/service_module/order/controllers/booking_controller.dart';
import 'package:sixam_mart_store/features/splash/controllers/splash_controller.dart';
import 'package:sixam_mart_store/helper/bogo_offer_action_helper.dart';
import 'package:sixam_mart_store/helper/custom_print_helper.dart';
import 'package:sixam_mart_store/helper/pusher_helper.dart';
import 'package:sixam_mart_store/helper/route_helper.dart';
import 'package:sixam_mart_store/util/app_constants.dart';

class NotificationHelper {

  static Future<void> initialize(FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin) async {
    var androidInitialize = const AndroidInitializationSettings('notification_icon');
    var iOSInitialize = const DarwinInitializationSettings();
    var initializationSettings = InitializationSettings(android: androidInitialize, iOS: iOSInitialize);
    flutterLocalNotificationsPlugin.resolvePlatformSpecificImplementation < AndroidFlutterLocalNotificationsPlugin>()!.requestNotificationsPermission();
    flutterLocalNotificationsPlugin.initialize(settings: initializationSettings, onDidReceiveNotificationResponse: (NotificationResponse load) async{
      try{
        if(load.payload!.isNotEmpty){
          NotificationBodyModel payload = NotificationBodyModel.fromJson(jsonDecode(load.payload!));
          // A tap on a live app routes regardless; this stops a later start from routing it again.
          await markNotificationOpened(payload);
          await openNotification(payload);
        }
      }catch(_){}
      return;
    });

    FirebaseMessaging.onMessage.listen(handleForegroundMessage);

    FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) async {
      debugPrint("onOpenApp message type:${message.data['type']}");
      debugPrint("onOpenApp message :${message.data}");

      try{
        final NotificationBodyModel notificationBody = convertNotification(message.data, fallbackId: message.messageId);
        await markNotificationOpened(notificationBody);
        await openNotification(notificationBody);
      }catch (_){}
    });
  }

  /// Both transports land here: a Firebase data message, and the same payload from the
  static Future<void> handleForegroundMessage(RemoteMessage message) async {
    final String transport = message.data['transport'] ?? (message.messageId != null ? 'firebase' : 'reverb');
    final bool isFirstDelivery = _isFirstDelivery(message.data['notification_id']?.toString());
    customPrint('====> Notification via $transport'
        ' | type: ${message.data['type']} | order_id: ${message.data['order_id']} | notification_id: ${message.data['notification_id']}'
        '${isFirstDelivery ? '' : ' | duplicate, dropped'}');
    if(!isFirstDelivery) {
      return;
    }
    final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin = FlutterLocalNotificationsPlugin();

    debugPrint("onMessage message type:${message.data['type']}");
    debugPrint("onMessage message :${message.data}");

    if(message.data['type'] == 'maintenance'){

      Get.find<SplashController>().getConfigData();
    }

    final bool isChatScreen = Get.currentRoute.startsWith(RouteHelper.chatScreen) || Get.currentRoute.startsWith('/TaxiChatScreen');
    final bool isInbox = Get.currentRoute.startsWith(RouteHelper.conversationListScreen) || Get.currentRoute.startsWith('/TaxiConversationScreen');
    if(message.data['type'] == 'message' && (isChatScreen || isInbox)) {
      // Rental providers chat through their own controller; both follow the same rule:
      // while a channel is live its frames bring the change, so the API is only asked when it is not.
      final bool isRental = Get.find<AuthController>().getModuleType() == 'rental';
      final Object? conversationId = message.data['conversation_id'];
      if(Get.find<AuthController>().isLoggedIn() && !PusherHelper.isChatListLive) {
        isRental ? Get.find<TaxiChatController>().getConversationList(1) : Get.find<ChatController>().getConversationList(1);
      }
      if(isInbox) {
        if(PusherHelper.isChatListLive) {
          // The row already moves to the top with its badge from chat-list.updated.
          customPrint('====> Chat banner via $transport | conversation: $conversationId | inbox is live, chat-list.updated updates the row');
        }else {
          customPrint('====> Chat banner via $transport | conversation: $conversationId | inbox not on the socket, reloaded it from the API');
          NotificationHelper.showNotification(message, flutterLocalNotificationsPlugin);
        }
      }else if(Get.find<AuthController>().isLoggedIn()) {
        final int? openConversationId = isRental
            ? Get.find<TaxiChatController>().messageModel?.conversation?.id
            : Get.find<ChatController>().messageModel?.conversation?.id;
        if(openConversationId.toString() != conversationId.toString()) {
          customPrint('====> Chat banner via $transport | conversation: $conversationId | another chat, showing banner');
          NotificationHelper.showNotification(message, flutterLocalNotificationsPlugin);
        }else if(PusherHelper.isConversationLive(conversationId)) {
          customPrint('====> Chat banner via $transport | conversation: $conversationId | open chat is live, message.sent adds the message');
        }else {
          customPrint('====> Chat banner via $transport | conversation: $conversationId | open chat not on the socket, reloading it from the API');
          final NotificationBodyModel body = NotificationBodyModel(
            notificationType: NotificationType.message,
            customerId: message.data['sender_type'] == AppConstants.user ? 0 : null,
            deliveryManId: message.data['sender_type'] == AppConstants.deliveryMan ? 0 : null,
          );
          final int id = int.parse(conversationId.toString());
          isRental ? Get.find<TaxiChatController>().getMessages(1, body, null, id) : Get.find<ChatController>().getMessages(1, body, null, id);
        }
      }
    } else if(message.data['type'] == 'maintenance'){
    }else {
      NotificationHelper.showNotification(message, flutterLocalNotificationsPlugin);

      if (message.data['type'] == 'new_order' || message.data['title'] == 'New order placed') {
        final int? openStoreId = Get.find<AuthController>().selectedStoreId;
        final int? orderStoreId = _asId(message.data['store_id']);
        // Order lists are store-only: at provider level they answer 403, and a push for another store
        // must not reload this store's lists.
        if(openStoreId != null && (orderStoreId == null || orderStoreId == openStoreId)) {
          if(Get.find<AuthController>().getModuleType() == 'rental'){
            TripController tripController = Get.find<TripController>();
            tripController.getTripList(status: 'pending', offset: '1');
            tripController.getTripList(status: 'confirmed', offset: '1');
            tripController.getTripList(status: 'ongoing', offset: '1');
          }else if(Get.find<AuthController>().getModuleType() == AppConstants.service){
            Get.find<BookingController>().getRunningBookings();
          }else{
            Get.find<OrderController>().getPaginatedOrders(1, true);
            Get.find<OrderController>().getCurrentOrders();
          }
        }
        // A popup already on screen is replaced by this one (see NewRequestDialogWidget), so the newest shows.
        Get.dialog(NewRequestDialogWidget(
          orderId: int.parse(message.data['order_id']), storeId: _asId(message.data['store_id']),
          isCustomRequest: _isCustomServiceOrder(message.data),
        ));
      }else if(message.data['type'] == 'custom_service_request') {
        final int? requestId = _asId(message.data['order_id']);
        if(requestId != null && requestId != 0) {
          Get.dialog(NewRequestDialogWidget(orderId: requestId, storeId: _asId(message.data['store_id']), isCustomRequest: true));
        }
      }else if(message.data['type'] == 'advertisement') {
        Get.find<AdvertisementController>().getAdvertisementList('1', 'all');
      }else if(message.data['type'] == 'happy_hour') {
        _refreshHappyHour(message.data['data_id']);
      }else if(message.data['type'] == 'bogo_offer') {
        _refreshBogoOffer(message.data['data_id'], storeId: _asId(message.data['store_id']));
      }else if(message.data['type'] == 'prescription_request' || message.data['type'] == 'prescription_store_assign') {
        _refreshPrescriptionRequest(message.data);
      }
      Get.find<NotificationController>().getNotificationList();
    }
  }

  /// The one place a tapped notification becomes a screen. A local-notification tap, a background
  /// tap and a launch from a closed app all end here, so they can never route differently.
  /// A store-bound screen first opens the notification's store (see [openInStore]); with no
  /// `store_id` it opens in the store the vendor is already in.
  static Future<void> openNotification(NotificationBodyModel body, {bool fromList = false}) {
    final int? id = body.orderId == null || body.orderId == 0 ? null : body.orderId;
    // A push can launch the app with nothing beneath, so its screens go Home on back; a tap on the
    // notification list has the list beneath, and back returns to it.
    final bool fromNotification = !fromList;
    switch(body.notificationType) {
      case NotificationType.order:
        return openOrderNotification(body.orderId, body.storeId, fromList: fromList);
      case NotificationType.service_booking:
        return openInStore(body.storeId, () => id == null ? null : Get.toNamed(RouteHelper.getBookingDetailsRoute(id, fromNotification: fromNotification)));
      case NotificationType.custom_service_request:
      case NotificationType.custom_service_bid_selected:
      case NotificationType.custom_service_bid_denied:
        return openInStore(body.storeId, () => id == null ? null : Get.toNamed(RouteHelper.getCustomServiceRequestDetailsRoute(id)));
      case NotificationType.advertisement:
        return openInStore(body.storeId, () => Get.toNamed(body.advertisementId == null
            ? RouteHelper.getNotificationRoute(fromNotification: fromNotification)
            : RouteHelper.getAdvertisementDetailsScreen(advertisementId: body.advertisementId, fromNotification: fromNotification)));
      case NotificationType.block:
      case NotificationType.unblock:
        Get.offAllNamed(RouteHelper.getSignInRoute());
        return Future.value();
      case NotificationType.withdraw:
        return openInStore(body.storeId, () => Get.toNamed(RouteHelper.getWalletRoute()));
      case NotificationType.campaign:
        return openInStore(body.storeId, () => Get.toNamed(body.campaignId == null
            ? RouteHelper.getNotificationRoute(fromNotification: fromNotification)
            : RouteHelper.getCampaignDetailsRoute(id: body.campaignId, fromNotification: fromNotification)));
      case NotificationType.happy_hour:
        return openInStore(body.storeId, () => body.happyHourId == null ? null : Get.toNamed(RouteHelper.getHappyHourDetailsRoute(id: body.happyHourId!, fromNotification: fromNotification)));
      case NotificationType.bogo_offer:
        return openInStore(body.storeId, () => Get.toNamed(body.bogoOfferId != null
            ? RouteHelper.getBogoOfferDetailsRoute(id: body.bogoOfferId!, fromNotification: fromNotification)
            : RouteHelper.getBogoOfferRoute(fromNotification: fromNotification)));
      case NotificationType.prescription_request:
        return openPrescriptionRequestNotification(body.prescriptionRequestId, body.storeId, fromList: fromList);
      case NotificationType.message:
        return openInStore(body.storeId, () {
          if(Get.find<AuthController>().getModuleType() == 'rental') {
            Get.to(() => TaxiChatScreen(notificationBody: body, conversationId: body.conversationId, fromNotification: fromNotification));
          }else {
            Get.toNamed(RouteHelper.getChatRoute(notificationBody: body, conversationId: body.conversationId, fromNotification: fromNotification));
          }
        });
      case NotificationType.subscription:
        return openSubscriptionNotification(body.storeId, fromList: fromList);
      case NotificationType.product_approve:
        return openApprovedItemStore(body.storeId);
      case NotificationType.product_rejected:
        return openPendingItemsNotification(body.storeId, fromList: fromList);
      case NotificationType.store_approved:
        return openApprovedStore(body.storeId);
      case NotificationType.general:
      case null:
        Get.toNamed(RouteHelper.getNotificationRoute(fromNotification: fromNotification));
        return Future.value();
    }
  }

  /// The routing request for a row of the notification list, built from the same `data` object a push
  /// carries. Null when the row has no screen of its own, and the caller shows its details instead:
  /// a general notice; block / unblock, which would sign the vendor out; an order, booking or request
  /// whose id is missing; or a store screen at business level with no store to open it in.
  static NotificationBodyModel? bodyForListRow(NotificationModel notification) {
    final Map<String, dynamic> data = {...notification.data?.raw ?? {}};
    // The row names its store at the top too, for a notification whose data does not.
    if(_asId(data['store_id']) == null) {
      data['store_id'] = notification.storeId;
    }
    final NotificationBodyModel body = convertNotification(data, fallbackId: notification.id?.toString());

    switch(body.notificationType) {
      case null:
      case NotificationType.general:
      case NotificationType.block:
      case NotificationType.unblock:
        return null;
      case NotificationType.order:
      case NotificationType.service_booking:
      case NotificationType.custom_service_request:
      case NotificationType.custom_service_bid_selected:
      case NotificationType.custom_service_bid_denied:
        if((body.orderId ?? 0) == 0) {
          return null;
        }
      default:
        break;
    }
    if(body.storeId == null && Get.find<AuthController>().selectedStoreId == null) {
      return null;
    }
    return body;
  }

  /// A tap on a row of the notification list: opens the screen its notification is about, in its
  /// store. Returns false when it has none, so the caller shows the notification's details.
  static Future<bool> openFromList(NotificationModel notification) async {
    final NotificationBodyModel? body = bodyForListRow(notification);
    if(body == null) {
      return false;
    }
    await openNotification(body, fromList: true);
    return true;
  }

  /// Opens the notification's store when it isn't the open one, then the destination. With no
  /// `store_id`, or a store not in the vendor's list, the destination opens as it always has.
  static Future<void> openInStore(int? storeId, void Function() openDestination) async {
    final AuthController authController = Get.find<AuthController>();
    final ProviderMyStoreModel? store = storeId == null || storeId == authController.selectedStoreId ? null : await _findStore(storeId);
    if(store != null) {
      await authController.switchToStore(
        storeId: store.id!, moduleId: store.moduleId, moduleType: store.moduleType, isPending: store.approvalStatus == 'pending',
      );
      // A store under review answers 403 to its APIs, so it stays on Home with the "under review" sheet.
      if(store.approvalStatus == 'pending') {
        return;
      }
      // Rental details read the store's permissions as they build.
      store.moduleType == 'rental' ? await Get.find<TaxiProfileController>().getProfile() : await Get.find<ProfileController>().getProfile();
      await WidgetsBinding.instance.endOfFrame;
    }
    openDestination();
  }

  /// A store added since the list last loaded is picked up by reloading it once.
  static Future<ProviderMyStoreModel?> _findStore(int storeId) async {
    final ProviderMyStoresController myStoresController = Get.find<ProviderMyStoresController>();
    ProviderMyStoreModel? find() => myStoresController.storeList?.firstWhereOrNull((store) => store.id == storeId);
    if(find() == null) {
      await myStoresController.getMyStores();
    }
    return find();
  }

  static Future<void> openOrderNotification(int? orderId, int? storeId, {bool fromList = false}) {
    return openInStore(storeId, () {
      // No order to show: a missing id arrives as 0, and its screen could never finish loading.
      if(orderId == null || orderId == 0) {
        return;
      }
      final String moduleType = Get.find<AuthController>().getModuleType();
      if(moduleType == 'rental') {
        Get.to(() => TripDetailsScreen(tripId: orderId, fromNotification: !fromList));
      }else if(moduleType == AppConstants.service) {
        Get.toNamed(RouteHelper.getBookingDetailsRoute(orderId, fromNotification: !fromList));
      }else {
        Get.toNamed(RouteHelper.getOrderDetailsRoute(orderId, fromNotification: !fromList));
      }
    });
  }

  static Future<void> openPrescriptionRequestNotification(int? requestId, int? storeId, {bool fromList = false}) {
    return openInStore(storeId, () {
      // Prescription requests belong to a store; with no store open neither the details nor the list can load.
      if(Get.find<AuthController>().selectedStoreId == null) {
        return;
      }
      // The "customer cancelled" push carries no request id, so it opens the list.
      Get.toNamed(requestId == null
          ? RouteHelper.getPrescriptionRequestsRoute()
          : RouteHelper.getPrescriptionRequestDetailsRoute(id: requestId, fromNotification: !fromList));
    });
  }

  static Future<void> openSubscriptionNotification(int? storeId, {bool fromList = false}) {
    return openInStore(storeId, () async {
      if(Get.find<SplashController>().configModel == null) {
        await Get.find<SplashController>().getConfigData(closeRoute: true);
      }
      if(Get.find<ProfileController>().profileModel == null) {
        await Get.find<ProfileController>().getProfile();
      }
      // The screen waits on a store profile; without one it could never finish loading.
      if(Get.find<ProfileController>().profileModel == null) {
        return;
      }
      Get.toNamed(RouteHelper.getMySubscriptionRoute(fromNotification: !fromList));
    });
  }

  static Future<void> openPendingItemsNotification(int? storeId, {bool fromList = false}) {
    return openInStore(storeId, () {
      // Pending items belong to a store; with none open the list can't load.
      if(Get.find<AuthController>().selectedStoreId != null) {
        Get.toNamed(RouteHelper.getPendingItemRoute(fromNotification: !fromList));
      }
    });
  }

  /// All Items lives inside a store, so an approval opens that store on its All Items tab,
  /// wherever the tap came from. Rental's tab needs the permissions its Home loads, so it opens there.
  static Future<void> openApprovedItemStore(int? storeId) async {
    final AuthController authController = Get.find<AuthController>();
    if(storeId != null && storeId == authController.selectedStoreId) {
      Get.offAllNamed(RouteHelper.getMainRoute(authController.getModuleType() == 'rental' ? 'home' : 'items'));
      return;
    }

    final ProviderMyStoreModel? store = storeId == null ? null : await _findStore(storeId);
    // Not one of this vendor's approved stores: stay where the vendor already is.
    if(store == null) {
      return;
    }
    await authController.switchToStore(
      storeId: store.id!, moduleId: store.moduleId, moduleType: store.moduleType, isPending: store.approvalStatus == 'pending',
      page: store.moduleType == 'rental' || store.approvalStatus == 'pending' ? 'home' : 'items',
    );
  }

  /// A store the admin just approved opens on its own Home. The store list is reloaded first: the cached one
  /// still calls this store `pending`, which would reopen it on the "under review" sheet.
  static Future<void> openApprovedStore(int? storeId) async {
    if(storeId == null) {
      return;
    }
    await Get.find<ProviderMyStoresController>().getMyStores();
    final ProviderMyStoreModel? store = await _findStore(storeId);
    // Not one of this vendor's stores: stay where the vendor already is.
    if(store == null) {
      return;
    }
    await Get.find<AuthController>().switchToStore(
      storeId: store.id!, moduleId: store.moduleId, moduleType: store.moduleType, isPending: store.approvalStatus == 'pending',
    );
  }

  static final Map<String, DateTime> _deliveredNotifications = {};

  static bool _isFirstDelivery(String? notificationId) {
    if(notificationId == null || notificationId.isEmpty) {
      return true;
    }
    final DateTime now = DateTime.now();
    _deliveredNotifications.removeWhere((_, deliveredAt) => now.difference(deliveredAt) > const Duration(minutes: 10));
    if(_deliveredNotifications.containsKey(notificationId)) {
      return false;
    }
    _deliveredNotifications[notificationId] = now;
    return true;
  }

  static Future<void> showNotification(RemoteMessage message, FlutterLocalNotificationsPlugin fln) async {
    // iOS draws FCM banners itself; socket events have no messageId, so they are drawn here.
    final bool drawnBySystem = GetPlatform.isIOS && message.messageId != null;
    if(!drawnBySystem) {
      String? title;
      String? body;
      String? image;
      NotificationBodyModel notificationBody = convertNotification(message.data, fallbackId: message.messageId ?? DateTime.now().microsecondsSinceEpoch.toString());

      title = message.data['title'];
      body = message.data['body'];
      image = (message.data['image'] != null && message.data['image'].isNotEmpty) ? message.data['image'].startsWith('http') ? message.data['image']
        : '${AppConstants.baseUrl}/storage/app/public/notification/${message.data['image']}' : null;

      if(image != null && image.isNotEmpty) {
        try{
          await showBigPictureNotificationHiddenLargeIcon(title, body, notificationBody, image, fln);
        }catch(e) {
          await showBigTextNotification(title, body!, notificationBody, fln);
        }
      }else {
        await showBigTextNotification(title, body!, notificationBody, fln);
      }
    }
  }

  static Future<void> showBigTextNotification(String? title, String body, NotificationBodyModel notificationBody, FlutterLocalNotificationsPlugin fln) async {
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
    await fln.show(id: _nextTrayId(), title: title, body: body, notificationDetails: platformChannelSpecifics, payload: jsonEncode(notificationBody.toJson()));
  }

  /// One tray entry per notification. A fixed id made each new push replace the last, so several
  /// orders arriving together left a single entry in the tray.
  static int _trayId = 0;
  static int _nextTrayId() {
    _trayId = _trayId % 2000000000 + 1;
    return _trayId;
  }

  static Future<void> showBigPictureNotificationHiddenLargeIcon(String? title, String? body, NotificationBodyModel notificationBody, String image, FlutterLocalNotificationsPlugin fln) async {
    final String largeIconPath = await _downloadAndSaveFile(image, 'largeIcon');
    final String bigPicturePath = await _downloadAndSaveFile(image, 'bigPicture');
    final BigPictureStyleInformation bigPictureStyleInformation = BigPictureStyleInformation(
      FilePathAndroidBitmap(bigPicturePath), hideExpandedLargeIcon: true,
      contentTitle: title, htmlFormatContentTitle: true,
      summaryText: body, htmlFormatSummaryText: true,
    );
    final AndroidNotificationDetails androidPlatformChannelSpecifics = AndroidNotificationDetails(
      '6ammart', AppConstants.appName,
      largeIcon: FilePathAndroidBitmap(largeIconPath), priority: Priority.max, playSound: true,
      styleInformation: bigPictureStyleInformation, importance: Importance.max,
      sound: const RawResourceAndroidNotificationSound('notification'),
    );
    final NotificationDetails platformChannelSpecifics = NotificationDetails(android: androidPlatformChannelSpecifics);
    await fln.show(id: _nextTrayId(), title: title, body: body, notificationDetails: platformChannelSpecifics, payload: jsonEncode(notificationBody.toJson()));
  }

  static Future<String> _downloadAndSaveFile(String url, String fileName) async {
    final Directory directory = await getApplicationDocumentsDirectory();
    final String filePath = '${directory.path}/$fileName';
    final http.Response response = await http.get(Uri.parse(url));
    final File file = File(filePath);
    await file.writeAsBytes(response.bodyBytes);
    return filePath;
  }

  static void _refreshBogoOffer(dynamic dataId, {int? storeId}) {
    if(!Get.find<AuthController>().isLoggedIn()) {
      return;
    }

    /// An offer is read through the open store's header, so another store's offer (or any offer at business
    /// level, which has no store) answers 404. Nothing on screen can be about it, so none of the calls below run.
    if(storeId != null && storeId != Get.find<AuthController>().selectedStoreId) {
      return;
    }

    final BogoOfferController bogoOfferController = Get.find<BogoOfferController>();

    if(Get.currentRoute.startsWith(RouteHelper.bogoOffer)) {
      bogoOfferController.getBogoOfferList(offset: '1');
    }

    final int? id = int.tryParse(dataId?.toString() ?? '');
    if(id == null) {
      return;
    }

    /// Keeps an open offer-details screen in step with the admin's decision, so its
    /// status pill and action buttons change without the vendor reopening it.
    bogoOfferController.syncBogoOffer(id);

    /// An admin invitation is raised wherever the store is in the app; the helper
    /// reads the offer back first and stays quiet for anything else.
    BogoOfferActionHelper.showAdminRequestForOffer(id);
  }

  /// Keeps an open happy hour list or details screen in step with the admin's
  /// decision, so its status pill and action buttons change without the store
  /// reopening the screen.
  static void _refreshHappyHour(dynamic dataId) {
    if(!Get.find<AuthController>().isLoggedIn() || !Get.currentRoute.startsWith(RouteHelper.happyHour)) {
      return;
    }

    final int? id = int.tryParse(dataId?.toString() ?? '');
    if(id == null) {
      return;
    }

    Get.find<HappyHourController>().syncHappyHour(id);
  }

  /// Keeps a loaded prescription request list or details screen in step with the push, and
  /// announces a newly assigned request wherever the store is in the app.
  static void _refreshPrescriptionRequest(Map<String, dynamic> data) {
    if(!Get.find<AuthController>().isLoggedIn()) {
      return;
    }

    final PrescriptionRequestController prescriptionRequestController = Get.find<PrescriptionRequestController>();
    final int? id = _asId(data['prescription_request_id']) ?? _asId(data['data_id']);

    if(prescriptionRequestController.requestList != null) {
      prescriptionRequestController.getRequestList(offset: 1);
    }
    if(id == null) {
      customPrint('====> Prescription sheet | skipped: the push has no request id');
      return;
    }
    if(prescriptionRequestController.requestDetails?.id == id) {
      prescriptionRequestController.getRequestDetails(id, reload: false);
    }
    // Only an admin assigning a request to this store opens the sheet; a customer's new request just refreshes.
    if(data['type'] == 'prescription_store_assign') {
      _showPrescriptionAssigned(id, _asId(data['store_id']), data['title']?.toString(), data['body']?.toString());
    }
  }

  /// Same guards as the BOGO invitation sheet: a live context, not already reading this
  /// request, and nothing else already asking for an answer.
  /// Requests that arrived while a request sheet was open; each shows once the one before closes.
  static final List<({int id, int? storeId, String? title, String? body})> _queuedAssigned = [];
  static bool _isAssignedSheetOpen = false;

  static void _showPrescriptionAssigned(int id, int? storeId, String? title, String? body) {
    final BuildContext? context = Get.context;
    if(context == null || !context.mounted) {
      customPrint('====> Prescription sheet | request: $id | skipped: no live context');
      return;
    }
    if(Get.currentRoute.startsWith(RouteHelper.prescriptionRequestDetails) && Get.parameters['id'] == id.toString()) {
      customPrint('====> Prescription sheet | request: $id | skipped: its details are already open');
      return;
    }
    if(_isAssignedSheetOpen) {
      customPrint('====> Prescription sheet | request: $id | queued: another request sheet is open');
      if(!_queuedAssigned.any((queued) => queued.id == id)) {
        _queuedAssigned.add((id: id, storeId: storeId, title: title, body: body));
      }
      return;
    }
    if((Get.isDialogOpen ?? false) || (Get.isBottomSheetOpen ?? false)) {
      customPrint('====> Prescription sheet | request: $id | skipped: dialog ${Get.isDialogOpen} / bottom sheet ${Get.isBottomSheetOpen} open');
      return;
    }
    customPrint('====> Prescription sheet | request: $id | showing on ${Get.currentRoute}');
    _isAssignedSheetOpen = true;
    showCustomBottomSheet(child: PrescriptionAssignedBottomSheetWidget(requestId: id, storeId: storeId, title: title, body: body)).whenComplete(() {
      _isAssignedSheetOpen = false;
      if(_queuedAssigned.isNotEmpty) {
        final next = _queuedAssigned.removeAt(0);
        WidgetsBinding.instance.addPostFrameCallback((_) => _showPrescriptionAssigned(next.id, next.storeId, next.title, next.body));
      }
    });
  }

  /// The notification the app was launched from, when this app drew it itself.
  ///
  /// There are two notifications that can sit in the tray and they are read in
  /// two different places. Firebase's own — the one Android draws from a
  /// message's `notification` block — comes back from `getInitialMessage()`.
  /// But every message that lands while the app is on screen is drawn by
  /// [showNotification] through flutter_local_notifications, and that one is
  /// Firebase's only by origin: tapping it after the app has been killed
  /// launches the app with no Firebase involvement at all, so
  /// `getInitialMessage()` answers null and the payload is only here.
  ///
  /// This is also why the tap worked while the app was running. A tap on a live
  /// app reaches `onDidReceiveNotificationResponse`; the launch tap never does,
  /// and nothing read these details, so the payload was dropped and the splash
  /// screen routed as though no notification had been tapped.
  static Future<NotificationBodyModel?> getLaunchNotification(FlutterLocalNotificationsPlugin fln) async {
    try {
      final NotificationAppLaunchDetails? details = await fln.getNotificationAppLaunchDetails();
      if(details == null || !details.didNotificationLaunchApp) {
        return null;
      }

      final String? payload = details.notificationResponse?.payload;
      if(payload == null || payload.isEmpty) {
        return null;
      }

      debugPrint('====> Launch local notification payload: $payload');
      return NotificationBodyModel.fromJson(jsonDecode(payload));
    } catch(e) {
      debugPrint('====> Launch local notification failed: $e');
      return null;
    }
  }

  /// An id arrives as an int, as a quoted string, or not at all.
  ///
  /// A missing one must never throw. main() converts the launch notification
  /// inside a silent `catch`, so an exception here is indistinguishable from
  /// "no notification arrived" — the body comes out null and the splash screen
  /// runs its default routing, dropping the vendor on the dashboard instead of
  /// the screen they tapped. `int.tryParse` takes a non-nullable String, so
  /// handing it a missing key is exactly that exception.
  static int? _asId(dynamic value) {
    if(value is int) return value;
    if(value is double) return value.toInt();
    return int.tryParse(value?.toString() ?? '');
  }

  /// [fallbackId] names a notification the server sent no `notification_id` for (the FCM message id, or
  /// a one-off id for a banner drawn here), so a later start can tell it from another one of the same
  /// kind instead of dropping its tap as a replay.
  static NotificationBodyModel convertNotification(Map<String, dynamic> data, {String? fallbackId}) {
    final String? notificationId = data['notification_id']?.toString();
    return _convertNotification(data)
      ..notificationId = (notificationId?.isEmpty ?? true) ? fallbackId : notificationId
      ..storeId = _asId(data['store_id']);
  }

  /// Android keeps a tapped notification on the activity and the task, so a later start with no new
  /// tap can report it again. Each notification may route only once, whichever way it was first opened.
  /// Returns false when it has already been opened.
  static Future<bool> markNotificationOpened(NotificationBodyModel body) async {
    final String key = body.notificationId ?? jsonEncode(body.toJson());
    final SharedPreferences preferences = await SharedPreferences.getInstance();
    final List<String> opened = preferences.getStringList(_openedNotificationsKey) ?? [];
    if(opened.contains(key)) {
      return false;
    }
    opened.add(key);
    await preferences.setStringList(_openedNotificationsKey, opened.length > _openedNotificationsLimit ? opened.sublist(opened.length - _openedNotificationsLimit) : opened);
    return true;
  }

  static const String _openedNotificationsKey = 'opened_notification_ids';
  static const int _openedNotificationsLimit = 100;

  static NotificationBodyModel _convertNotification(Map<String, dynamic> data) {
    final String type = data['type']?.toString() ?? '';

    switch (type) {
      case 'advertisement':
        return NotificationBodyModel(notificationType: NotificationType.advertisement, advertisementId: _asId(data['advertisement_id']));
      case 'block':
        return NotificationBodyModel(notificationType: NotificationType.block);
      case 'unblock':
        return NotificationBodyModel(notificationType: NotificationType.unblock);
      case 'withdraw':
        return NotificationBodyModel(notificationType: NotificationType.withdraw);
      case 'product_approve':
        return NotificationBodyModel(notificationType: NotificationType.product_approve);
      case 'product_rejected':
      return NotificationBodyModel(notificationType: NotificationType.product_rejected);
      case 'store_approved':
        return NotificationBodyModel(notificationType: NotificationType.store_approved);
      case 'campaign':
        return NotificationBodyModel(notificationType: NotificationType.campaign, campaignId: _asId(data['data_id']));
      case 'happy_hour':
        return NotificationBodyModel(notificationType: NotificationType.happy_hour, happyHourId: _asId(data['data_id'] ?? data['happy_hour_id']));
      case 'bogo_offer':
        return NotificationBodyModel(notificationType: NotificationType.bogo_offer, bogoOfferId: _asId(data['data_id'] ?? data['bogo_offer_id']));
      case 'prescription_request':
      case 'prescription_store_assign':
        return NotificationBodyModel(
          notificationType: NotificationType.prescription_request,
          prescriptionRequestId: _asId(data['prescription_request_id']) ?? _asId(data['data_id']),
          prescriptionStatus: data['prescription_status']?.toString(),
        );
      case 'subscription':
      return NotificationBodyModel(notificationType: NotificationType.subscription);
      case 'new_order':
      case 'New order placed':
      case 'order_status':
      case 'trip_status': // rental: order_id is the trip id
        return _handleOrderNotification(data);
      case 'message':
        return _handleMessageNotification(data);
      case 'service_booking':
        return _handleServiceBookingNotification(data);
      case 'custom_service_request':
        return _handleCustomServiceNotification(data, NotificationType.custom_service_request);
      case 'custom_service_bid_selected':
        return _handleCustomServiceNotification(data, NotificationType.custom_service_bid_selected);
      case 'custom_service_bid_denied':
        return _handleCustomServiceNotification(data, NotificationType.custom_service_bid_denied);
      default:
        /// An offer raises more than one kind of notification — a join approved,
        /// a resubmission acknowledged, an enrolment removed — and each can carry
        /// a longer type than the plain `bogo_offer` / `happy_hour` matched above.
        /// Falling through to `general` sends the vendor to the notification list
        /// rather than the offer, so anything naming one of these features routes
        /// to it and reads its id from the same key the plain type uses.
        if(type.contains('bogo')) {
          return NotificationBodyModel(
            notificationType: NotificationType.bogo_offer,
            bogoOfferId: _asId(data['data_id'] ?? data['bogo_offer_id']),
          );
        }
        if(type.contains('happy_hour')) {
          return NotificationBodyModel(
            notificationType: NotificationType.happy_hour,
            happyHourId: _asId(data['data_id'] ?? data['happy_hour_id']),
          );
        }
        return NotificationBodyModel(notificationType: NotificationType.general);
    }
  }

  static NotificationBodyModel _handleOrderNotification(Map<String, dynamic> data) {
    final orderId = data['order_id'];
    return NotificationBodyModel(
      orderId: _asId(orderId) ?? 0,
      notificationType: _isCustomServiceOrder(data) ? NotificationType.custom_service_bid_selected : NotificationType.order,
    );
  }

  /// A service bid the customer approved arrives as new_order, but its id is the custom request's, not a booking's.
  static bool _isCustomServiceOrder(Map<String, dynamic> data) {
    return data['order_type'] == 'bid_approved' || data['order_type'] == 'custom_service';
  }

  static NotificationBodyModel _handleServiceBookingNotification(Map<String, dynamic> data) {
    final orderId = data['order_id'];
    return NotificationBodyModel(
      orderId: _asId(orderId) ?? 0,
      notificationType: NotificationType.service_booking,
    );
  }

  static NotificationBodyModel _handleCustomServiceNotification(Map<String, dynamic> data, NotificationType type) {
    final orderId = data['order_id'];
    return NotificationBodyModel(
      orderId: _asId(orderId) ?? 0,
      notificationType: type,
    );
  }

  static NotificationBodyModel _handleMessageNotification(Map<String, dynamic> data) {
    final orderId = data['order_id'];
    final conversationId = data['conversation_id'];
    final senderType = data['sender_type'];

    return NotificationBodyModel(
      orderId: _asId(orderId),
      conversationId: _asId(conversationId),
      notificationType: NotificationType.message,
      type: senderType == AppConstants.deliveryMan ? AppConstants.deliveryMan : AppConstants.customer,
    );
  }

}


final AudioPlayer _audioPlayer = AudioPlayer();

/// Background FCM message handler
@pragma('vm:entry-point')
Future<dynamic> myBackgroundMessageHandler(RemoteMessage message) async {
  WidgetsFlutterBinding.ensureInitialized();
  customPrint("onBackground: ${message.data}");

  NotificationBodyModel notificationBody = NotificationHelper.convertNotification(message.data);

  if(notificationBody.notificationType == NotificationType.order) {

    FlutterForegroundTask.initCommunicationPort();
    await _initService();
    await _startService(notificationBody.orderId.toString());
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
Future<ServiceRequestResult> _startService(String? orderId) async {
  if (await FlutterForegroundTask.isRunningService) {
    return FlutterForegroundTask.restartService();
  } else {
    return FlutterForegroundTask.startService(
      serviceId: 256,
      notificationTitle: 'You got a new order ($orderId)',
      notificationText: 'Open app and check order details.',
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