import 'dart:math';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:sixam_mart_store/common/widgets/custom_image_widget.dart';
import 'package:sixam_mart_store/common/widgets/custom_ink_well_widget.dart';
import 'package:sixam_mart_store/common/widgets/custom_text_field_widget.dart';
import 'package:sixam_mart_store/features/prescription_request/controllers/prescription_request_controller.dart';
import 'package:sixam_mart_store/features/prescription_request/domain/models/prescription_medicine_model.dart';
import 'package:sixam_mart_store/util/debouncer.dart';
import 'package:sixam_mart_store/util/dimensions.dart';
import 'package:sixam_mart_store/util/styles.dart';

class MedicineDropdownWidget extends StatefulWidget {
  final int requestId;
  final ValueChanged<PrescriptionMedicineModel> onSelected;
  final Widget Function(VoidCallback open) builder;
  final int? forItemId;
  /// Lets out-of-stock medicines be picked; the offer takes them as unavailable.
  final bool allowOutOfStock;
  const MedicineDropdownWidget({super.key, required this.requestId, required this.onSelected, required this.builder, this.forItemId, this.allowOutOfStock = false});

  static double dropdownHeight(BuildContext context, {double keyboardHeight = 0}) {
    final double screenHeight = MediaQuery.sizeOf(context).height;
    return keyboardHeight > 0 ? min(screenHeight * 0.4, (screenHeight - keyboardHeight) * 0.5) : screenHeight * 0.4;
  }

  @override
  State<MedicineDropdownWidget> createState() => _MedicineDropdownWidgetState();
}

class _MedicineDropdownWidgetState extends State<MedicineDropdownWidget> with WidgetsBindingObserver {
  final OverlayPortalController _overlayController = OverlayPortalController();
  final LayerLink _layerLink = LayerLink();
  final GlobalKey _fieldKey = GlobalKey();
  final TextEditingController _searchController = TextEditingController();
  final Debouncer _debouncer = Debouncer();
  final FocusNode _searchFocus = FocusNode();
  double _lastKeyboardHeight = 0;
  MediaQueryData get _viewMediaQuery => MediaQueryData.fromView(View.of(context));

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _searchFocus.addListener(_onSearchFocusChange);
  }

  /// Leaving the search field ends the search, so the dropdown closes with it.
  void _onSearchFocusChange() {
    if(!_searchFocus.hasFocus && _overlayController.isShowing) {
      _close();
    }
  }

  @override
  void didChangeMetrics() {
    if(!_overlayController.isShowing) {
      return;
    }
    final double keyboardHeight = _viewMediaQuery.viewInsets.bottom;
    final bool keyboardDismissed = _lastKeyboardHeight > 0 && keyboardHeight == 0;
    _lastKeyboardHeight = keyboardHeight;
    if(keyboardDismissed && _searchFocus.hasFocus) {
      _searchFocus.unfocus();
      return;
    }
    setState(() {});
    WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToFitBelow());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    if(_overlayController.isShowing) {
      Get.find<PrescriptionRequestController>().setMedicineDropdownOpen(false, notify: false);
    }
    _searchFocus.removeListener(_onSearchFocusChange);
    _searchFocus.dispose();
    _searchController.dispose();
    _debouncer.dispose();
    super.dispose();
  }

  void _open() {
    if(_overlayController.isShowing) {
      _close();
      return;
    }
    final PrescriptionRequestController controller = Get.find<PrescriptionRequestController>();
    _searchController.clear();
    _debouncer.dispose();
    _lastKeyboardHeight = _viewMediaQuery.viewInsets.bottom;

    controller.setMedicineDropdownOpen(true);
    _overlayController.show();
    controller.searchMedicines(widget.requestId, '', forItemId: widget.forItemId);
    WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToFitBelow());
  }

  void _scrollToFitBelow() {
    if(!mounted || !_overlayController.isShowing) {
      return;
    }
    final RenderBox? fieldBox = _fieldKey.currentContext?.findRenderObject() as RenderBox?;
    final ScrollPosition? position = Scrollable.maybeOf(context)?.position;
    if(fieldBox == null || position == null) {
      return;
    }
    final MediaQueryData mediaQuery = _viewMediaQuery;
    final double keyboardHeight = mediaQuery.viewInsets.bottom;
    final double bottomLimit = mediaQuery.size.height - max(keyboardHeight, mediaQuery.padding.bottom);
    final double fieldBottom = fieldBox.localToGlobal(Offset(0, fieldBox.size.height)).dy;
    final double dropdownBottom = fieldBottom + MedicineDropdownWidget.dropdownHeight(context, keyboardHeight: keyboardHeight) + Dimensions.paddingSizeDefault;
    final double shortBy = dropdownBottom - bottomLimit;
    if(shortBy <= 0) {
      return;
    }
    position.animateTo(
      (position.pixels + shortBy).clamp(position.minScrollExtent, position.maxScrollExtent),
      duration: const Duration(milliseconds: 250), curve: Curves.easeOut,
    );
  }

  void _close() {
    if(!_overlayController.isShowing) {
      return;
    }
    _debouncer.dispose();
    _overlayController.hide();
    Get.find<PrescriptionRequestController>().setMedicineDropdownOpen(false);
  }

  void _onSearchChanged(String text) {
    setState(() {});
    _debouncer.run(() => Get.find<PrescriptionRequestController>().searchMedicines(widget.requestId, text.trim(), forItemId: widget.forItemId));
  }

  void _clearSearch() {
    _searchController.clear();
    _onSearchChanged('');
  }

  void _select(PrescriptionMedicineModel medicine) {
    _close();
    widget.onSelected(medicine);
  }

  @override
  Widget build(BuildContext context) {
    return CompositedTransformTarget(
      link: _layerLink,
      child: OverlayPortal(
        controller: _overlayController,
        overlayChildBuilder: (overlayContext) {
          final RenderBox? fieldBox = _fieldKey.currentContext?.findRenderObject() as RenderBox?;
          final double width = fieldBox?.size.width ?? 280;
          final double keyboardHeight = _viewMediaQuery.viewInsets.bottom;
          final double maxHeight = MedicineDropdownWidget.dropdownHeight(overlayContext, keyboardHeight: keyboardHeight);

          return Stack(children: [

            Positioned.fill(child: GestureDetector(behavior: HitTestBehavior.translucent, onTap: _close)),

            CompositedTransformFollower(
              link: _layerLink,
              showWhenUnlinked: false,
              targetAnchor: Alignment.bottomLeft,
              followerAnchor: Alignment.topLeft,
              offset: const Offset(0, 4),
              child: Material(
                elevation: 6,
                borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
                color: Theme.of(context).cardColor,
                child: Container(
                  width: width,
                  constraints: BoxConstraints(maxHeight: maxHeight),
                  padding: const EdgeInsets.all(Dimensions.paddingSizeSmall),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [

                    CustomTextFieldWidget(
                      controller: _searchController,
                      focusNode: _searchFocus,
                      hintText: 'search_by_item_name'.tr,
                      prefixIcon: Icons.search,
                      showLabelText: false,
                      inputAction: TextInputAction.search,
                      onChanged: _onSearchChanged,
                      suffixChild: _searchController.text.isNotEmpty ? IconButton(
                        icon: Icon(Icons.close, size: 18, color: Theme.of(context).hintColor),
                        onPressed: _clearSearch,
                      ) : null,
                    ),
                    const SizedBox(height: Dimensions.paddingSizeSmall),

                    Flexible(child: GetBuilder<PrescriptionRequestController>(builder: (controller) => _buildResults(context, controller))),

                  ]),
                ),
              ),
            ),

          ]);
        },
        child: KeyedSubtree(key: _fieldKey, child: widget.builder(_open)),
      ),
    );
  }

  Widget _buildResults(BuildContext context, PrescriptionRequestController controller) {
    final List<PrescriptionMedicineModel>? others = controller.medicineList;
    final List<PrescriptionMedicineModel> alternatives = controller.alternativeMedicineList ?? [];
    if(others == null) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: Dimensions.paddingSizeDefault),
        child: Center(child: SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2))),
      );
    }
    if(others.isEmpty && alternatives.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: Dimensions.paddingSizeDefault),
        child: Text('no_item_found'.tr, style: robotoRegular.copyWith(color: Theme.of(context).hintColor)),
      );
    }

    return ListView(shrinkWrap: true, padding: EdgeInsets.zero, children: [
      if(alternatives.isNotEmpty) ...[
        _buildSectionTitle('alternative_medicine'.tr),
        ...alternatives.map((medicine) => _buildRow(context, controller, medicine)),
      ],
      if(others.isNotEmpty) ...[
        ...others.map((medicine) => _buildRow(context, controller, medicine)),
      ],
    ]);
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: Dimensions.paddingSizeSmall),
      child: Text(title, style: robotoRegular.copyWith(fontSize: Dimensions.fontSizeSmall)),
    );
  }

  Widget _buildRow(BuildContext context, PrescriptionRequestController controller, PrescriptionMedicineModel medicine) {
    return MedicineTileWidget(medicine: medicine, isDisabled: (!widget.allowOutOfStock && medicine.stock == 0) || controller.isAdded(medicine), onTap: () => _select(medicine));
  }
}

class MedicineTileWidget extends StatelessWidget {
  final PrescriptionMedicineModel medicine;
  final bool isDisabled;
  final VoidCallback? onTap;
  const MedicineTileWidget({super.key, required this.medicine, required this.isDisabled, this.onTap});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: Dimensions.paddingSizeSmall),
      child: Opacity(
        opacity: isDisabled ? 0.5 : 1,
        child: CustomInkWellWidget(
          radius: Dimensions.radiusDefault,
          onTap: isDisabled ? null : onTap,
          child: Container(
            padding: const EdgeInsets.all(Dimensions.paddingSizeSmall),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
              border: Border.all(color: Theme.of(context).disabledColor.withValues(alpha: 0.3)),
            ),
            child: Row(children: [

              ClipRRect(
                borderRadius: BorderRadius.circular(Dimensions.radiusSmall),
                child: CustomImageWidget(image: medicine.imageFullUrl ?? '', height: 45, width: 45, fit: BoxFit.cover),
              ),
              const SizedBox(width: Dimensions.paddingSizeSmall),

              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(
                  medicine.name ?? '', maxLines: 1, overflow: TextOverflow.ellipsis,
                  style: robotoMedium.copyWith(fontSize: Dimensions.fontSizeSmall),
                ),
                if(medicine.subtitle != null && medicine.subtitle!.isNotEmpty) Text(
                  medicine.subtitle!, maxLines: 1, overflow: TextOverflow.ellipsis,
                  style: robotoRegular.copyWith(fontSize: Dimensions.fontSizeExtraSmall, color: Theme.of(context).hintColor),
                ),
                if(medicine.stock != null) Text(
                  '${'stock_qty'.tr} ${medicine.stock}',
                  style: robotoRegular.copyWith(fontSize: Dimensions.fontSizeExtraSmall),
                ),
              ])),

            ]),
          ),
        ),
      ),
    );
  }
}
