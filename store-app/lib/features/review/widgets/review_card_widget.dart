import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:sixam_mart_store/common/widgets/custom_image_widget.dart';
import 'package:sixam_mart_store/features/splash/controllers/splash_controller.dart';
import 'package:sixam_mart_store/features/store/domain/models/review_model.dart';
import 'package:sixam_mart_store/helper/date_converter_helper.dart';
import 'package:sixam_mart_store/helper/route_helper.dart';
import 'package:sixam_mart_store/util/dimensions.dart';
import 'package:sixam_mart_store/util/images.dart';
import 'package:sixam_mart_store/util/styles.dart';

class ReviewCardWidget extends StatefulWidget {
  final ReviewModel review;
  const ReviewCardWidget({super.key, required this.review});

  @override
  State<ReviewCardWidget> createState() => _ReviewCardWidgetState();
}

class _ReviewCardWidgetState extends State<ReviewCardWidget> {
  bool _isCommentExpanded = false;
  bool _isReplyExpanded = false;

  @override
  Widget build(BuildContext context) {
    final ReviewModel review = widget.review;
    final Color primaryColor = Theme.of(context).primaryColor;
    final Color disabledColor = Theme.of(context).disabledColor;
    final bool canReply = Get.find<SplashController>().configModel!.storeReviewReply ?? false;

    return Container(
      padding: const EdgeInsets.all(Dimensions.paddingSizeDefault),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(Dimensions.radiusLarge),
        boxShadow: [BoxShadow(color: Colors.grey.withValues(alpha: 0.2), spreadRadius: 1, blurRadius: 8, offset: const Offset(0, 1))],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [

        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          ClipOval(child: CustomImageWidget(
            image: '${review.customer?.imageFullUrl}',
            height: 35, width: 35, fit: BoxFit.cover,
            placeholder: Images.userIcon,
          )),
          const SizedBox(width: Dimensions.paddingSizeSmall),

          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(review.customerName ?? '', style: robotoMedium, maxLines: 1, overflow: TextOverflow.ellipsis),
            if(review.createdAt != null)
              Text(
                DateConverterHelper.utcToDateTime(review.createdAt!, format: 'MMMM d, yyyy'),
                style: robotoRegular.copyWith(fontSize: Dimensions.fontSizeSmall, color: disabledColor),
              ),
          ])),

          Container(
            padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeSmall, vertical: Dimensions.paddingSizeExtraSmall),
            decoration: BoxDecoration(
              color: primaryColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(Dimensions.radiusSmall),
            ),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(Icons.star_rounded, color: primaryColor, size: 18),
              const SizedBox(width: Dimensions.paddingSizeExtraSmall),
              Text('${review.rating ?? 0}', style: robotoMedium.copyWith(color: disabledColor)),
            ]),
          ),
        ]),

        if(review.comment?.isNotEmpty ?? false) ...[
          const SizedBox(height: Dimensions.paddingSizeSmall),
          InkWell(
            onTap: () => setState(() => _isCommentExpanded = !_isCommentExpanded),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(child: Text(
                review.comment!,
                style: robotoRegular.copyWith(color: disabledColor),
                maxLines: _isCommentExpanded ? null : 1,
                overflow: _isCommentExpanded ? null : TextOverflow.ellipsis,
              )),
              Icon(_isCommentExpanded ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down, color: disabledColor),
            ]),
          ),
        ],

        if(review.reply != null) ...[
          const SizedBox(height: Dimensions.paddingSizeSmall),
          Center(child: InkWell(
            onTap: () => setState(() => _isReplyExpanded = !_isReplyExpanded),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Text('see_reply'.tr, style: robotoMedium.copyWith(color: Colors.blue)),
              Icon(_isReplyExpanded ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down, size: 20),
            ]),
          )),
          if(_isReplyExpanded) ...[
            const SizedBox(height: Dimensions.paddingSizeSmall),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(Dimensions.paddingSizeSmall),
              decoration: BoxDecoration(
                color: Theme.of(context).cardColor,
                borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
              ),
              child: Text(review.reply!, style: robotoRegular),
            ),
          ],
        ] else if(canReply) ...[
          const SizedBox(height: Dimensions.paddingSizeSmall),
          Center(child: InkWell(
            onTap: () => Get.toNamed(RouteHelper.getReviewReplyRoute(isGiveReply: true, review: review, storeReviewReplyStatus: canReply)),
            child: Text('give_reply'.tr, style: robotoMedium.copyWith(color: Colors.blue)),
          )),
        ],

      ]),
    );
  }
}
