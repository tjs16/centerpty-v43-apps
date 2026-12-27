import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:sixam_mart_store/common/widgets/custom_app_bar_widget.dart';
import 'package:sixam_mart_store/common/widgets/custom_image_widget.dart';
import 'package:sixam_mart_store/common/widgets/custom_snackbar_widget.dart';
import 'package:sixam_mart_store/common/widgets/item_shimmer_widget.dart';
import 'package:sixam_mart_store/common/widgets/paginated_list_widget.dart';
import 'package:sixam_mart_store/features/category/controllers/category_controller.dart';
import 'package:sixam_mart_store/features/profile/controllers/profile_controller.dart';
import 'package:sixam_mart_store/features/rental_module/common/widgets/search_field_widget.dart';
import 'package:sixam_mart_store/features/store/controllers/store_controller.dart';
import 'package:sixam_mart_store/features/store/domain/models/item_model.dart';
import 'package:sixam_mart_store/features/store/screens/pharmacy_add_item_screen.dart';
import 'package:sixam_mart_store/helper/price_converter_helper.dart';
import 'package:sixam_mart_store/util/dimensions.dart';
import 'package:sixam_mart_store/util/styles.dart';

class ItemGalleryScreen extends StatefulWidget {
  const ItemGalleryScreen({super.key});

  @override
  State<ItemGalleryScreen> createState() => _ItemGalleryScreenState();
}

class _ItemGalleryScreenState extends State<ItemGalleryScreen> {
  final ScrollController _scrollController = ScrollController();
  final TextEditingController _searchController = TextEditingController();
  int? _categoryId;

  @override
  void initState() {
    super.initState();
    Get.find<StoreController>().getGalleryItemList(offset: 1, willUpdate: false);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _load({int offset = 1}) {
    Get.find<StoreController>().getGalleryItemList(offset: offset, name: _searchController.text.trim(), categoryId: _categoryId);
  }

  void _openFilter() {
    final CategoryController categoryController = Get.find<CategoryController>();
    if(categoryController.categoryList == null) {
      categoryController.getCategoryList();
    }
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).cardColor,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(Dimensions.radiusExtraLarge))),
      builder: (_) => _CategoryFilterSheet(
        selectedId: _categoryId,
        onSelected: (int? id) {
          // Not Get.back(): with a snackbar open it closes only the snackbar.
          Navigator.of(context).pop();
          _categoryId = id;
          _load();
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: CustomAppBarWidget(title: 'item_gallery'.tr),
      body: GetBuilder<StoreController>(builder: (storeController) {
        final List<Item>? items = storeController.galleryItemList;

        return SingleChildScrollView(
          controller: _scrollController,
          padding: const EdgeInsets.all(Dimensions.paddingSizeDefault),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            SizedBox(
              height: 45,
              child: SearchFieldWidget(
                fromReview: true,
                controller: _searchController,
                hint: 'search_items'.tr,
                suffixIcon: CupertinoIcons.search,
                iconPressed: _load,
                onSubmit: (String _) => _load(),
              ),
            ),
            const SizedBox(height: Dimensions.paddingSizeDefault),

            Row(children: [
              Expanded(child: Text(
                '${'item_gallery'.tr} (${items == null ? 0 : storeController.gallerySize ?? items.length})',
                style: robotoMedium,
              )),

              InkWell(
                onTap: _openFilter,
                borderRadius: BorderRadius.circular(Dimensions.radiusSmall),
                child: Container(
                  height: 30, width: 30,
                  decoration: BoxDecoration(
                    color: _categoryId != null ? Theme.of(context).primaryColor.withValues(alpha: 0.1) : null,
                    border: Border.all(color: Theme.of(context).disabledColor.withValues(alpha: 0.3)),
                    borderRadius: BorderRadius.circular(Dimensions.radiusSmall),
                  ),
                  child: Icon(Icons.filter_list, size: 16, semanticLabel: 'filter'.tr),
                ),
              ),
            ]),
            const SizedBox(height: Dimensions.paddingSizeDefault),

            if(items == null)
              ...List.generate(6, (_) => const ItemShimmerWidget(isEnabled: true, hasDivider: false))
            else if(items.isEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 100),
                child: Center(child: Text('no_data_found'.tr, style: robotoMedium)),
              )
            else
              PaginatedListWidget(
                scrollController: _scrollController,
                totalSize: storeController.gallerySize,
                offset: storeController.galleryOffset,
                onPaginate: (int? offset) async => _load(offset: offset!),
                productView: ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  padding: EdgeInsets.zero,
                  itemCount: items.length,
                  itemBuilder: (context, index) => _GalleryItemCard(item: items[index]),
                ),
              ),
          ]),
        );
      }),
    );
  }
}

class _GalleryItemCard extends StatelessWidget {
  final Item item;
  const _GalleryItemCard({required this.item});

  void _addToStore() {
    if(Get.find<ProfileController>().profileModel?.stores?.itemSection ?? false) {
      Get.to(() => PharmacyAddItemScreen(item: item));
    } else {
      showCustomSnackBar('this_feature_is_blocked_by_admin'.tr);
    }
  }

  @override
  Widget build(BuildContext context) {
    final String? categoryName = item.categoryIds?.isNotEmpty ?? false ? item.categoryIds!.first.name : null;

    return Container(
      margin: const EdgeInsets.only(bottom: Dimensions.paddingSizeDefault),
      padding: const EdgeInsets.all(Dimensions.paddingSizeSmall),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
        boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 2, spreadRadius: 0)],
      ),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(
          decoration: BoxDecoration(
            border: Border.all(color: Theme.of(context).disabledColor.withValues(alpha: 0.2)),
            borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
            child: CustomImageWidget(image: item.imageFullUrl ?? '', height: 60, width: 60, fit: BoxFit.cover),
          ),
        ),
        const SizedBox(width: Dimensions.paddingSizeSmall),

        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(item.name ?? '', style: robotoMedium.copyWith(fontSize: Dimensions.fontSizeSmall), maxLines: 2, overflow: TextOverflow.ellipsis),
            const SizedBox(height: Dimensions.paddingSizeExtraSmall),

            if(categoryName != null) ...[
              Text(
                '${'category'.tr} : $categoryName',
                style: robotoRegular.copyWith(fontSize: Dimensions.fontSizeExtraSmall, color: Theme.of(context).disabledColor),
                maxLines: 1, overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: Dimensions.paddingSizeExtraSmall),
            ],

            Text(PriceConverterHelper.convertPrice(item.price), style: robotoBold.copyWith(fontSize: Dimensions.fontSizeSmall)),
          ]),
        ),

        PopupMenuButton<void>(
          icon: const Icon(Icons.more_vert, size: 18),
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(),
          itemBuilder: (_) => [PopupMenuItem<void>(onTap: _addToStore, child: Text('add_to_store'.tr, style: robotoRegular))],
        ),
      ]),
    );
  }
}

class _CategoryFilterSheet extends StatelessWidget {
  final int? selectedId;
  final ValueChanged<int?> onSelected;
  const _CategoryFilterSheet({required this.selectedId, required this.onSelected});

  Widget _tile(BuildContext context, String title, int? id) {
    return ListTile(
      title: Text(title, style: robotoRegular),
      trailing: selectedId == id ? Icon(Icons.check, color: Theme.of(context).primaryColor) : null,
      onTap: () => onSelected(id),
    );
  }

  @override
  Widget build(BuildContext context) {
    return GetBuilder<CategoryController>(builder: (categoryController) {
      return ConstrainedBox(
        constraints: BoxConstraints(maxHeight: context.height * 0.7),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Padding(
            padding: const EdgeInsets.all(Dimensions.paddingSizeDefault),
            child: Text('category'.tr, style: robotoBold.copyWith(fontSize: Dimensions.fontSizeLarge)),
          ),

          categoryController.categoryList == null ? const Padding(
            padding: EdgeInsets.all(Dimensions.paddingSizeLarge),
            child: CircularProgressIndicator(),
          ) : Flexible(
            child: ListView(shrinkWrap: true, children: [
              _tile(context, 'all'.tr, null),
              for(final category in categoryController.categoryList!) _tile(context, category.name ?? '', category.id),
            ]),
          ),
        ]),
      );
    });
  }
}
