import 'package:sixam_mart_store/features/provider_profile/controllers/provider_profile_controller.dart';
import 'package:sixam_mart_store/api/api_client.dart';
import 'dart:async';
import 'dart:convert';

import 'package:dart_pusher_channels/dart_pusher_channels.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:get/get.dart';
import 'package:sixam_mart_store/common/models/config_model.dart';
import 'package:sixam_mart_store/features/auth/controllers/auth_controller.dart';
import 'package:sixam_mart_store/features/profile/controllers/profile_controller.dart';
import 'package:sixam_mart_store/features/rental_module/profile/controllers/taxi_profile_controller.dart';
import 'package:sixam_mart_store/features/splash/controllers/splash_controller.dart';
import 'package:sixam_mart_store/helper/custom_print_helper.dart';
import 'package:sixam_mart_store/helper/notification_helper.dart';
import 'package:sixam_mart_store/util/app_constants.dart';

class PusherHelper {

  static PusherChannelsClient? _notificationClient;
  static Uri? _notificationSocketUri;

  static Future<void> connectNotificationSocket() async {
    final String? notificationChannel = _notificationChannel();
    final PusherChannelsOptions? options = _notificationSocketOptions();
    if(options == null) {
      customPrint('====> Reverb skipped: server /config not loaded yet, or websocket off/incomplete');
    }
    // Rebuild once the server's address differs from the one this socket dialled.
    if(_notificationClient != null && _notificationSocketUri != options?.uri) {
      disconnectNotificationSocket();
    }
    if(_notificationClient != null) {
      customPrint('====> Reverb already connected: $_notificationSocketUri');
      return;
    }
    if(!GetPlatform.isMobile) {
      customPrint('====> Reverb skipped: not a mobile platform');
      return;
    }
    if(notificationChannel == null) {
      final AuthController authController = Get.find<AuthController>();
      customPrint('====> Reverb skipped: no channel yet | logged in: ${authController.isLoggedIn()}'
          ' | user type: "${authController.getUserType()}" | module: "${authController.getModuleType()}"'
          ' | vendor id: ${_vendorId()} | employee id: ${_employeeId()} (profile not loaded yet?)');
      return;
    }
    if(options == null) {
      return;
    }

    late final PusherChannelsClient client;
    client = PusherChannelsClient.websocket(
      options: options,
      connectionErrorHandler: (exception, trace, refresh) {
        customPrint('====> Reverb connection failed (${options.uri}): $exception');
        // Rebuilt instead of refreshed, so a retry always dials the latest /config address.
        Future.delayed(const Duration(seconds: 5), () {
          if(_notificationClient == client) {
            disconnectNotificationSocket();
            connectNotificationSocket();
          }
        });
      },
    );

    final PrivateChannel channel = _privateChannel(client, notificationChannel);
    channel.bind('notification').listen((event) {
      final Map<String, dynamic>? payload = _decodeEventData(event.data);
      if(payload != null) {
        NotificationHelper.handleForegroundMessage(RemoteMessage(data: payload));
      }
    });
    // A dropped connection loses every subscription until the next one is confirmed.
    client.lifecycleStream.listen((state) {
      if(state != PusherChannelsClientLifeCycleState.establishedConnection) {
        for(final _TrackedChannel tracked in _trackedChannels) {
          tracked.isSubscribed = false;
        }
      }
    });
    // Subscriptions do not survive a reconnect, so every new connection subscribes again.
    client.onConnectionEstablished.listen((_) {
      channel.subscribeIfNotUnsubscribed();
      for(final _TrackedChannel tracked in _trackedChannels) {
        tracked.channel?.subscribeIfNotUnsubscribed();
      }
    });

    _notificationClient = client;
    _notificationSocketUri = options.uri;
    _trackedChannels.forEach(_bindTrackedChannel);
    customPrint('====> Reverb connecting: ${options.uri} | channel: $notificationChannel');
    await client.connect();
  }

  // Closing the socket empties the channel at once, so the server switches this vendor to FCM.
  static void disconnectNotificationSocket() {
    if(_notificationClient != null) {
      customPrint('====> Reverb disconnected');
    }
    _trackedChannels.forEach(_releaseTrackedChannel);
    _notificationClient?.dispose();
    _notificationClient = null;
    _notificationSocketUri = null;
  }

  static final _TrackedChannel _conversation = _TrackedChannel('message.sent');
  static final _TrackedChannel _chatList = _TrackedChannel('chat-list.updated');
  static final List<_TrackedChannel> _trackedChannels = [_conversation, _chatList];

  static void subscribeConversation(int conversationId, void Function(Map<String, dynamic>) onMessage) {
    if(!_isOwner()) {
      customPrint('====> Reverb chat skipped for conversation $conversationId: staff login, chat stays on the API');
      return;
    }
    _trackChannel(_conversation, 'private-conversation.$conversationId', onMessage);
  }

  static void unsubscribeConversation() => _untrackChannel(_conversation);

  static void subscribeChatList(void Function(Map<String, dynamic>) onUpdate) {
    final int? vendorId = _vendorId();
    if(!_isOwner() || vendorId == null) {
      customPrint('====> Reverb chat list skipped: ${_isOwner() ? 'vendor id not loaded' : 'staff login, chat stays on the API'}');
      return;
    }
    _trackChannel(_chatList, 'private-chat-list.vendor.$vendorId', onUpdate);
  }

  static void unsubscribeChatList() => _untrackChannel(_chatList);

  /// True while this thread's channel is subscribed, so its `message.sent` frames are arriving.
  static bool isConversationLive(Object? conversationId) => _isLive(_conversation, 'private-conversation.$conversationId');

  /// True while the inbox channel is subscribed, so its `chat-list.updated` frames are arriving.
  static bool get isChatListLive => _chatList.name != null && _isLive(_chatList, _chatList.name!);

  static bool _isLive(_TrackedChannel tracked, String channelName) {
    return tracked.name == channelName && tracked.isSubscribed;
  }

  static void endSocketSession() {
    _trackedChannels.forEach(_untrackChannel);
    disconnectNotificationSocket();
  }

  /// An owner listens on the store's vendor channel. Staff have their own id space and
  /// their own channel, and the server refuses each of them the other's.
  static String? _notificationChannel() {
    final AuthController authController = Get.find<AuthController>();
    if(!authController.isLoggedIn()) {
      return null;
    }
    if(_isOwner()) {
      final int? vendorId = _vendorId();
      return vendorId != null ? 'private-notifications.vendor.$vendorId' : null;
    }
    if(authController.getUserType() == 'employee') {
      final int? employeeId = _employeeId();
      return employeeId != null ? 'private-notifications.employee.$employeeId' : null;
    }
    return null;
  }

  /// The guide documents the chat channels for the vendor only, so staff chat stays on the API.
  static bool _isOwner() => Get.find<AuthController>().getUserType() == 'owner';

  static int? _employeeId() {
    if(Get.find<AuthController>().getModuleType() == 'rental') {
      return Get.find<TaxiProfileController>().profileModel?.employeeInfo?.id;
    }
    return Get.find<ProfileController>().profileModel?.employeeInfo?.id;
  }

  /// The channel id is `vendors.id`, which is the id the profile endpoint returns.
  static int? _vendorId() {
    // Business level loads `business/profile`, not the store profile; its id is the vendor's.
    if(Get.find<ApiClient>().storeId == null) {
      return Get.find<ProviderProfileController>().providerProfile?.id;
    }
    if(Get.find<AuthController>().getModuleType() == 'rental') {
      return Get.find<TaxiProfileController>().profileModel?.id;
    }
    return Get.find<ProfileController>().profileModel?.id;
  }

  static void _trackChannel(_TrackedChannel tracked, String channelName, void Function(Map<String, dynamic>) onEvent) {
    if(tracked.name == channelName) {
      tracked.onEvent = onEvent;
      return;
    }
    _untrackChannel(tracked);
    tracked.name = channelName;
    tracked.onEvent = onEvent;
    _bindTrackedChannel(tracked);
  }

  static void _untrackChannel(_TrackedChannel tracked) {
    if(tracked.name != null) {
      customPrint('====> Reverb unsubscribed: ${tracked.name}');
    }
    tracked.channel?.unsubscribe();
    _releaseTrackedChannel(tracked);
    tracked.name = null;
    tracked.onEvent = null;
  }

  // The channel name outlives a reconnect, so a rebuilt socket rejoins it on its own.
  static void _bindTrackedChannel(_TrackedChannel tracked) {
    final PusherChannelsClient? client = _notificationClient;
    final String? channelName = tracked.name;
    if(client == null || channelName == null) {
      if(channelName != null) {
        customPrint('====> Reverb $channelName waiting: socket not connected, joins when it connects');
      }
      return;
    }
    customPrint('====> Reverb subscribing: $channelName');
    final PrivateChannel channel = _privateChannel(client, channelName);
    tracked.events = channel.bind(tracked.eventName).listen((event) {
      customPrint('====> Reverb ${tracked.eventName} | $channelName');
      final Map<String, dynamic>? frame = _decodeEventData(event.data);
      if(frame != null) {
        tracked.onEvent?.call(frame);
      }
    });
    tracked.succeeded = channel.whenSubscriptionSucceeded().listen((_) => tracked.isSubscribed = true);
    channel.subscribe();
    tracked.channel = channel;
  }

  static void _releaseTrackedChannel(_TrackedChannel tracked) {
    tracked.events?.cancel();
    tracked.events = null;
    tracked.succeeded?.cancel();
    tracked.succeeded = null;
    tracked.isSubscribed = false;
    tracked.channel = null;
  }

  static PrivateChannel _privateChannel(PusherChannelsClient client, String channelName) {
    final PrivateChannel channel = client.privateChannel(channelName, authorizationDelegate:
      EndpointAuthorizableChannelTokenAuthorizationDelegate.forPrivateChannel(
        authorizationEndpoint: Uri.parse('${AppConstants.baseUrl}${AppConstants.notificationSocketAuthUri}'),
        headers: {
          'Accept': 'application/json',
          'Authorization': 'Bearer ${Get.find<AuthController>().getUserToken()}',
          // The same endpoint authorises owner and staff, told apart by this header.
          'vendorType': Get.find<AuthController>().getUserType(),
        },
        onAuthFailed: (exception, trace) {
          customPrint('====> Reverb auth failed for $channelName: $exception');
        },
      ),
    );
    channel.whenSubscriptionSucceeded().listen((_) {
      customPrint('====> Reverb subscribed: $channelName');
    });
    return channel;
  }

  static Map<String, dynamic>? _decodeEventData(dynamic data) {
    try {
      return Map<String, dynamic>.from(data is String ? jsonDecode(data) : data);
    } catch (exception) {
      customPrint('====> Reverb frame ignored, not a JSON object: $exception');
      return null;
    }
  }

  static PusherChannelsOptions? _notificationSocketOptions() {
    final ConfigModel? config = Get.find<SplashController>().configModel;
    final String? url = config?.websocketUrl;
    final String? key = config?.webSocketKey;
    if(!(config?.websocketEnabled ?? false) || url == null || url.isEmpty || key == null || key.isEmpty) {
      return null;
    }
    // An explicit scheme on the URL wins over `websocket_scheme`, which older servers sent as null.
    final String? urlScheme = RegExp(r'^(wss?|https?)://').firstMatch(url)?.group(1);
    final bool secure = urlScheme != null ? (urlScheme == 'wss' || urlScheme == 'https') : config!.webSocketScheme == 'https';
    return PusherChannelsOptions.fromHost(
      scheme: secure ? 'wss' : 'ws',
      host: url.replaceFirst(RegExp(r'^(wss?|https?)://'), '').replaceFirst(RegExp(r'/$'), ''),
      key: key,
      port: config!.webSocketPort,
    );
  }

}

class _TrackedChannel {
  final String eventName;
  String? name;
  void Function(Map<String, dynamic>)? onEvent;
  PrivateChannel? channel;
  StreamSubscription<ChannelReadEvent>? events;
  StreamSubscription<ChannelReadEvent>? succeeded;
  bool isSubscribed = false;

  _TrackedChannel(this.eventName);
}
