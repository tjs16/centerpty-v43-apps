import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:sixam_mart_store/common/widgets/custom_button_widget.dart';
import 'package:sixam_mart_store/common/widgets/custom_image_widget.dart';
import 'package:sixam_mart_store/features/rental_module/common/widgets/search_field_widget.dart';
import 'package:sixam_mart_store/features/store/controllers/store_controller.dart';
import 'package:sixam_mart_store/features/store/domain/models/item_model.dart';
import 'package:sixam_mart_store/util/debouncer.dart';
import 'package:sixam_mart_store/util/dimensions.dart';
import 'package:sixam_mart_store/util/styles.dart';

/// Picks medicines this store sells, the only ones the API accepts as alternatives.
/// Closes with the chosen list on Add, and with null when dismissed.
class AlternativeMedicineBottomSheet extends StatefulWidget {
  final List<Item> selected;
  const AlternativeMedicineBottomSheet({super.key, required this.selected});

  @override
  State<AlternativeMedicineBottomSheet> createState() => _AlternativeMedicineBottomSheetState();
}

class _AlternativeMedicineBottomSheetState extends State<AlternativeMedicineBottomSheet> {
  final TextEditingController _searchController = TextEditingController();
  final Debouncer _searchDebouncer = Debouncer();
  late final List<Item> _selected = [...widget.selected];
  List<Item>? _results;
  bool _isOpen = false;
  int _searchId = 0;

  @override
  void dispose() {
    _searchController.dispose();
    _searchDebouncer.dispose();
    super.dispose();
  }

  Future<void> _search() async {
    final int searchId = ++_searchId;
    setState(() => _results = null);
    // Not StoreController.getItemList: that would replace the All Items list behind this page.
    // shortcut: shows the first 10 matches only, add paging if stores need to scroll past them.
    final ItemModel? model = await Get.find<StoreController>().storeServiceInterface.getItemList(
      offset: '1', type: 'all', search: _searchController.text.trim(),
    );
    // A slower answer for an older search is dropped.
    if(mounted && searchId == _searchId) {
      setState(() => _results = model?.items ?? []);
    }
  }

  void _toggleList() {
    setState(() => _isOpen = !_isOpen);
    if(_isOpen && _results == null) {
      _search();
    }
  }

  void _select(Item item) {
    setState(() {
      _selected.add(item);
      _isOpen = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final List<Item> available = (_results ?? []).where((item) => !_selected.any((selected) => selected.id == item.id)).toList();

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SizedBox(
        height: context.height * 0.65,
        child: Column(children: [
          Stack(children: [
            Align(
              alignment: Alignment.topCenter,
              child: Container(
                height: 5, width: 33,
                margin: const EdgeInsets.only(top: Dimensions.paddingSizeSmall),
                decoration: BoxDecoration(
                  color: Theme.of(context).disabledColor.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(Dimensions.radiusLarge),
                ),
              ),
            ),
            Align(
              alignment: Alignment.topRight,
              child: IconButton(
                icon: Icon(Icons.close, color: Theme.of(context).disabledColor),
                tooltip: 'close'.tr,
                onPressed: () => Navigator.of(context).pop(),
              ),
            ),
          ]),

          Padding(
            padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeLarge),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('add_alternative_medicine'.tr, style: robotoBold.copyWith(fontSize: Dimensions.fontSizeLarge)),
              const SizedBox(height: Dimensions.paddingSizeLarge),

              Container(
                padding: const EdgeInsets.all(Dimensions.paddingSizeSmall),
                decoration: BoxDecoration(
                  color: Theme.of(context).disabledColor.withValues(alpha: 0.06),
                  borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
                ),
                child: InkWell(
                  onTap: _toggleList,
                  borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
                  child: Container(
                    height: 45,
                    padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeDefault),
                    decoration: BoxDecoration(
                      color: Theme.of(context).cardColor,
                      border: Border.all(color: Theme.of(context).disabledColor.withValues(alpha: 0.3)),
                      borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
                    ),
                    child: Row(children: [
                      Expanded(child: Text('select_item'.tr, style: robotoRegular)),
                      Icon(_isOpen ? Icons.arrow_drop_up : Icons.arrow_drop_down),
                    ]),
                  ),
                ),
              ),
            ]),
          ),

          // The open panel takes the space above the buttons and scrolls inside it, so its cards
          // never run under the button bar; the chosen list returns when it closes.
          Expanded(
            child: _isOpen ? _itemPanel(context, available) : ListView(padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeLarge), children: [
              if(_selected.isNotEmpty) ...[
                const SizedBox(height: Dimensions.paddingSizeDefault),
                Text('alternative_medicine_list'.tr, style: robotoBold.copyWith(fontSize: Dimensions.fontSizeDefault)),
                const SizedBox(height: Dimensions.paddingSizeSmall),

                for(int index = 0; index < _selected.length; index++) Padding(
                  padding: const EdgeInsets.only(bottom: Dimensions.paddingSizeSmall),
                  child: _itemRow(context, _selected[index], number: index + 1),
                ),
              ],
              const SizedBox(height: Dimensions.paddingSizeDefault),
            ]),
          ),

          Container(
            padding: const EdgeInsets.symmetric(vertical: Dimensions.paddingSizeDefault, horizontal: Dimensions.paddingSizeLarge),
            decoration: BoxDecoration(
              color: Theme.of(context).cardColor,
              boxShadow: const [BoxShadow(color: Colors.black12, spreadRadius: 0, blurRadius: 5)],
            ),
            child: Row(children: [
              Expanded(
                child: CustomButtonWidget(
                  buttonText: 'reset'.tr,
                  fontSize: Dimensions.fontSizeDefault,
                  onPressed: () => setState(() => _selected.clear()),
                  textColor: Theme.of(context).disabledColor,
                  color: Theme.of(context).disabledColor.withAlpha(20),
                  borderColor: Theme.of(context).disabledColor.withAlpha(100),
                  isBorder: true,
                ),
              ),
              const SizedBox(width: Dimensions.paddingSizeSmall),

              Expanded(child: CustomButtonWidget(buttonText: 'add'.tr, fontSize: Dimensions.fontSizeDefault, onPressed: () => Navigator.of(context).pop(_selected))),
            ]),
          ),
        ]),
      ),
    );
  }

  Widget _itemPanel(BuildContext context, List<Item> available) {
    return Container(
      margin: const EdgeInsets.fromLTRB(Dimensions.paddingSizeLarge, Dimensions.paddingSizeExtraSmall, Dimensions.paddingSizeLarge, Dimensions.paddingSizeDefault),
      padding: const EdgeInsets.all(Dimensions.paddingSizeDefault),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
        boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 15, offset: Offset(0, 6))],
      ),
      child: Column(children: [
        SizedBox(
          height: 45,
          child: SearchFieldWidget(
            fromReview: true,
            controller: _searchController,
            hint: 'search_item_name'.tr,
            suffixIcon: CupertinoIcons.search,
            iconPressed: _search,
            onSubmit: (String _) => _search(),
            onChanged: (String _) => _searchDebouncer.run(_search),
          ),
        ),
        const SizedBox(height: Dimensions.paddingSizeSmall),

        Expanded(
          child: _results == null
              ? const Center(child: CircularProgressIndicator())
              : available.isEmpty
              ? Center(child: Text('no_data_found'.tr, style: robotoRegular))
              : ListView.separated(
                  padding: EdgeInsets.zero,
                  itemCount: available.length,
                  separatorBuilder: (_, _) => const SizedBox(height: Dimensions.paddingSizeSmall),
                  itemBuilder: (context, index) => InkWell(
                    onTap: () => _select(available[index]),
                    borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
                    child: _itemRow(context, available[index]),
                  ),
                ),
        ),
      ]),
    );
  }

  /// With a [number] this is a chosen medicine, showing its stock and a remove button.
  Widget _itemRow(BuildContext context, Item item, {int? number}) {
    return Container(
      padding: const EdgeInsets.all(Dimensions.paddingSizeSmall),
      decoration: BoxDecoration(
        border: Border.all(color: Theme.of(context).disabledColor.withValues(alpha: 0.2)),
        borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
      ),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if(number != null) ...[
          Text('$number.', style: robotoMedium.copyWith(fontSize: Dimensions.fontSizeSmall)),
          const SizedBox(width: Dimensions.paddingSizeExtraSmall),
        ],

        ClipRRect(
          borderRadius: BorderRadius.circular(Dimensions.radiusSmall),
          child: CustomImageWidget(image: item.imageFullUrl ?? '', height: 44, width: 44, fit: BoxFit.cover),
        ),
        const SizedBox(width: Dimensions.paddingSizeExtraSmall),

        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(item.name ?? '', maxLines: 1, overflow: TextOverflow.ellipsis, style: robotoMedium.copyWith(fontSize: Dimensions.fontSizeSmall)),
          const SizedBox(height: 2),
          Text(
            item.shortDescription ?? item.description ?? '', maxLines: 1, overflow: TextOverflow.ellipsis,
            style: robotoRegular.copyWith(fontSize: Dimensions.fontSizeExtraSmall, color: Theme.of(context).disabledColor),
          ),
          if(number != null) ...[
            const SizedBox(height: Dimensions.paddingSizeExtraSmall),
            Text.rich(TextSpan(style: robotoRegular.copyWith(fontSize: Dimensions.fontSizeExtraSmall), children: [
              TextSpan(text: '${'stock_qty'.tr}  ', style: TextStyle(color: Theme.of(context).disabledColor)),
              TextSpan(text: '${item.stock ?? 0}'),
            ])),
          ],
        ])),

        if(number != null) InkWell(
          onTap: () => setState(() => _selected.remove(item)),
          child: Icon(Icons.cancel_outlined, size: 18, color: Theme.of(context).colorScheme.error, semanticLabel: 'remove'.tr),
        ),
      ]),
    );
  }
}
