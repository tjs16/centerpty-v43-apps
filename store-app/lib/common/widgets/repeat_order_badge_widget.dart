import 'package:flutter/material.dart';
import 'package:sixam_mart_store/util/dimensions.dart';

/// Small round "repeat" mark for a repeat (weekly / monthly / custom) order: order lists and the series header.
class RepeatOrderBadgeWidget extends StatelessWidget {
  const RepeatOrderBadgeWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        color: Theme.of(context).primaryColor.withValues(alpha: 0.8),
        borderRadius: BorderRadius.circular(Dimensions.radiusLarge),
      ),
      child: Icon(Icons.repeat_rounded, size: 10, color: Theme.of(context).cardColor),
    );
  }
}
