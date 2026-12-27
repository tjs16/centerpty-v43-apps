import 'package:flutter/material.dart';
import 'package:flutter_typeahead/flutter_typeahead.dart';
import 'package:get/get.dart';
import 'package:sixam_mart_store/common/widgets/custom_ink_well_widget.dart';
import 'package:sixam_mart_store/common/widgets/custom_text_field_widget.dart';
import 'package:sixam_mart_store/features/prescription_request/controllers/prescription_request_controller.dart';
import 'package:sixam_mart_store/features/prescription_request/domain/models/prescription_medicine_model.dart';
import 'package:sixam_mart_store/features/prescription_request/widgets/medicine_dropdown_widget.dart';
import 'package:sixam_mart_store/util/dimensions.dart';
import 'package:sixam_mart_store/util/styles.dart';

/// One unavailable medicine: a typed name, its alternatives and the link that adds more.
/// Key it by [PrescriptionUnavailableLine.key] so the typed text stays with its entry.
class UnavailableMedicineEntryWidget extends StatefulWidget {
  final int requestId;
  final int index;
  final PrescriptionUnavailableLine line;
  final PrescriptionRequestController controller;
  final Widget Function(PrescriptionOfferLine line, {required VoidCallback onDecrement, required VoidCallback onIncrement}) lineBuilder;
  /// A picked unavailable medicine: the medicine row with only a delete button, no count.
  final Widget Function(PrescriptionMedicineModel medicine, {required VoidCallback onDelete}) medicineBuilder;
  const UnavailableMedicineEntryWidget({
    super.key, required this.requestId, required this.index, required this.line, required this.controller,
    required this.lineBuilder, required this.medicineBuilder,
  });

  @override
  State<UnavailableMedicineEntryWidget> createState() => _UnavailableMedicineEntryWidgetState();
}

class _UnavailableMedicineEntryWidgetState extends State<UnavailableMedicineEntryWidget> with WidgetsBindingObserver {
  late final TextEditingController _nameController = TextEditingController(text: widget.line.name);
  final FocusNode _nameFocus = FocusNode();
  final SuggestionsController<PrescriptionMedicineModel> _suggestionsController = SuggestionsController();
  final GlobalKey _fieldKey = GlobalKey();
  double _lastKeyboardHeight = 0;

  /// Read from the view: the Scaffold body's MediaQuery has the keyboard inset removed.
  MediaQueryData get _viewMediaQuery => MediaQueryData.fromView(View.of(context));

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _nameFocus.addListener(_onNameFocusChange);
    // Entries only appear from "+ Add": bring the new card into view.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if(mounted) {
        Scrollable.ensureVisible(
          context, duration: const Duration(milliseconds: 300), curve: Curves.easeOut,
          alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
        );
      }
    });
  }

  /// Focus opens the suggestions with bottom room to show them; done with the name: they close with the field.
  void _onNameFocusChange() {
    widget.controller.setNameSuggestionsOpen(_nameFocus.hasFocus);
    if(_nameFocus.hasFocus) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToFitSuggestions());
    } else {
      _suggestionsController.close();
    }
  }

  /// Scrolls the page up until the suggestions fit between the field and the keyboard, like the medicine dropdown.
  void _scrollToFitSuggestions() {
    if(!mounted || !_nameFocus.hasFocus) {
      return;
    }
    final RenderBox? fieldBox = _fieldKey.currentContext?.findRenderObject() as RenderBox?;
    final ScrollPosition? position = Scrollable.maybeOf(context)?.position;
    if(fieldBox == null || position == null) {
      return;
    }
    final MediaQueryData mediaQuery = _viewMediaQuery;
    final double keyboardHeight = mediaQuery.viewInsets.bottom;
    final double bottomLimit = mediaQuery.size.height - (keyboardHeight > mediaQuery.padding.bottom ? keyboardHeight : mediaQuery.padding.bottom);
    final double fieldBottom = fieldBox.localToGlobal(Offset(0, fieldBox.size.height)).dy;
    final double shortBy = fieldBottom + _suggestionsHeight(keyboardHeight) + Dimensions.paddingSizeDefault - bottomLimit;
    if(shortBy <= 0) {
      return;
    }
    position.animateTo(
      (position.pixels + shortBy).clamp(position.minScrollExtent, position.maxScrollExtent),
      duration: const Duration(milliseconds: 250), curve: Curves.easeOut,
    );
  }

  double _suggestionsHeight(double keyboardHeight) => MedicineDropdownWidget.dropdownHeight(context, keyboardHeight: keyboardHeight);

  @override
  void didChangeMetrics() {
    final double keyboardHeight = _viewMediaQuery.viewInsets.bottom;
    final bool keyboardDismissed = _lastKeyboardHeight > 0 && keyboardHeight == 0;
    _lastKeyboardHeight = keyboardHeight;
    // Android's back button hides the keyboard but keeps focus: treat it as leaving the field.
    if(keyboardDismissed && _nameFocus.hasFocus) {
      _nameFocus.unfocus();
      return;
    }
    if(_nameFocus.hasFocus) {
      setState(() {}); // the suggestions' max height follows the keyboard
      WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToFitSuggestions());
    }
  }

  @override
  void dispose() {
    if(_nameFocus.hasFocus) {
      widget.controller.setNameSuggestionsOpen(false, notify: false);
    }
    WidgetsBinding.instance.removeObserver(this);
    _nameFocus.removeListener(_onNameFocusChange);
    _nameController.dispose();
    _nameFocus.dispose();
    _suggestionsController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final List<PrescriptionOfferLine> alternatives = widget.line.alternatives;
    final PrescriptionMedicineModel? medicine = widget.line.medicine;
    final TextStyle labelStyle = robotoRegular.copyWith(fontSize: Dimensions.fontSizeSmall, color: Theme.of(context).hintColor);

    return Container(
      padding: const EdgeInsets.all(Dimensions.paddingSizeSmall),
      decoration: BoxDecoration(
        color: Theme.of(context).disabledColor.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [

        if(medicine != null) ...[
          Text('unavailable_medicine'.tr, style: labelStyle),
          widget.medicineBuilder(medicine, onDelete: () => widget.controller.removeUnavailableLine(widget.index)),
        ] else ...[
          Row(children: [
            Expanded(child: Text('type_unavailable_medicine_name'.tr, style: labelStyle)),
            CustomInkWellWidget(
              radius: Dimensions.radiusSmall,
              onTap: () => widget.controller.removeUnavailableLine(widget.index),
              child: Container(
                padding: const EdgeInsets.all(Dimensions.paddingSizeExtraSmall),
                decoration: BoxDecoration(
                  color: Theme.of(context).cardColor,
                  borderRadius: BorderRadius.circular(Dimensions.radiusSmall),
                ),
                child: Icon(Icons.delete_outline, size: 18, color: Theme.of(context).colorScheme.error),
              ),
            ),
          ]),
          const SizedBox(height: Dimensions.paddingSizeExtraSmall),

          // Suggests this store's out-of-stock medicines; text that is not picked stays as the typed name.
          TypeAheadField<PrescriptionMedicineModel>(
            controller: _nameController,
            focusNode: _nameFocus,
            suggestionsController: _suggestionsController,
            showOnFocus: true, // open on focus: an empty field lists every out-of-stock medicine
            hideOnEmpty: true,
            hideOnLoading: true,
            hideOnError: true,
            constraints: BoxConstraints(maxHeight: _suggestionsHeight(_viewMediaQuery.viewInsets.bottom)),
            builder: (context, controller, focusNode) => KeyedSubtree(key: _fieldKey, child: CustomTextFieldWidget(
              controller: controller,
              focusNode: focusNode,
              hintText: 'type_unavailable_medicine_name'.tr,
              showLabelText: false,
              capitalization: TextCapitalization.words,
              inputAction: TextInputAction.done,
              onSubmit: (_) => _nameFocus.unfocus(),
              onChanged: (String text) => widget.controller.setUnavailableName(widget.index, text),
            )),
            suggestionsCallback: (String search) => widget.controller.searchOutOfStockMedicines(widget.requestId, search),
            // The card goes on the list, not the box: with no results the box still holds an empty
            // SizedBox, and a decorated box would show (and shrink away) as an empty strip.
            decorationBuilder: (context, child) => child,
            listBuilder: (context, children) => Material(
              elevation: 6,
              color: Theme.of(context).cardColor,
              borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
              child: ListView(
                primary: null,
                shrinkWrap: true,
                padding: const EdgeInsets.fromLTRB(Dimensions.paddingSizeSmall, Dimensions.paddingSizeSmall, Dimensions.paddingSizeSmall, 0),
                children: children,
              ),
            ),
            itemBuilder: (context, PrescriptionMedicineModel suggestion) => MedicineTileWidget(
              medicine: suggestion, isDisabled: widget.controller.isAdded(suggestion),
            ),
            onSelected: (PrescriptionMedicineModel suggestion) {
              if(widget.controller.selectUnavailableMedicine(widget.index, suggestion)) {
                _nameFocus.unfocus();
              }
            },
          ),
        ],

        if(alternatives.isNotEmpty) ...[
          if(medicine != null)
            Divider(height: Dimensions.paddingSizeLarge, color: Theme.of(context).disabledColor.withValues(alpha: 0.3))
          else
            const SizedBox(height: Dimensions.paddingSizeSmall),
          Text('alternative_medicine'.tr, style: labelStyle),
          for(int index = 0; index < alternatives.length; index++) ...[
            if(index > 0) Divider(height: 1, color: Theme.of(context).disabledColor.withValues(alpha: 0.3)),
            widget.lineBuilder(
              alternatives[index],
              onDecrement: () => widget.controller.decrementAlternative(widget.index, index),
              onIncrement: () => widget.controller.incrementAlternative(widget.index, index),
            ),
          ],
        ],

        if(alternatives.length < PrescriptionRequestController.maxAlternatives) MedicineDropdownWidget(
          requestId: widget.requestId,
          forItemId: medicine?.itemId,
          onSelected: (picked) => widget.controller.addAlternative(widget.index, picked),
          builder: (open) => Padding(
            padding: const EdgeInsets.only(top: Dimensions.paddingSizeSmall),
            child: Center(child: CustomInkWellWidget(
              radius: Dimensions.radiusSmall,
              onTap: open,
              child: Padding(
                padding: const EdgeInsets.all(Dimensions.paddingSizeExtraSmall),
                child: Text(
                  '+ ${'alternative_medicine'.tr}',
                  style: robotoMedium.copyWith(fontSize: Dimensions.fontSizeSmall, color: Theme.of(context).primaryColor),
                ),
              ),
            )),
          ),
        ),

      ]),
    );
  }
}
