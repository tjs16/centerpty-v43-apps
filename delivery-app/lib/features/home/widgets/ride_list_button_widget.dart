import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:sixam_mart_delivery/features/ride_module/ride_order/controllers/ride_controller.dart';
import 'package:sixam_mart_delivery/features/ride_module/ride_order/screens/ongoing_ride_list_screen.dart';
import 'package:sixam_mart_delivery/util/dimensions.dart';
import 'package:sixam_mart_delivery/util/images.dart';
import 'package:sixam_mart_delivery/util/styles.dart';

/// The button's own footprint, which the halo and the badge both hang outside of.
const double _buttonSize = 40;

/// How far past the button's edge the furthest ring reaches.
const double _haloSpread = 18;

class RideListButtonWidget extends StatelessWidget {
  const RideListButtonWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return GetBuilder<RideController>(builder: (rideController) {
      final int rideCount = rideController.ongoingRide?.length ?? 0;
      if(rideCount == 0) {
        return const SizedBox();
      }

      // The halo and the badge both sit over the button's edge, which the stack would otherwise cut
      // off. Both are positioned, so neither grows the stack past the button's own 42 — the slot the
      // screen gives this button, and where the badge measures its corner from.
      return Padding(
        padding: const EdgeInsets.all(8.0),
        child: Stack(clipBehavior: Clip.none, children: [

          Positioned(
            left: -_haloSpread, right: -_haloSpread, top: -_haloSpread, bottom: -_haloSpread,
            // Behind the button and outside its tap target, so the rings never swallow a press.
            child: IgnorePointer(
              child: _PulsingHalo(color: Theme.of(context).primaryColor),
            ),
          ),

          SizedBox.square(
            dimension: _buttonSize,
            child: FloatingActionButton(
              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
              onPressed: () => Get.to(() => const OngoingRideScreen()),
              backgroundColor: Theme.of(context).primaryColor,
              shape: const CircleBorder(),
              highlightElevation: 18,
              child: Image.asset(Images.rideShareIcon, height: 18, width: 18, color: Colors.white),
            ),
          ),

          Positioned(
            top: -2, right: -2,
            child: Container(
              height: 18, width: 18, alignment: Alignment.center,
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.error, shape: BoxShape.circle,
                border: Border.all(width: 2, color: Theme.of(context).cardColor),
              ),
              child: Text('$rideCount', style: robotoMedium.copyWith(
                fontSize: Dimensions.fontSizeExtraSmall, color: Colors.white,
              )),
            ),
          ),

        ]),
      );
    });
  }
}

/// Rings that grow out from the button's edge and fade as they go, to mark a ride still running.
class _PulsingHalo extends StatefulWidget {
  const _PulsingHalo({required this.color});

  final Color color;

  @override
  State<_PulsingHalo> createState() => _PulsingHaloState();
}

class _PulsingHaloState extends State<_PulsingHalo> with SingleTickerProviderStateMixin {
  /// Half a cycle apart, so the second ring leaves the button as the first reaches its edge and
  /// there is never a gap with nothing moving.
  static const List<double> _phases = [0, 0.5];

  static const double _peakOpacity = 0.35;

  late final AnimationController _controller = AnimationController(
    duration: const Duration(milliseconds: 1800), vsync: this,
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (_, _) => Stack(alignment: Alignment.center, children: _phases.map((double phase) {
        final double progress = (_controller.value + phase) % 1;

        return Container(
          // Starts level with the button's edge, so a ring is only ever seen outside it.
          width: _buttonSize + (_haloSpread * 2 * progress),
          height: _buttonSize + (_haloSpread * 2 * progress),
          decoration: BoxDecoration(
            // Faded in the decoration rather than through an `Opacity` layer, which would cost a
            // save layer on every frame of a button that animates for as long as the ride runs.
            color: widget.color.withValues(alpha: (1 - progress) * _peakOpacity),
            shape: BoxShape.circle,
          ),
        );
      }).toList()),
    );
  }
}
