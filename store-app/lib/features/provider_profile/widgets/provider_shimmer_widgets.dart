import 'package:flutter/material.dart';
import 'package:shimmer_animation/shimmer_animation.dart';
import 'package:sixam_mart_store/util/dimensions.dart';

/// One shimmering block. Tinted from `disabledColor`, which stays visible on a white card
/// where the theme's `shadowColor` (3% black) would not.
class ShimmerBox extends StatelessWidget {
  final double? height;
  final double? width;
  final double radius;
  final BoxShape shape;
  const ShimmerBox({super.key, this.height, this.width, this.radius = Dimensions.radiusSmall, this.shape = BoxShape.rectangle});

  @override
  Widget build(BuildContext context) {
    return Shimmer(
      child: Container(
        height: height, width: width,
        decoration: BoxDecoration(
          color: Theme.of(context).disabledColor.withValues(alpha: 0.15),
          shape: shape,
          borderRadius: shape == BoxShape.circle ? null : BorderRadius.circular(radius),
        ),
      ),
    );
  }
}

/// The provider profile body while `GET business/profile` is on its way: name, contact lines,
/// the stat cards and the menu tiles, laid out where the real ones land.
class ProviderProfileShimmer extends StatelessWidget {
  const ProviderProfileShimmer({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      const ShimmerBox(height: 18, width: 160),
      const SizedBox(height: Dimensions.paddingSizeSmall),
      const ShimmerBox(height: 12, width: 230),
      const SizedBox(height: Dimensions.paddingSizeExtraSmall),
      const ShimmerBox(height: 12, width: 260),
      const SizedBox(height: Dimensions.paddingSizeExtraLarge),

      SizedBox(
        height: 75,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          physics: const NeverScrollableScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeDefault),
          itemCount: 3,
          separatorBuilder: (context, index) => const SizedBox(width: Dimensions.paddingSizeDefault),
          itemBuilder: (context, index) => const ShimmerBox(width: 170, radius: Dimensions.radiusDefault),
        ),
      ),
      const SizedBox(height: Dimensions.paddingSizeExtraLarge),

      Padding(
        padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeDefault),
        child: Column(children: List.generate(8, (index) => const Padding(
          padding: EdgeInsets.only(bottom: Dimensions.paddingSizeSmall),
          child: ShimmerBox(height: 52, width: double.infinity, radius: Dimensions.radiusDefault),
        ))),
      ),
    ]);
  }
}

/// A Store Management card while its tab loads: logo, name, address, module chip and item count.
class ManagedStoreCardShimmer extends StatelessWidget {
  const ManagedStoreCardShimmer({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(Dimensions.paddingSizeDefault),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
        border: Border.all(color: Theme.of(context).disabledColor.withValues(alpha: 0.15)),
      ),
      child: const Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        ShimmerBox(height: 80, width: 80, radius: Dimensions.radiusDefault),
        SizedBox(width: Dimensions.paddingSizeDefault),

        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(child: ShimmerBox(height: 16)),
            SizedBox(width: Dimensions.paddingSizeLarge),
            ShimmerBox(height: 32, width: 32),
          ]),
          SizedBox(height: Dimensions.paddingSizeExtraSmall),
          ShimmerBox(height: 12, width: 180),
          SizedBox(height: Dimensions.paddingSizeDefault),
          Row(children: [
            ShimmerBox(height: 22, width: 60),
            Spacer(),
            ShimmerBox(height: 14, width: 70),
          ]),
        ])),
      ]),
    );
  }
}
