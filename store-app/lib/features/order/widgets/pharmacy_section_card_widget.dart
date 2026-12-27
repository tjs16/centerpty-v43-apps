import 'package:flutter/material.dart';
import 'package:sixam_mart_store/util/dimensions.dart';
import 'package:sixam_mart_store/util/styles.dart';

/// One full-width white section of the pharmacy order details page: an optional title row
/// (with [trailing] on the right) and its [children], [spacing] apart (10px by default).
class PharmacySectionCardWidget extends StatelessWidget {
  final String? title;
  final Widget? trailing;
  final List<Widget> children;
  final bool divider;
  final EdgeInsets padding;
  final double spacing;
  final List<BoxShadow>? boxShadow;
  const PharmacySectionCardWidget({super.key, this.title, this.trailing, required this.children, this.divider = true,
    this.spacing = Dimensions.paddingSizeSmall, this.boxShadow,
    this.padding = const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeLarge, vertical: Dimensions.paddingSizeDefault)});

  @override
  Widget build(BuildContext context) {
    final List<Widget> items = [
      if(title != null || trailing != null) Row(children: [
        if(title != null) Expanded(child: Text(title!, style: robotoSemiBold.copyWith(
          fontSize: Dimensions.fontSizeDefault, color: Theme.of(context).textTheme.bodyLarge!.color,
        ))),
        ?trailing,
      ]),
      if(title != null && divider) const PharmacyDividerWidget(),
      ...children,
    ];

    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        boxShadow: boxShadow ?? [BoxShadow(offset: const Offset(0, 3), blurRadius: 8, color: Theme.of(context).shadowColor)],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        for(int index = 0; index < items.length; index++) ...[
          if(index > 0) SizedBox(height: spacing),
          items[index],
        ],
      ]),
    );
  }
}

class PharmacyDividerWidget extends StatelessWidget {
  const PharmacyDividerWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return Divider(height: 1, thickness: 1, color: Theme.of(context).hintColor.withValues(alpha: 0.2));
  }
}
