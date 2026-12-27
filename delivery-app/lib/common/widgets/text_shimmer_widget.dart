import 'package:flutter/material.dart';
import 'package:shimmer_animation/shimmer_animation.dart';

/// Stands in for a line of text whose value has not arrived yet.
class TextShimmerWidget extends StatelessWidget {
  final double width;
  final double height;
  const TextShimmerWidget({super.key, this.width = 60, this.height = 14});

  @override
  Widget build(BuildContext context) {
    return Shimmer(
      duration: const Duration(milliseconds: 1600),
      interval: const Duration(milliseconds: 400),
      color: Theme.of(context).cardColor,
      colorOpacity: 0.5,
      child: Container(
        height: height, width: width,
        decoration: BoxDecoration(
          color: Theme.of(context).hintColor.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(4),
        ),
      ),
    );
  }
}
