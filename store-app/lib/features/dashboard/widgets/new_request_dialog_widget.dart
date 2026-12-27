import 'dart:async';
import 'package:audioplayers/audioplayers.dart';
import 'package:sixam_mart_store/features/auth/controllers/auth_controller.dart';
import 'package:sixam_mart_store/features/home/controllers/provider_my_stores_controller.dart';
import 'package:sixam_mart_store/features/home/domain/models/provider_my_store_model.dart';
import 'package:sixam_mart_store/features/rental_module/trips/screens/trip_details_screen.dart';
import 'package:sixam_mart_store/helper/route_helper.dart';
import 'package:sixam_mart_store/util/app_constants.dart';
import 'package:sixam_mart_store/util/dimensions.dart';
import 'package:sixam_mart_store/util/images.dart';
import 'package:sixam_mart_store/util/styles.dart';
import 'package:sixam_mart_store/common/widgets/custom_button_widget.dart';
import 'package:flutter/material.dart';
import 'package:sixam_mart_store/helper/notification_helper.dart';
import 'package:get/get.dart';

class NewRequestDialogWidget extends StatefulWidget {
  final int orderId;
  final int? storeId;
  /// A custom service request rather than an order: its OK opens the request's details.
  final bool isCustomRequest;

  const NewRequestDialogWidget({super.key, required this.orderId, this.storeId, this.isCustomRequest = false});

  @override
  State<NewRequestDialogWidget> createState() => _NewRequestDialogWidgetState();
}

class _NewRequestDialogWidgetState extends State<NewRequestDialogWidget> {
  /// The popup on screen, so a newer one can replace it instead of stacking on top of it.
  static _NewRequestDialogWidgetState? _open;

  Timer? _timer;
  Timer? _alarmLimitTimer;
  AudioPlayer? _audioPlayer;

  @override
  void initState() {
    super.initState();

    final _NewRequestDialogWidgetState? older = _open;
    _open = this;
    // After this frame: a route can't be removed while the new one is still building.
    WidgetsBinding.instance.addPostFrameCallback((_) => older?._close());
    _startAlarm();
  }

  @override
  void dispose() {
    if(_open == this) {
      _open = null;
    }
    _timer?.cancel();
    _alarmLimitTimer?.cancel();
    _audioPlayer?.dispose();

    super.dispose();
  }

  /// Removes this popup's own route. Unlike `Get.back()`, it is unaffected by an open snackbar
  /// (which `Get.back()` closes instead) and by whatever else sits above it.
  void _close() {
    if(!mounted) {
      return;
    }
    final ModalRoute<dynamic>? route = ModalRoute.of(context);
    if(route != null) {
      Navigator.of(context).removeRoute(route);
    }
  }

  void _startAlarm() async {
    _audioPlayer = AudioPlayer();
    _audioPlayer!.play(AssetSource('notification.mp3'));
    _timer = Timer.periodic(const Duration(seconds: 3), (timer) {
      _audioPlayer!.play(AssetSource('notification.mp3'));
    });
    // The popup stays on screen, but its ring stops itself at the same cap as the
    // background ring instead of replaying until OK is tapped.
    _alarmLimitTimer = Timer(AppConstants.orderRingMaxDuration, () {
      _timer?.cancel();
      _audioPlayer?.stop();
    });
  }

  /// The module of the store the request belongs to: the open store's, or, for another store or at
  /// provider level, the one in the vendor's store list.
  String _moduleType() {
    final AuthController authController = Get.find<AuthController>();
    if(widget.storeId == null || widget.storeId == authController.selectedStoreId) {
      return authController.getModuleType();
    }
    final ProviderMyStoreModel? store = Get.find<ProviderMyStoresController>().storeList?.firstWhereOrNull((store) => store.id == widget.storeId);
    return store?.moduleType ?? '';
  }

  @override
  Widget build(BuildContext context) {

    bool isRental = Get.find<AuthController>().getModuleType() == 'rental';
    final String message = widget.isCustomRequest ? 'new_custom_service_request_received'.tr : switch(_moduleType()) {
      'rental' => 'new_trip_booked'.tr,
      AppConstants.service => 'new_booking_placed'.tr,
      _ => 'new_order_placed'.tr,
    };

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Dimensions.radiusSmall)),
      child: Padding(
        padding: const EdgeInsets.all(Dimensions.paddingSizeLarge),
        child: Column(mainAxisSize: MainAxisSize.min, children: [

          Image.asset(Images.notificationIn, height: 60, color: Theme.of(context).primaryColor),

          Padding(
            padding: const EdgeInsets.all(Dimensions.paddingSizeLarge),
            child: Text(
              message, textAlign: TextAlign.center,
              style: robotoRegular.copyWith(fontSize: Dimensions.fontSizeLarge),
            ),
          ),

          CustomButtonWidget(
            height: 40,
            buttonText: 'ok'.tr,
            onPressed: () {
              _timer?.cancel();
              _close();
              if(widget.isCustomRequest) {
                NotificationHelper.openInStore(widget.storeId, () => Get.toNamed(RouteHelper.getCustomServiceRequestDetailsRoute(widget.orderId)));
                return;
              }
              final int? selectedStoreId = Get.find<AuthController>().selectedStoreId;
              // An order for another store, or at provider level, opens that store first.
              if(widget.storeId != null && widget.storeId != selectedStoreId) {
                NotificationHelper.openOrderNotification(widget.orderId, widget.storeId);
              } else if(selectedStoreId == null) {
                // Provider level and the push names no store: there is no store whose order screen could load.
                return;
              } else if(isRental) {
                Get.offAll(() => TripDetailsScreen(tripId: widget.orderId, fromNotification: true));
              } else if(Get.find<AuthController>().getModuleType() == AppConstants.service){
                Get.offAllNamed(RouteHelper.getBookingDetailsRoute(widget.orderId, fromNotification: true));
              } else{
                Get.offAllNamed(RouteHelper.getOrderDetailsRoute(widget.orderId, fromNotification: true));
              }
            },
          ),

        ]),
      ),
    );
  }
}
