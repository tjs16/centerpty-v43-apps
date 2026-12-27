import 'dart:async';
import 'dart:convert';
import 'dart:developer';

import 'package:dart_pusher_channels/dart_pusher_channels.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:sixam_mart_delivery/common/models/config_model.dart';
import 'package:sixam_mart_delivery/features/auth/controllers/auth_controller.dart';
import 'package:sixam_mart_delivery/features/profile/controllers/profile_controller.dart';
import 'package:sixam_mart_delivery/features/splash/controllers/splash_controller.dart';
import 'package:sixam_mart_delivery/helper/custom_print_helper.dart';
import 'package:sixam_mart_delivery/helper/notification_helper.dart';
import 'package:sixam_mart_delivery/features/address/domain/models/record_location_body_model.dart';
import 'package:sixam_mart_delivery/util/app_constants.dart';


class PusherHelper{

  /// The one socket. The notification and chat channels, the ride channels and the location channel
  /// all ride on it: two clients held two connections per driver to the same Reverb app.
  static PusherChannelsClient?  pusherClient;
  static Uri? _socketUri;

  /// The wait before the next connect attempt after a failed one: doubled on every failure up to
  /// [_reconnectMaxDelay], and back to [_reconnectMinDelay] once a connection is established.
  ///
  /// Every error used to call `refresh()` at once, so with Reverb down the driver dialled it about
  /// once a second for the whole shift, about 600 attempts in a ten minute outage.
  static const Duration _reconnectMinDelay = Duration(seconds: 1);
  static const Duration _reconnectMaxDelay = Duration(seconds: 60);
  static Duration _reconnectDelay = _reconnectMinDelay;
  /// The one pending retry: an error while it waits does not start another.
  static Timer? _reconnectTimer;

  static Future<void> connectNotificationSocket() async {
    final int? deliveryManId = _deliveryManId();
    if(!GetPlatform.isMobile || !Get.find<AuthController>().isLoggedIn() || deliveryManId == null) {
      return;
    }
    // Dialled here when nothing else has, and rebuilt once the server's address differs from the one it dialled.
    final Future<void>? dialling = _openSocket();
    if(pusherClient == null) {
      return;
    }

    // A RideShare driver is a delivery man on the server, so both modes listen on this one channel.
    _trackChannel(_notifications, 'private-notifications.deliveryman.$deliveryManId', (payload) {
      NotificationHelper.handleForegroundMessage(RemoteMessage(data: payload));
    });
    // The chat channels left the socket with the notification channel, and come back with it.
    _trackedChannels.where((_TrackedChannel tracked) => tracked.channel == null).forEach(_bindTrackedChannel);
    await dialling;
  }

  /// Takes the notification channel, and the chat channels with it, off the socket.
  ///
  /// An emptied channel is what switches this delivery man to FCM on the server, so the background
  /// new-order alarm keeps working. The socket itself stays: the ride channels and the location fixes
  /// carry on over it in the background, as they did when they had a socket of their own.
  static void disconnectNotificationSocket() {
    _untrackChannel(_notifications);
    for(final _TrackedChannel tracked in _trackedChannels) {
      tracked.channel?.unsubscribe();
      _releaseTrackedChannel(tracked);
    }
  }

  static final _TrackedChannel _notifications = _TrackedChannel('notification');
  static final _TrackedChannel _conversation = _TrackedChannel('message.sent');
  static final _TrackedChannel _chatList = _TrackedChannel('chat-list.updated');
  /// The notification channel first: the chat channels only bind once it has.
  static final List<_TrackedChannel> _trackedChannels = [_notifications, _conversation, _chatList];

  static void subscribeConversation(int conversationId, void Function(Map<String, dynamic>) onMessage) {
    _trackChannel(_conversation, 'private-conversation.$conversationId', onMessage);
  }

  static void unsubscribeConversation() => _untrackChannel(_conversation);

  static void subscribeChatList(void Function(Map<String, dynamic>) onUpdate) {
    final int? deliveryManId = _deliveryManId();
    if(deliveryManId != null) {
      _trackChannel(_chatList, 'private-chat-list.deliveryman.$deliveryManId', onUpdate);
    }
  }

  static void unsubscribeChatList() => _untrackChannel(_chatList);

  /// True while this thread's channel is subscribed, so its `message.sent` frames are arriving.
  static bool isConversationLive(Object? conversationId) => _isLive(_conversation, 'private-conversation.$conversationId');

  /// True while the inbox channel is subscribed, so its `chat-list.updated` frames are arriving.
  static bool get isChatListLive => _chatList.name != null && _isLive(_chatList, _chatList.name!);

  static bool _isLive(_TrackedChannel tracked, String channelName) {
    return tracked.name == channelName && tracked.isSubscribed;
  }

  /// Signing out closes the socket with every channel on it; the next sign-in dials a new one.
  static void endSocketSession() {
    _trackedChannels.forEach(_untrackChannel);
    _closeSocket();
  }

  /// The channel id is `delivery_men.id`, which is the id the profile endpoint returns.
  static int? _deliveryManId() => Get.find<ProfileController>().profileModel?.id;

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
    final PusherChannelsClient? client = pusherClient;
    final String? channelName = tracked.name;
    // Chat channels go with the notification channel: off the socket while the app is in the background.
    if(client == null || channelName == null || tracked.channel != null
        || (tracked != _notifications && _notifications.channel == null)) {
      return;
    }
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
    // A new instance each time: the socket outlives the app going to the background, and the one
    // cached then was unsubscribed.
    final PrivateChannel channel = client.privateChannel(channelName, forceCreateNewInstance: true, authorizationDelegate: _DeliveryManAuthorizationDelegate(
      onAuthFailed: (exception, trace) {
        customPrint('====> Reverb auth failed for $channelName: $exception');
      },
    ));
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

  static PusherChannelsOptions? _socketOptions() {
    final ConfigModel? config = Get.find<SplashController>().configModel;
    final String? url = config?.webSocketUri;
    final String? key = config?.webSocketKey;
    if(!(config?.webSocketStatus ?? false) || url == null || url.isEmpty || key == null || key.isEmpty) {
      return null;
    }
    return PusherChannelsOptions.fromHost(
      scheme: config!.websocketScheme == 'https' ? 'wss' : 'ws',
      host: url.replaceFirst(RegExp(r'^wss?://'), '').replaceFirst(RegExp(r'/$'), ''),
      key: key,
      port: int.tryParse(config.webSocketPort ?? '') ?? (config.websocketScheme == 'https' ? 443 : 6001),
    );
  }


  /// Ride share trip state channels.

  static Future<void> initializePusher() async{
    final Future<void>? dialling = _openSocket();
    if(dialling == null) {
      return;
    }
    await dialling;

    final String? pusherChannelId = pusherClient?.channelsManager.channelsConnectionDelegate.socketId;
    if (kDebugMode) {
      debugPrint("Pusher connection Status ====> ${pusherChannelId == null ? 'no socket id, nothing will be delivered' : 'Connected, socket $pusherChannelId'}");
    }
    if(pusherChannelId != null){
      Get.find<SplashController>().setPusherStatus('Connected');
    }
  }

  /// Builds the socket and starts dialling it. Null when a socket to the server's current address is
  /// already there, or /config has no websocket to dial.
  static Future<void>? _openSocket() {
    final PusherChannelsOptions? options = _socketOptions();
    if(options == null) {
      customPrint('====> Reverb skipped: server /config not loaded yet, or websocket off/incomplete');
      return null;
    }
    if(pusherClient != null && _socketUri == options.uri) {
      return null;
    }

    // Rebuilt once the server's address differs from the one this socket dialled. The location
    // channel comes back with the next fix.
    _closeSocket();

    late final PusherChannelsClient client;
    client = PusherChannelsClient.websocket(
      options: options,
      connectionErrorHandler: (exception, trace, refresh) async {
        if(!identical(pusherClient, client)) {
          return;
        }
        log('=================$exception');
        Get.find<SplashController>().setPusherStatus('Disconnected');
        _scheduleReconnect(refresh);
      },
    );
    pusherClient = client;
    _socketUri = options.uri;

    client.lifecycleStream.listen((PusherChannelsClientLifeCycleState state) {
      if(!identical(pusherClient, client)) {
        return;
      }
      final bool isConnected = state == PusherChannelsClientLifeCycleState.establishedConnection;
      if (kDebugMode) {
        debugPrint("Pusher lifecycle ====> ${state.name}");
      }
      // A `pusher:error` frame alone leaves the socket, and its subscriptions, in place, so the
      // status stays what it was.
      if(state == PusherChannelsClientLifeCycleState.gotPusherError) {
        return;
      }
      Get.find<SplashController>().setPusherStatus(isConnected ? 'Connected' : 'Disconnected');
      // A dropped connection loses every subscription, though the library still reads `subscribed`.
      if(!isConnected) {
        for(final _TrackedChannel tracked in _trackedChannels) {
          tracked.isSubscribed = false;
        }
        for(final _RideChannel ride in _rideChannels.values) {
          if(ride.client == client) {
            ride.isSubscribed = false;
          }
        }
      }
    });
    client.eventStream.listen((event) {
      if(!identical(pusherClient, client) || event.name != 'pusher:error') {
        return;
      }
      if (kDebugMode) {
        debugPrint("Pusher error ====> ${event.rootObject}");
      }
      if (_decodeEventData(event.rootObject['data'])?['code'] == 4301) {
        customPrint('====> Reverb refuses client events (4301): the socket carrier is off for '
            'this session, every fix goes by http. Enable `allow_client_messages` for this app '
            'and restart reverb.');
      }
    });
    // Subscriptions do not survive a reconnect, so every new connection subscribes every channel again.
    client.onConnectionEstablished.listen((_) {
      if(!identical(pusherClient, client)) {
        return;
      }
      _cancelReconnect();
      for(final _TrackedChannel tracked in _trackedChannels) {
        tracked.channel?.subscribeIfNotUnsubscribed();
      }
      for(final _RideChannel ride in _rideChannels.values) {
        if(ride.client == client) {
          ride.channel.subscribeIfNotUnsubscribed();
        }
      }
    });

    _trackedChannels.forEach(_bindTrackedChannel);
    customPrint('====> Reverb connecting: ${options.uri}');
    return client.connect();
  }

  /// Runs [refresh] after the current backoff delay, then doubles the delay up to [_reconnectMaxDelay].
  static void _scheduleReconnect(void Function() refresh) {
    if(_reconnectTimer?.isActive ?? false) {
      return;
    }
    final Duration delay = _reconnectDelay;
    final Duration doubled = delay * 2;
    _reconnectDelay = doubled > _reconnectMaxDelay ? _reconnectMaxDelay : doubled;
    customPrint('====> Reverb reconnecting in ${delay.inSeconds}s');
    _reconnectTimer = Timer(delay, () {
      _reconnectTimer = null;
      refresh();
    });
  }

  /// Drops the pending retry and starts the next outage from [_reconnectMinDelay] again.
  static void _cancelReconnect() {
    _reconnectTimer?.cancel();
    _reconnectTimer = null;
    _reconnectDelay = _reconnectMinDelay;
  }

  /// Disposes the socket. The chat channels keep their names, so a new socket rejoins them; the ride
  /// channels are forgotten, and [_openSocket] carries over the ones it needs.
  static void _closeSocket() {
    // A retry left pending would dial the disposed client again.
    _cancelReconnect();
    if(pusherClient != null) {
      customPrint('====> Reverb disconnected');
      // The disposed client reports nothing more, and the location dispatcher reads this flag.
      Get.find<SplashController>().setPusherStatus('Disconnected');
    }
    _trackedChannels.forEach(_releaseTrackedChannel);
    for(final _RideChannel ride in _rideChannels.values) {
      ride.events?.cancel();
      ride.succeeded?.cancel();
    }
    _rideChannels.clear();
    pusherClient?.dispose();
    pusherClient = null;
    _socketUri = null;
  }

  /// Every ride channel by name, so a new connection of its client can subscribe it again, and a
  /// trip's channels can be dropped once the trip is over.
  static final Map<String, _RideChannel> _rideChannels = {};

  /// How long a new trip channel is kept whatever the lists say: a list read sent before the request
  /// arrived can answer after it, without it.
  static const Duration _tripChannelGrace = Duration(seconds: 30);

  /// Unsubscribes the channels of every trip not in [liveTripIds].
  ///
  /// A trip's channels used to stay for the rest of the shift once it had been listed, one auth call
  /// each, and their handlers refetched both lists whenever a stray event arrived for a long-dead trip.
  /// Called with the pending and ongoing lists, and the ride on screen.
  static void retainTripChannels(Iterable<String> liveTripIds) {
    final Set<String> live = liveTripIds.toSet();
    final DateTime now = DateTime.now();
    final Set<String> ended = {};
    final Set<String> recent = {};
    for(final _RideChannel ride in _rideChannels.values) {
      final String? tripId = ride.tripId;
      if(tripId == null || live.contains(tripId)) {
        continue;
      }
      (now.difference(ride.since) < _tripChannelGrace ? recent : ended).add(tripId);
    }
    ended.difference(recent).forEach(unsubscribeTrip);
  }

  /// Unsubscribes every channel of [tripId] and stops listening on them.
  static void unsubscribeTrip(String tripId) {
    _rideChannels.removeWhere((String channelName, _RideChannel ride) {
      if(ride.tripId != tripId) {
        return false;
      }
      ride.events?.cancel();
      ride.succeeded?.cancel();
      ride.channel.unsubscribe();
      customPrint('====> Reverb unsubscribed: $channelName');
      return true;
    });
  }

  /// [channelName] on [client], authorised on the ride endpoint. A new instance unless the registry
  /// holds this one, so a channel dropped earlier is not handed back in its `unsubscribed` state.
  static PrivateChannel _rideChannel(PusherChannelsClient client, String channelName) {
    return client.privateChannel(channelName, forceCreateNewInstance: _rideChannels[channelName]?.client != client, authorizationDelegate:
      EndpointAuthorizableChannelTokenAuthorizationDelegate.forPrivateChannel(
        authorizationEndpoint: Uri.parse('${AppConstants.baseUrl}${AppConstants.broadcastingAuthUrl}'),
        headers:  {
          "Accept": "application/json",
          "Authorization": "Bearer ${Get.find<AuthController>().getUserToken()}",
          "Access-Control-Allow-Origin": "*",
          'Access-Control-Allow-Methods':"PUT, GET, POST, DELETE, OPTIONS"
        },
      ));
  }


  /// Records [channel] in [_rideChannels]. It counts as subscribed only once `subscription_succeeded`
  /// arrives on the current connection, since the library's own status still reads `subscribed`
  /// after the socket has dropped.
  static _RideChannel _trackRideChannel(PrivateChannel channel, {String? tripId}) {
    final _RideChannel? known = _rideChannels[channel.name];
    if(known != null && known.channel == channel) {
      return known;
    }
    known?.events?.cancel();
    known?.succeeded?.cancel();
    final _RideChannel ride = _RideChannel(pusherClient!, channel, tripId);
    ride.succeeded = channel.whenSubscriptionSucceeded().listen((_) => ride.isSubscribed = true);
    _rideChannels[channel.name] = ride;
    return ride;
  }



  /// The trip's own events are not subscribed at all any more.
  ///
  /// A new request, a cancel by the customer, another driver taking the trip, and a payment landing
  /// all reach the driver on the notification channel, and by FCM when the app is off it. They took
  /// the same handlers there — `RideHelper.onNewRideRequest`, `onPassengerLeftTrip`, `onLegPaid` —
  /// so a connected socket meant each one ran twice, once per path, and the claim helpers existed
  /// only to swallow the second copy. The notification path is the single one now.
  ///
  /// `client-location-update` and `dm_location` stay: a position has no notification to ride on.




  void pusherDisconnectPusher(){
    // Or the pending retry would dial straight back in.
    _cancelReconnect();
    pusherClient?.disconnect();
  }


   /// Sends one fix on `private-user-location`.
   ///
   /// Takes the whole body rather than a few hand-picked fields of it: two forms of this payload
   /// existed side by side and drifted, which is how `zone_id` came to be sent over HTTP and not
   /// over the socket. [RecordLocationBodyModel.toWebSocketJson] is the one definition now.
   static Future<bool> recordLocationViaPusher(RecordLocationBodyModel body) async {
    /// The server now ignores a `client-location-update` carrying no token, silently, and a trigger
    /// answers nothing either way. Answered false here instead, so the fix falls back to http
    /// rather than being counted as sent — a send that did not happen must not move the send gate's
    /// anchor or the carrier's interval.
    if((body.token ?? '').isEmpty) {
      debugPrint('[location] no token on the socket body, falling back to recordLocation');
      return false;
    }

    final PusherChannelsClient? client = pusherClient;
    /// Only over a live connection. The old test, `status != null || status == 'Connected'`, was
    /// true for 'Disconnected' too, so with the socket down every fix waited out the 8 s
    /// subscription timeout before it went over HTTP.
    if (client != null && Get.find<SplashController>().pusherConnectionStatus == 'Connected'){
      final PrivateChannel recordLocationChannel = _rideChannel(client, 'private-user-location');

      /// Sent the moment the channel can carry it, rather than two seconds after being asked.
      ///
      /// A `Future.delayed(2s)` used to stand here, waiting out the subscription the way one waits
      /// out a kettle: every fix reached the server two seconds stale, and with a 2 s floor on the
      /// carrier that doubled the gap between reports. It also waited those two seconds on every
      /// fix for the rest of the shift, long after the channel was subscribed, and if the
      /// subscription took longer than two seconds the fix was dropped anyway.
      /// Asked of the tracked flag, not of `currentStatus`: that one still reads `subscribed` after a
      /// drop, so the fix went to a socket that had lost the channel, came back `true`, and the HTTP
      /// fallback never ran.
      final _RideChannel recordLocation = _trackRideChannel(recordLocationChannel);
      if(recordLocation.isSubscribed) {
        _triggerLocation(recordLocationChannel, body);
        return true;
      }

      recordLocationChannel.subscribeIfNotUnsubscribed();

      try {
        /// A refused channel never succeeds, and without a deadline this future would be held for
        /// the life of the app — one per fix.
        await recordLocationChannel.whenSubscriptionSucceeded().first
            .timeout(AppConstants.locationFixTimeout);
      } catch(e) {
        if (kDebugMode) {
          debugPrint("<<<<-------- Location update via websocket NOT sent, channel never subscribed: $e");
        }
        return false;
      }
      _triggerLocation(recordLocationChannel, body);
      return true;
    }

    return false;
  }

  static void _triggerLocation(PrivateChannel channel, RecordLocationBodyModel body) {
    final Map<String, dynamic> data = body.toWebSocketJson();
    if (kDebugMode) {
      /// The byte count is here because the socket server refuses a message over 10,000 bytes, and
      /// it refuses it with a `pusher:error` rather than by answering the trigger.
      debugPrint("<<<<-------- Location update via websocket ------->>>>> Lat: ${body.latitude} / Lon : ${body.longitude} / zone: ${body.zoneId} / points: ${body.points}");
    }
    channel.trigger(
      eventName: 'client-location-update',
      data: data,
    );
  }


}

/// A ride channel, the client it belongs to, and whether it is subscribed on that client's current connection.
class _RideChannel {
  final PusherChannelsClient client;
  final PrivateChannel channel;
  /// The trip this channel speaks for; null for the ones that live for the session.
  final String? tripId;
  final DateTime since = DateTime.now();
  /// What it listens for, so a rebuilt socket can bind it again. Null on the location channel, which only sends.
  StreamSubscription<ChannelReadEvent>? events;
  StreamSubscription<ChannelReadEvent>? succeeded;
  bool isSubscribed = false;

  _RideChannel(this.client, this.channel, this.tripId);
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

/// The delivery man endpoint reads the auth token from the request body, next to
/// `socket_id` and `channel_name`, which the stock token delegate cannot send.
class _DeliveryManAuthorizationDelegate implements EndpointAuthorizableChannelAuthorizationDelegate<PrivateChannelAuthorizationData> {
  @override
  final EndpointAuthFailedCallback? onAuthFailed;

  _DeliveryManAuthorizationDelegate({this.onAuthFailed});

  @override
  Future<PrivateChannelAuthorizationData> authorizationData(String socketId, String channelName) async {
    final Uri endpoint = Uri.parse('${AppConstants.baseUrl}${AppConstants.notificationSocketAuthUri}');
    final http.Response response = await http.post(
      endpoint,
      headers: {'Accept': 'application/json'},
      body: {
        'token': Get.find<AuthController>().getUserToken(),
        'socket_id': socketId,
        'channel_name': channelName,
      },
    );
    // 403: the channel id is not this delivery man's. 401: the token was not accepted.
    if(response.statusCode != 200) {
      throw Exception('Reverb auth ${response.statusCode} from $endpoint: ${response.body}');
    }
    final dynamic auth = jsonDecode(response.body)['auth'];
    if(auth is! String || auth.isEmpty) {
      throw Exception('Reverb auth response from $endpoint has no auth key: ${response.body}');
    }
    return PrivateChannelAuthorizationData(authKey: auth);
  }
}
