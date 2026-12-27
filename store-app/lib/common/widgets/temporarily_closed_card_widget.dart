import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shimmer_animation/shimmer_animation.dart';
import 'package:sixam_mart_store/common/widgets/confirmation_bottom_sheet_widget.dart';
import 'package:sixam_mart_store/common/widgets/custom_bottom_sheet_widget.dart';
import 'package:sixam_mart_store/util/dimensions.dart';
import 'package:sixam_mart_store/util/images.dart';
import 'package:sixam_mart_store/util/styles.dart';

/// The "temporarily closed" card at the top of every module's config screen: a title, a notice and a
/// Status switch that is **on while the business is temporarily closed**. Each module passes its own
/// wording (restaurant, store, provider, service …); the caller owns the state and the request.
class TemporarilyClosedCardWidget extends StatelessWidget {
  final String title;
  final String notice;
  /// Whether the business is open now; null while the profile is still loading (a placeholder shows).
  final bool? isOpen;
  /// False for an employee whose role can't change it: the card then only shows the title and notice.
  final bool canChange;
  final String openConfirmation;
  final String closeConfirmation;
  /// Called after the vendor confirms; `open` is the new state.
  final void Function(bool open) onConfirm;
  const TemporarilyClosedCardWidget({
    super.key, required this.title, required this.notice, required this.isOpen, this.canChange = true,
    required this.openConfirmation, required this.closeConfirmation, required this.onConfirm,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(Dimensions.paddingSizeDefault),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
        color: Theme.of(context).cardColor,
        boxShadow: [BoxShadow(offset: const Offset(0, 3), color: Colors.grey[Get.isDarkMode ? 700 : 200]!, blurRadius: 8, spreadRadius: 0)],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [

        Text(title, style: robotoMedium),
        const SizedBox(height: Dimensions.paddingSizeExtraSmall),
        Text(notice, style: robotoRegular.copyWith(color: Theme.of(context).hintColor)),

        if(canChange) ...[
          const SizedBox(height: Dimensions.paddingSizeExtraSmall),
          Container(
            padding: const EdgeInsets.all(Dimensions.paddingSizeSmall - 3),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
              border: Border.all(color: Theme.of(context).disabledColor.withValues(alpha: 0.3), width: 1),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeSmall),
              child: Row(children: [
                Expanded(child: Text('status'.tr, style: robotoMedium, maxLines: 1, overflow: TextOverflow.ellipsis)),

                isOpen != null ? Transform.scale(
                  scale: 0.8,
                  child: CupertinoSwitch(
                    // On = temporarily closed, off = open.
                    value: !isOpen!,
                    activeTrackColor: Theme.of(context).primaryColor,
                    inactiveTrackColor: Theme.of(context).primaryColor.withValues(alpha: 0.5),
                    onChanged: (bool closed) {
                      final bool open = !closed;
                      showCustomBottomSheet(child: ConfirmationBottomSheetWidget(
                        icon: Images.warning,
                        description: open ? openConfirmation : closeConfirmation,
                        onYesPressed: () {
                          Get.back();
                          onConfirm(open);
                        },
                      ));
                    },
                  ),
                ) : Shimmer(duration: const Duration(seconds: 2), child: Container(height: 30, width: 50, color: Colors.grey[300])),
              ]),
            ),
          ),
        ],

      ]),
    );
  }
}
