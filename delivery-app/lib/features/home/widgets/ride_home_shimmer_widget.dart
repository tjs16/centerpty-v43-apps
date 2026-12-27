import 'package:flutter/material.dart';
import 'package:shimmer_animation/shimmer_animation.dart';
import 'package:sixam_mart_delivery/util/dimensions.dart';

/// The ride home screen while the profile loads: earnings card, ride counts and activity grid, laid
/// out at the real widgets' sizes so nothing jumps when they land.
class RideHomeShimmerWidget extends StatelessWidget {
  const RideHomeShimmerWidget({super.key});

  @override
  Widget build(BuildContext context) {
    final Color bone = Theme.of(context).hintColor.withValues(alpha: 0.12);
    final Color onPrimary = Theme.of(context).cardColor.withValues(alpha: 0.25);

    return Shimmer(
      duration: const Duration(milliseconds: 1600),
      interval: const Duration(milliseconds: 400),
      color: Theme.of(context).cardColor,
      colorOpacity: 0.5,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeDefault),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [

          // Earnings.
          _bar(bone, width: 80, height: 14),
          const SizedBox(height: Dimensions.paddingSizeSmall),
          Container(
            padding: const EdgeInsets.all(Dimensions.paddingSizeLarge),
            decoration: BoxDecoration(
              color: Theme.of(context).primaryColor.withValues(alpha: 0.35),
              borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
            ),
            child: Column(children: [
              Row(children: [
                Container(height: 64, width: 64, decoration: BoxDecoration(color: onPrimary, shape: BoxShape.circle)),
                const SizedBox(width: Dimensions.paddingSizeLarge),
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  _bar(onPrimary, width: 60, height: 12),
                  const SizedBox(height: Dimensions.paddingSizeSmall),
                  _bar(onPrimary, width: 120, height: 26),
                ]),
              ]),
              const SizedBox(height: Dimensions.paddingSizeLarge),
              Row(children: List.generate(3, (_) => Expanded(child: Column(children: [
                _bar(onPrimary, width: 50, height: 10),
                const SizedBox(height: Dimensions.paddingSizeSmall),
                _bar(onPrimary, width: 64, height: 18),
              ])))),
            ]),
          ),
          const SizedBox(height: Dimensions.paddingSizeLarge),

          // Ride counts.
          _bar(bone, width: 60, height: 14),
          const SizedBox(height: Dimensions.paddingSizeSmall),
          Row(children: [
            for(int i = 0; i < 3; i++) ...[
              if(i > 0) const SizedBox(width: Dimensions.paddingSizeDefault),
              Expanded(child: _card(context, height: 84, child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                _bar(bone, width: 36, height: 22),
                const SizedBox(height: Dimensions.paddingSizeSmall),
                _bar(bone, width: 64, height: 10),
              ]))),
            ],
          ]),
          const SizedBox(height: Dimensions.paddingSizeLarge),

          // Ride activity.
          _card(context, child: Padding(
            padding: const EdgeInsets.all(Dimensions.paddingSizeDefault),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              _bar(bone, width: 100, height: 14),
              const SizedBox(height: Dimensions.paddingSizeSmall),
              for(int row = 0; row < 2; row++) ...[
                if(row > 0) const SizedBox(height: Dimensions.paddingSizeSmall),
                Row(children: [
                  Expanded(child: _bar(bone, height: 70, radius: Dimensions.radiusDefault)),
                  const SizedBox(width: Dimensions.paddingSizeSmall),
                  Expanded(child: _bar(bone, height: 70, radius: Dimensions.radiusDefault)),
                ]),
              ],
            ]),
          )),
        ]),
      ),
    );
  }

  Widget _bar(Color color, {double? width, required double height, double radius = Dimensions.radiusSmall}) {
    return Container(height: height, width: width, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(radius)));
  }

  Widget _card(BuildContext context, {double? height, required Widget child}) {
    return Container(
      height: height,
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 20, offset: const Offset(0, 5))],
      ),
      child: child,
    );
  }
}
