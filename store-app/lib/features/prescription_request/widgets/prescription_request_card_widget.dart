import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:sixam_mart_store/common/widgets/custom_image_widget.dart';
import 'package:sixam_mart_store/features/prescription_request/domain/models/prescription_request_model.dart';
import 'package:sixam_mart_store/helper/date_converter_helper.dart';
import 'package:sixam_mart_store/util/dimensions.dart';
import 'package:sixam_mart_store/util/styles.dart';

class PrescriptionRequestCardWidget extends StatelessWidget {
  final PrescriptionRequestModel request;
  final Function()? onTap;
  const PrescriptionRequestCardWidget({super.key, required this.request, this.onTap});

  /// The request's timestamp in the app's date format; an unparseable value is shown as sent.
  static String formatDate(String? dateTime) {
    final DateTime? date = DateTime.tryParse(dateTime ?? '')?.toLocal();
    return date != null ? DateConverterHelper.dateMonthYearTime(date) : (dateTime ?? '');
  }

  @override
  Widget build(BuildContext context) {
    final List<String> images = request.images ?? [];

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
      child: Container(
        padding: const EdgeInsets.all(Dimensions.paddingSizeSmall),
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
          boxShadow: [BoxShadow(color: Theme.of(context).disabledColor.withValues(alpha: 0.1), spreadRadius: 0, blurRadius: 6, offset: Offset(0, 2))],
        ),
        child: Row(children: [

          ClipOval(child: CustomImageWidget(
            image: request.customer?.imageFullUrl ?? '', height: 40, width: 40, fit: BoxFit.cover,
          )),
          const SizedBox(width: Dimensions.paddingSizeSmall),

          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [

            Text(
              request.customer?.name ?? '', maxLines: 1, overflow: TextOverflow.ellipsis,
              style: robotoMedium.copyWith(fontSize: Dimensions.fontSizeDefault),
            ),
            const SizedBox(height: Dimensions.paddingSizeExtraSmall),

            Row(children: [
              Icon(Icons.calendar_today_outlined, size: 12, color: Theme.of(context).hintColor),
              const SizedBox(width: Dimensions.paddingSizeExtraSmall),
              Flexible(child: Text(
                formatDate(request.createdAt), maxLines: 1, overflow: TextOverflow.ellipsis,
                style: robotoRegular.copyWith(fontSize: Dimensions.fontSizeSmall, color: Theme.of(context).hintColor),
              )),
            ]),

            if(request.status != null && request.status!.isNotEmpty) ...[
              const SizedBox(height: Dimensions.paddingSizeExtraSmall),
              _StatusChip(status: request.status!),
            ],

          ])),
          const SizedBox(width: Dimensions.paddingSizeSmall),

          if(images.isNotEmpty) ClipRRect(
            borderRadius: BorderRadius.circular(Dimensions.radiusSmall),
            child: Stack(children: [
              CustomImageWidget(image: images.first, height: 60, width: 60, fit: BoxFit.cover),
              if(images.length > 1) Positioned.fill(child: Container(
                color: Colors.black54,
                alignment: Alignment.center,
                child: Text(
                  '+${images.length - 1}',
                  style: robotoBold.copyWith(fontSize: Dimensions.fontSizeLarge, color: Colors.white),
                ),
              )),
            ]),
          ),

        ]),
      ),
    );
  }
}

/// Tinted like the order list's status badge.
class _StatusChip extends StatelessWidget {
  final String status;
  const _StatusChip({required this.status});

  @override
  Widget build(BuildContext context) {
    Color color;
    if(status == 'pending') {
      color = Colors.blueAccent;
    } else if(status == 'submitted' || status == 'approved') {
      color = Colors.green;
    } else if(status == 'assigned') {
      color = Colors.orange;
    } else {
      color = Theme.of(context).colorScheme.error;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeSmall, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(Dimensions.radiusSmall),
      ),
      child: Text(
        (status == 'cancelled' ? 'canceled' : status).tr,
        style: robotoMedium.copyWith(fontSize: Dimensions.fontSizeExtraSmall, color: color),
      ),
    );
  }
}
