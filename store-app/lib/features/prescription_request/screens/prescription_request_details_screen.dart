import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:sixam_mart_store/common/widgets/custom_app_bar_widget.dart';
import 'package:sixam_mart_store/common/widgets/custom_button_widget.dart';
import 'package:sixam_mart_store/common/widgets/custom_image_widget.dart';
import 'package:sixam_mart_store/features/order_edit/widgets/quantity_button_widget.dart';
import 'package:sixam_mart_store/features/prescription_request/controllers/prescription_request_controller.dart';
import 'package:sixam_mart_store/features/prescription_request/domain/models/prescription_medicine_model.dart';
import 'package:sixam_mart_store/features/prescription_request/domain/models/prescription_request_model.dart';
import 'package:sixam_mart_store/features/prescription_request/widgets/medicine_dropdown_widget.dart';
import 'package:sixam_mart_store/features/prescription_request/widgets/prescription_request_card_widget.dart';
import 'package:sixam_mart_store/features/prescription_request/widgets/unavailable_medicine_entry_widget.dart';
import 'package:sixam_mart_store/features/rental_module/trips/screens/document_image_viewer_screen.dart';
import 'package:sixam_mart_store/helper/price_converter_helper.dart';
import 'package:sixam_mart_store/helper/route_helper.dart';
import 'package:sixam_mart_store/util/dimensions.dart';
import 'package:sixam_mart_store/util/styles.dart';
import 'package:url_launcher/url_launcher_string.dart';

class PrescriptionRequestDetailsScreen extends StatefulWidget {
  final int requestId;
  final bool fromNotification;
  const PrescriptionRequestDetailsScreen({super.key, required this.requestId, this.fromNotification = false});

  @override
  State<PrescriptionRequestDetailsScreen> createState() => _PrescriptionRequestDetailsScreenState();
}

class _PrescriptionRequestDetailsScreenState extends State<PrescriptionRequestDetailsScreen> {

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Get.find<PrescriptionRequestController>()
        ..openRequestScreen(widget.requestId)
        ..getRequestDetails(widget.requestId);
    });
  }

  @override
  void dispose() {
    Get.find<PrescriptionRequestController>().closeRequestScreen(widget.requestId);
    super.dispose();
  }

  void _close() => widget.fromNotification ? Get.offAllNamed(RouteHelper.getInitialRoute()) : Get.back();

  @override
  Widget build(BuildContext context) {
    return GetBuilder<PrescriptionRequestController>(builder: (prescriptionRequestController) {
      // Never show (or submit against) another screen's request: treat it as still loading.
      final PrescriptionRequestModel? loaded = prescriptionRequestController.requestDetails;
      final PrescriptionRequestModel? request = loaded?.id == widget.requestId ? loaded : null;
      final bool canSubmit = request != null && (request.canSubmitOffer ?? false) && request.offer == null;

      return PopScope(
        canPop: !widget.fromNotification,
        onPopInvokedWithResult: (didPop, result) {
          if(!didPop && widget.fromNotification) {
            Get.offAllNamed(RouteHelper.getInitialRoute());
          }
        },
        child: Scaffold(
          backgroundColor: Theme.of(context).scaffoldBackgroundColor,

          appBar: CustomAppBarWidget(
            title: 'prescription_request_details'.tr,
            onTap: widget.fromNotification ? () => Get.offAllNamed(RouteHelper.getInitialRoute()) : null,
          ),

          body: request == null ? prescriptionRequestController.requestNotFound
              ? _NotFoundWidget(onBack: _close) : const Center(child: CircularProgressIndicator()) : Column(children: [

            // A tap outside any text field closes the keyboard.
            Expanded(child: GestureDetector(
              behavior: HitTestBehavior.translucent,
              onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
              child: SingleChildScrollView(
              padding: const EdgeInsets.all(Dimensions.paddingSizeDefault),
              physics: const AlwaysScrollableScrollPhysics(),
              child: Center(child: SizedBox(width: Dimensions.webMaxWidth, child: Column(children: [

                _CardWidget(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  _HeaderWidget(request: request),
                  const SizedBox(height: Dimensions.paddingSizeDefault),
                  _RequestInfoWidget(request: request),
                  if(request.images != null && request.images!.isNotEmpty) ...[
                    const SizedBox(height: Dimensions.paddingSizeDefault),
                    _ImagesWidget(images: request.images!),
                  ],
                ])),
                const SizedBox(height: Dimensions.paddingSizeDefault),

                _BodyWidget(controller: prescriptionRequestController, request: request, requestId: widget.requestId),

                // Room to scroll a field near the end up, so its medicine dropdown opens below it.
                if(prescriptionRequestController.needsBottomRoom) SizedBox(height: MedicineDropdownWidget.dropdownHeight(context)),

              ]))),
            ))),

            if(canSubmit) _ActionBarWidget(controller: prescriptionRequestController, requestId: widget.requestId, onCancel: _close),

          ]),
        ),
      );
    });
  }
}

class _NotFoundWidget extends StatelessWidget {
  final VoidCallback onBack;
  const _NotFoundWidget({required this.onBack});

  @override
  Widget build(BuildContext context) {
    return Center(child: Padding(
      padding: const EdgeInsets.all(Dimensions.paddingSizeLarge),
      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [

        Icon(Icons.receipt_long_outlined, size: 50, color: Theme.of(context).disabledColor),
        const SizedBox(height: Dimensions.paddingSizeDefault),

        Text(
          'prescription_request_not_found'.tr, textAlign: TextAlign.center,
          style: robotoMedium.copyWith(fontSize: Dimensions.fontSizeLarge),
        ),
        const SizedBox(height: Dimensions.paddingSizeExtraLarge),

        SizedBox(width: 200, child: CustomButtonWidget(buttonText: 'back'.tr, height: 50, onPressed: onBack)),

      ]),
    ));
  }
}

class _CardWidget extends StatelessWidget {
  final Widget child;
  const _CardWidget({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(Dimensions.paddingSizeDefault),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
        boxShadow: [BoxShadow(color: Theme.of(context).disabledColor.withValues(alpha: 0.1), spreadRadius: 0, blurRadius: 6, offset: Offset(0, 2))],
      ),
      child: child,
    );
  }
}

class _HeaderWidget extends StatelessWidget {
  final PrescriptionRequestModel request;
  const _HeaderWidget({required this.request});

  @override
  Widget build(BuildContext context) {
    return Row(children: [

      ClipOval(child: CustomImageWidget(image: request.customer?.imageFullUrl ?? '', height: 40, width: 40, fit: BoxFit.cover)),
      const SizedBox(width: Dimensions.paddingSizeSmall),

      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(
          request.customer?.name ?? '', maxLines: 1, overflow: TextOverflow.ellipsis,
          style: robotoMedium.copyWith(fontSize: Dimensions.fontSizeDefault),
        ),
        if(request.customer?.phone != null) Text(
          request.customer!.phone!,
          style: robotoRegular.copyWith(fontSize: Dimensions.fontSizeSmall, color: Theme.of(context).hintColor),
        ),
      ])),
      const SizedBox(width: Dimensions.paddingSizeSmall),

      Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
        Text('request_placed_on'.tr, style: robotoRegular.copyWith(fontSize: Dimensions.fontSizeSmall, color: Theme.of(context).hintColor)),
        Text(PrescriptionRequestCardWidget.formatDate(request.createdAt), style: robotoMedium.copyWith(fontSize: Dimensions.fontSizeSmall)),
      ]),

    ]);
  }
}

/// Request type, area / zip code and delivery address on a tinted panel, colons aligned.
class _RequestInfoWidget extends StatelessWidget {
  final PrescriptionRequestModel request;
  const _RequestInfoWidget({required this.request});

  @override
  Widget build(BuildContext context) {
    final TextStyle labelStyle = robotoRegular.copyWith(fontSize: Dimensions.fontSizeSmall, color: Theme.of(context).hintColor);
    final TextStyle valueStyle = robotoMedium.copyWith(fontSize: Dimensions.fontSizeSmall);
    final List<MapEntry<String, String?>> rows = [
      MapEntry('request_type', request.orderType == 'delivery' ? 'home_delivery'.tr : request.orderType?.tr),
      MapEntry('area_zip_code', request.zipCode),
      MapEntry('delivery_address', request.deliveryAddress),
    ].where((row) => row.value?.trim().isNotEmpty ?? false).toList();
    if(rows.isEmpty) {
      return const SizedBox();
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(Dimensions.paddingSizeDefault),
      decoration: BoxDecoration(
        color: Theme.of(context).disabledColor.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
      ),
      child: Table(
        columnWidths: const {0: IntrinsicColumnWidth(), 1: IntrinsicColumnWidth(), 2: FlexColumnWidth()},
        children: [
          for(final MapEntry<String, String?> row in rows) TableRow(children: [
            Padding(
              padding: const EdgeInsets.symmetric(vertical: Dimensions.paddingSizeExtraSmall),
              child: Text(row.key.tr, style: labelStyle),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: Dimensions.paddingSizeExtraSmall, horizontal: Dimensions.paddingSizeExtraSmall),
              child: Text(':', style: labelStyle),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: Dimensions.paddingSizeExtraSmall),
              child: Text(row.value!, maxLines: 1, overflow: TextOverflow.ellipsis, style: valueStyle),
            ),
          ]),
        ],
      ),
    );
  }
}

class _ImagesWidget extends StatelessWidget {
  final List<String> images;
  const _ImagesWidget({required this.images});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 320,
      // A single prescription sits in the middle; more scroll sideways.
      child: images.length == 1 ? Center(child: _PrescriptionImageWidget(images: images, index: 0)) : ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: images.length,
        separatorBuilder: (_, _) => const SizedBox(width: Dimensions.paddingSizeSmall),
        itemBuilder: (_, index) => _PrescriptionImageWidget(images: images, index: index),
      ),
    );
  }
}

/// One prescription page: tap opens it full screen, the corner button downloads it.
class _PrescriptionImageWidget extends StatelessWidget {
  final List<String> images;
  final int index;
  const _PrescriptionImageWidget({required this.images, required this.index});

  @override
  Widget build(BuildContext context) {
    return Stack(children: [

      InkWell(
        onTap: () => Navigator.of(context).push(MaterialPageRoute(
          fullscreenDialog: true,
          builder: (_) => DocumentImageViewerScreen(images: images, initialIndex: index, title: 'prescription'.tr),
        )),
        child: Container(
          padding: const EdgeInsets.all(Dimensions.paddingSizeSmall),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
            border: Border.all(color: Theme.of(context).disabledColor.withValues(alpha: 0.3)),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(Dimensions.radiusSmall),
            child: CustomImageWidget(image: images[index], height: 300, width: 220, fit: BoxFit.cover),
          ),
        ),
      ),

      Positioned(
        top: Dimensions.paddingSizeDefault, right: Dimensions.paddingSizeDefault,
        child: InkWell(
          onTap: () => launchUrlString(images[index], mode: LaunchMode.externalApplication),
          child: Container(
            padding: const EdgeInsets.all(Dimensions.paddingSizeExtraSmall),
            decoration: BoxDecoration(
              color: Theme.of(context).primaryColor,
              borderRadius: BorderRadius.circular(Dimensions.radiusSmall),
            ),
            child: Icon(Icons.download, size: 16, color: Theme.of(context).cardColor),
          ),
        ),
      ),

    ]);
  }
}

class _BodyWidget extends StatelessWidget {
  final PrescriptionRequestController controller;
  final PrescriptionRequestModel request;
  final int requestId;
  const _BodyWidget({required this.controller, required this.request, required this.requestId});

  @override
  Widget build(BuildContext context) {
    if(request.offer != null) {
      final List<PrescriptionOfferItemModel> items = request.offer!.availableItems ?? [];
      final List<PrescriptionOfferItemModel> unavailableItems = request.offer!.unavailableItems ?? [];
      return Column(children: [

        if(items.isNotEmpty) _CardWidget(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('available_medicine'.tr, style: robotoMedium.copyWith(fontSize: Dimensions.fontSizeDefault)),
          const SizedBox(height: Dimensions.paddingSizeSmall),
          _LinesWidget(rows: [for(final PrescriptionOfferItemModel item in items) _OfferItemRowWidget(item: item)]),
        ])),

        if(items.isNotEmpty && unavailableItems.isNotEmpty) const SizedBox(height: Dimensions.paddingSizeDefault),

        if(unavailableItems.isNotEmpty) _CardWidget(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('unavailable_medicine'.tr, style: robotoMedium.copyWith(fontSize: Dimensions.fontSizeDefault)),
          for(final PrescriptionOfferItemModel item in unavailableItems) ...[
            const SizedBox(height: Dimensions.paddingSizeSmall),
            _UnavailableItemWidget(item: item),
          ],
        ])),

      ]);
    }

    if(request.canSubmitOffer ?? false) {
      return Column(children: [

        _CardWidget(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [

          Text('add_available_medicine'.tr, style: robotoMedium.copyWith(fontSize: Dimensions.fontSizeDefault)),
          const SizedBox(height: Dimensions.paddingSizeSmall),

          MedicineDropdownWidget(
            requestId: requestId,
            allowOutOfStock: true,
            onSelected: (medicine) => controller.addOfferLine(medicine),
            builder: (open) => InkWell(
              onTap: open,
              borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeDefault, vertical: Dimensions.paddingSizeSmall),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
                  border: Border.all(color: Theme.of(context).disabledColor.withValues(alpha: 0.5)),
                ),
                child: Row(children: [
                  Expanded(child: Text('select_medicine'.tr, style: robotoRegular.copyWith(color: Theme.of(context).hintColor))),
                  Icon(Icons.arrow_drop_down, color: Theme.of(context).hintColor),
                ]),
              ),
            ),
          ),

          if(controller.offerLines.isNotEmpty) ...[
            const SizedBox(height: Dimensions.paddingSizeSmall),
            _LinesWidget(rows: [
              for(int index = 0; index < controller.offerLines.length; index++) _EditableLineWidget(
                line: controller.offerLines[index],
                onDecrement: () => controller.decrementQuantity(index),
                onIncrement: () => controller.incrementQuantity(index),
              ),
            ]),
          ],

        ])),
        const SizedBox(height: Dimensions.paddingSizeDefault),

        _CardWidget(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [

          Row(children: [
            Expanded(child: Text('add_unavailable_medicine'.tr, style: robotoMedium.copyWith(fontSize: Dimensions.fontSizeDefault))),
            if(controller.unavailableLines.length < PrescriptionRequestController.maxUnavailableLines) CustomButtonWidget(
              buttonText: 'add'.tr,
              icon: Icons.add,
              height: 36,
              takeMinimumWidth: true,
              padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeDefault),
              onPressed: controller.addUnavailableLine,
            ),
          ]),

          for(int index = 0; index < controller.unavailableLines.length; index++) ...[
            const SizedBox(height: Dimensions.paddingSizeSmall),
            UnavailableMedicineEntryWidget(
              key: ValueKey(controller.unavailableLines[index].key),
              requestId: requestId,
              index: index,
              line: controller.unavailableLines[index],
              controller: controller,
              lineBuilder: (line, {required onDecrement, required onIncrement}) => _EditableLineWidget(
                line: line, onDecrement: onDecrement, onIncrement: onIncrement,
              ),
              medicineBuilder: (medicine, {required onDelete}) => _MedicineRowWidget(
                image: medicine.imageFullUrl, name: medicine.name, subtitle: medicine.subtitle, price: medicine.price,
                trailing: QuantityButtonWidget(isIncrement: false, size: 22, showRemoveIcon: true, onTap: onDelete),
              ),
            ),
          ],

        ])),

      ]);
    }

    if(request.offerBlockedReason != null && request.offerBlockedReason!.isNotEmpty) {
      return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(Icons.info_outline, size: 16, color: Theme.of(context).hintColor),
        const SizedBox(width: Dimensions.paddingSizeExtraSmall),
        Expanded(child: Text(
          request.offerBlockedReason!,
          style: robotoRegular.copyWith(fontSize: Dimensions.fontSizeSmall, color: Theme.of(context).hintColor),
        )),
      ]);
    }

    return const SizedBox();
  }
}

class _OfferItemRowWidget extends StatelessWidget {
  final PrescriptionOfferItemModel item;
  const _OfferItemRowWidget({required this.item});

  @override
  Widget build(BuildContext context) {
    return _MedicineRowWidget(
      image: item.imageFullUrl, name: item.name, subtitle: item.strength ?? item.unitType, price: item.price,
      trailing: _QuantityBoxWidget(quantity: item.quantity ?? 0),
    );
  }
}

class _UnavailableItemWidget extends StatelessWidget {
  final PrescriptionOfferItemModel item;
  const _UnavailableItemWidget({required this.item});

  @override
  Widget build(BuildContext context) {
    final List<PrescriptionOfferItemModel> alternatives = item.alternatives ?? [];
    final TextStyle labelStyle = robotoRegular.copyWith(fontSize: Dimensions.fontSizeSmall, color: Theme.of(context).hintColor);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(Dimensions.paddingSizeSmall),
      decoration: BoxDecoration(
        color: Theme.of(context).disabledColor.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('unavailable_medicine'.tr, style: labelStyle),
        // A store medicine (has an item id) shows as a row with its price; a typed name as text.
        if(item.itemId != null)
          _MedicineRowWidget(
            image: item.imageFullUrl, name: item.name, subtitle: item.strength ?? item.unitType, price: item.price,
            trailing: const SizedBox(),
          )
        else ...[
          const SizedBox(height: Dimensions.paddingSizeExtraSmall),
          Text(item.name ?? '', style: robotoMedium.copyWith(fontSize: Dimensions.fontSizeSmall)),
        ],
        if(alternatives.isNotEmpty) ...[
          Divider(height: Dimensions.paddingSizeLarge, color: Theme.of(context).disabledColor.withValues(alpha: 0.3)),
          Text('alternative_medicine'.tr, style: labelStyle),
          for(int index = 0; index < alternatives.length; index++) ...[
            if(index > 0) Divider(height: 1, color: Theme.of(context).disabledColor.withValues(alpha: 0.3)),
            _OfferItemRowWidget(item: alternatives[index]),
          ],
        ],
      ]),
    );
  }
}

/// A picked medicine with its stepper: delete at 1, + disabled at stock.
class _EditableLineWidget extends StatelessWidget {
  final PrescriptionOfferLine line;
  final VoidCallback onDecrement;
  final VoidCallback onIncrement;
  const _EditableLineWidget({required this.line, required this.onDecrement, required this.onIncrement});

  @override
  Widget build(BuildContext context) {
    final PrescriptionMedicineModel medicine = line.medicine;
    final bool isMaxed = medicine.stock != null && line.quantity >= medicine.stock!;
    return _MedicineRowWidget(
      image: medicine.imageFullUrl, name: medicine.name, subtitle: medicine.subtitle, price: medicine.price,
      trailing: Row(mainAxisSize: MainAxisSize.min, children: [
        QuantityButtonWidget(isIncrement: false, size: 22, showRemoveIcon: line.quantity == 1, onTap: onDecrement),
        _QuantityBoxWidget(quantity: line.quantity),
        QuantityButtonWidget(
          isIncrement: true, size: 22,
          color: isMaxed ? Theme.of(context).disabledColor : null,
          onTap: isMaxed ? null : onIncrement,
        ),
      ]),
    );
  }
}

/// Rows on a tinted panel, divided like the design's medicine list.
class _LinesWidget extends StatelessWidget {
  final List<Widget> rows;
  const _LinesWidget({required this.rows});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeSmall),
      decoration: BoxDecoration(
        color: Theme.of(context).disabledColor.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
      ),
      child: Column(children: [
        for(int index = 0; index < rows.length; index++) ...[
          if(index > 0) Divider(height: 1, color: Theme.of(context).disabledColor.withValues(alpha: 0.3)),
          rows[index],
        ],
      ]),
    );
  }
}

class _MedicineRowWidget extends StatelessWidget {
  final String? image;
  final String? name;
  final String? subtitle;
  final double? price;
  final Widget trailing;
  const _MedicineRowWidget({this.image, this.name, this.subtitle, this.price, required this.trailing});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: Dimensions.paddingSizeSmall),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [

        Row(children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(Dimensions.radiusSmall),
            child: CustomImageWidget(image: image ?? '', height: 35, width: 35, fit: BoxFit.cover),
          ),
          const SizedBox(width: Dimensions.paddingSizeSmall),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(name ?? '', maxLines: 1, overflow: TextOverflow.ellipsis, style: robotoMedium.copyWith(fontSize: Dimensions.fontSizeSmall)),
            if(subtitle != null && subtitle!.isNotEmpty) Text(
              subtitle!, maxLines: 1, overflow: TextOverflow.ellipsis,
              style: robotoRegular.copyWith(fontSize: Dimensions.fontSizeExtraSmall, color: Theme.of(context).hintColor),
            ),
          ])),
        ]),
        const SizedBox(height: Dimensions.paddingSizeExtraSmall),

        Row(children: [
          Expanded(child: Text(PriceConverterHelper.convertPrice(price), style: robotoMedium.copyWith(fontSize: Dimensions.fontSizeSmall))),
          trailing,
        ]),

      ]),
    );
  }
}

class _QuantityBoxWidget extends StatelessWidget {
  final int quantity;
  const _QuantityBoxWidget({required this.quantity});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeSmall, vertical: 3),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(Dimensions.radiusSmall),
      ),
      child: Text(quantity.toString(), style: robotoMedium),
    );
  }
}

class _ActionBarWidget extends StatelessWidget {
  final PrescriptionRequestController controller;
  final int requestId;
  final VoidCallback onCancel;
  const _ActionBarWidget({required this.controller, required this.requestId, required this.onCancel});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(Dimensions.paddingSizeDefault),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        boxShadow: [BoxShadow(color: Theme.of(context).disabledColor.withValues(alpha: 0.2), spreadRadius: 0, blurRadius: 8, offset: const Offset(0, -3))],
      ),
      child: SafeArea(
        top: false,
        child: Row(children: [

          Expanded(child: CustomButtonWidget(
            buttonText: 'cancel'.tr,
            color: Theme.of(context).disabledColor.withValues(alpha: 0.2),
            textColor: Theme.of(context).textTheme.bodyLarge!.color,
            height: 50,
            onPressed: onCancel,
          )),
          const SizedBox(width: Dimensions.paddingSizeDefault),

          Expanded(child: CustomButtonWidget(
            buttonText: 'submit'.tr,
            isLoading: controller.isSubmitting,
            height: 50,
            onPressed: controller.isSubmitting ? null : () => controller.submitOffer(requestId),
          )),

        ]),
      ),
    );
  }
}
