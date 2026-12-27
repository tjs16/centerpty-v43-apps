import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:sixam_mart_store/common/widgets/custom_app_bar_widget.dart';
import 'package:sixam_mart_store/common/widgets/custom_button_widget.dart';
import 'package:sixam_mart_store/common/widgets/custom_image_widget.dart';
import 'package:sixam_mart_store/common/widgets/custom_text_field_widget.dart';
import 'package:sixam_mart_store/common/widgets/rating_bar_widget.dart';
import 'package:sixam_mart_store/features/splash/controllers/splash_controller.dart';
import 'package:sixam_mart_store/features/store/controllers/store_controller.dart';
import 'package:sixam_mart_store/features/store/domain/models/review_model.dart';
import 'package:sixam_mart_store/helper/date_converter_helper.dart';
import 'package:sixam_mart_store/helper/route_helper.dart';
import 'package:sixam_mart_store/util/dimensions.dart';
import 'package:sixam_mart_store/util/images.dart';
import 'package:sixam_mart_store/util/styles.dart';

class ReviewReplyScreen extends StatefulWidget {
  final bool isGiveReply;
  final ReviewModel review;
  final bool? storeReviewReplyStatus;
  const ReviewReplyScreen({super.key, required this.isGiveReply, required this.review, this.storeReviewReplyStatus = false});

  @override
  State<ReviewReplyScreen> createState() => _ReviewReplyScreenState();
}

class _ReviewReplyScreenState extends State<ReviewReplyScreen> {

  final TextEditingController _replyController = TextEditingController();

  @override
  void initState() {
    super.initState();

    if(widget.isGiveReply) {
      _replyController.text = widget.review.reply ?? '';
    }
  }

  @override
  void dispose() {
    _replyController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ReviewModel review = widget.review;

    return Scaffold(
      appBar: CustomAppBarWidget(
        title: !widget.storeReviewReplyStatus! ? 'review'.tr : widget.isGiveReply ? 'review_reply'.tr : 'update_reply'.tr,
      ),
      body: GetBuilder<StoreController>(builder: (storeController) {
        return Column(children: [

          Expanded(child: SingleChildScrollView(
            padding: const EdgeInsets.all(Dimensions.paddingSizeDefault),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [

              // review
              Container(
                padding: const EdgeInsets.all(Dimensions.paddingSizeDefault),
                decoration: BoxDecoration(
                  color: theme.cardColor,
                  borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
                  boxShadow: [BoxShadow(color: Colors.grey.withValues(alpha: 0.1), spreadRadius: 1, blurRadius: 10, offset: const Offset(0, 1))],
                ),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [

                  Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    ClipOval(child: CustomImageWidget(
                      image: '${review.itemImageFullUrl}', height: 38, width: 38, fit: BoxFit.cover, placeholder: Images.placeholder,
                    )),
                    const SizedBox(width: Dimensions.paddingSizeExtraSmall),

                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(review.itemName ?? '', style: robotoMedium.copyWith(fontSize: Dimensions.fontSizeLarge), maxLines: 1, overflow: TextOverflow.ellipsis),
                      RatingBarWidget(rating: (review.rating ?? 0).toDouble(), ratingCount: null, size: 15),
                    ])),
                    const SizedBox(width: Dimensions.paddingSizeSmall),

                    Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                      if(review.reviewId != null) Text('${'review_id'.tr} #${review.reviewId}', style: robotoMedium),
                      const SizedBox(height: Dimensions.paddingSizeExtraSmall),
                      if(review.createdAt != null) Text(
                        DateConverterHelper.utcToDateTime(review.createdAt!, format: 'hh:mm a  dd MMM yy'),
                        style: robotoRegular.copyWith(color: theme.disabledColor),
                      ),
                    ]),
                  ]),

                  Divider(height: Dimensions.paddingSizeLarge, thickness: 1, color: theme.disabledColor.withValues(alpha: 0.2)),

                  Text(review.customerName ?? '', style: robotoMedium),
                  const SizedBox(height: Dimensions.paddingSizeExtraSmall),

                  Text(review.comment ?? '', style: robotoRegular.copyWith(color: theme.textTheme.bodyLarge?.color?.withValues(alpha: 0.7))),

                ]),
              ),

              // reply
              if(widget.storeReviewReplyStatus!) ...[
                const SizedBox(height: Dimensions.paddingSizeDefault),

                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(Dimensions.paddingSizeDefault),
                  decoration: BoxDecoration(
                    color: theme.disabledColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
                  ),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [

                    Text(widget.isGiveReply ? 'give_reply'.tr : 'review_reply'.tr, style: robotoSemiBold.copyWith(fontSize: Dimensions.fontSizeLarge)),
                    const SizedBox(height: Dimensions.paddingSizeSmall),

                    widget.isGiveReply ? CustomTextFieldWidget(
                      controller: _replyController,
                      hintText: 'type_reply'.tr,
                      showLabelText: false,
                      borderColor: theme.disabledColor.withValues(alpha: 0.3),
                      maxLines: 6,
                    ) : Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(Dimensions.paddingSizeSmall),
                      decoration: BoxDecoration(
                        color: theme.cardColor,
                        borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
                        border: Border.all(color: theme.disabledColor.withValues(alpha: 0.3)),
                      ),
                      child: Text(review.reply ?? '', style: robotoRegular),
                    ),

                  ]),
                ),
              ],

            ]),
          )),

          widget.storeReviewReplyStatus! ? Container(
            padding: const EdgeInsets.all(Dimensions.paddingSizeDefault),
            decoration: BoxDecoration(
              color: theme.cardColor,
              boxShadow: [BoxShadow(color: Colors.grey.withValues(alpha: 0.2), spreadRadius: 1, blurRadius: 10, offset: const Offset(0, 1))],
            ),
            child: !storeController.isLoading ? CustomButtonWidget(
              onPressed: () {
                if(widget.isGiveReply) {
                  storeController.updateReply(review.id!, _replyController.text);
                }else {
                  Get.offNamed(RouteHelper.getReviewReplyRoute(isGiveReply: true, review: review, storeReviewReplyStatus: Get.find<SplashController>().configModel!.storeReviewReply!));
                }
              },
              buttonText: widget.isGiveReply ? 'send_reply'.tr : 'update_review'.tr,
              radius: Dimensions.radiusDefault,
            ) : const Center(child: CircularProgressIndicator()),
          ) : const SizedBox(),

        ]);
      }),
    );
  }
}
