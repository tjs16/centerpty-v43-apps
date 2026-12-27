import 'package:sixam_mart_store/features/notification/domain/models/notification_model.dart';
import 'package:sixam_mart_store/util/dimensions.dart';
import 'package:sixam_mart_store/util/images.dart';
import 'package:sixam_mart_store/util/styles.dart';
import 'package:flutter/material.dart';
import 'package:sixam_mart_store/common/widgets/custom_image_widget.dart';

/// The details of a notification that has no screen of its own, shown with `showCustomBottomSheet`.
class NotificationDetailsBottomSheetWidget extends StatelessWidget {
  final NotificationModel notificationModel;
  const NotificationDetailsBottomSheetWidget({super.key, required this.notificationModel});

  /// The sheet is never shorter than this, so a one-line notice doesn't leave a thin strip.
  static const double _minHeight = 300;

  @override
  Widget build(BuildContext context) {
    final bool hasImage = notificationModel.imageFullUrl != null && notificationModel.imageFullUrl!.isNotEmpty;

    return SafeArea(top: false, child: SingleChildScrollView(
      child: Stack(children: [

        // Under the close button's row, the content is centred in whatever the minimum height leaves.
        ConstrainedBox(
          // minWidth: a modal sheet only gives its child a maximum width, so without it the sheet shrinks to its text.
          constraints: const BoxConstraints(minWidth: double.infinity, minHeight: _minHeight),
          child: Column(mainAxisSize: MainAxisSize.min, mainAxisAlignment: MainAxisAlignment.center, children: [
            const SizedBox(height: Dimensions.paddingSizeExtremeLarge),

            // The notification's image; without one, the default icon the notification list's tile shows.
            if(hasImage) Container(
              width: MediaQuery.sizeOf(context).width,
              margin: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeLarge),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
                child: CustomImageWidget(
                  isNotification: true,
                  image: '${notificationModel.imageFullUrl}', height: 180,
                  width: MediaQuery.sizeOf(context).width, fit: BoxFit.cover,
                ),
              ),
            ) else Container(
              // The shadow is on this circle: a ClipOval around it would cut the shadow off.
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 10, offset: const Offset(0, 2))],
              ),
              child: ClipOval(child: Image.asset(Images.notificationPlaceholder, height: 80, width: 80, fit: BoxFit.cover)),
            ),
            const SizedBox(height: Dimensions.paddingSizeLarge),

            Padding(
              padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeLarge),
              child: Text(
                notificationModel.title ?? '', textAlign: TextAlign.center,
                style: robotoMedium.copyWith(color: Theme.of(context).primaryColor, fontSize: Dimensions.fontSizeLarge),
              ),
            ),
            const SizedBox(height: Dimensions.paddingSizeSmall),

            Padding(
              padding: const EdgeInsets.fromLTRB(Dimensions.paddingSizeLarge, 0, Dimensions.paddingSizeLarge, Dimensions.paddingSizeExtremeLarge),
              child: Text(
                notificationModel.description ?? '', textAlign: TextAlign.center,
                style: robotoRegular.copyWith(color: Theme.of(context).textTheme.bodyLarge!.color?.withValues(alpha: 0.7)),
              ),
            ),
          ]),
        ),

        Positioned(
          top: 0, right: 0,
          child: IconButton(
            icon: Icon(Icons.close, color: Theme.of(context).hintColor),
            // The sheet's own route: unlike Get.back(), an open snackbar can't swallow it.
            onPressed: () => Navigator.of(context).pop(),
          ),
        ),

      ]),
    ));
  }
}
