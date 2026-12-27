import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:sixam_mart_store/features/provider_profile/controllers/store_management_controller.dart';
import 'package:sixam_mart_store/features/provider_profile/domain/models/managed_store_model.dart';
import 'package:sixam_mart_store/features/provider_profile/widgets/managed_store_card_widget.dart';
import 'package:sixam_mart_store/features/provider_profile/widgets/provider_shimmer_widgets.dart';
import 'package:sixam_mart_store/util/debouncer.dart';
import 'package:sixam_mart_store/util/dimensions.dart';
import 'package:sixam_mart_store/util/styles.dart';

/// One tab of Store Management: the count, the search, and the paginated rows of `GET business/stores?type=`.
class ManagedStoreListWidget extends StatefulWidget {
  final String type;
  const ManagedStoreListWidget({super.key, required this.type});

  @override
  State<ManagedStoreListWidget> createState() => _ManagedStoreListWidgetState();
}

class _ManagedStoreListWidgetState extends State<ManagedStoreListWidget> with AutomaticKeepAliveClientMixin {
  final TextEditingController _searchController = TextEditingController();
  final Debouncer _debouncer = Debouncer();
  bool _isSearching = false;

  @override
  bool get wantKeepAlive => true;

  @override
  void dispose() {
    _searchController.dispose();
    _debouncer.dispose();
    super.dispose();
  }

  void _closeSearch(StoreManagementController controller) {
    _searchController.clear();
    setState(() => _isSearching = false);
    if(controller.search(widget.type).isNotEmpty) {
      controller.getStoreList(widget.type, search: '');
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return GetBuilder<StoreManagementController>(builder: (controller) {
      final List<ManagedStoreModel>? storeList = controller.storeList(widget.type);
      // Hidden only when the tab truly has no stores: not while loading, and not when a search
      // came back empty, since the search box is the way out of that search.
      final bool hideHeader = storeList != null && storeList.isEmpty && !_isSearching && controller.search(widget.type).isEmpty;

      return Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(Dimensions.paddingSizeDefault, Dimensions.paddingSizeDefault, Dimensions.paddingSizeDefault, Dimensions.paddingSizeSmall),
          child: SizedBox(height: 40, child: hideHeader ? const SizedBox.shrink() : storeList == null && !_isSearching ? const Row(children: [
            ShimmerBox(height: 18, width: 110),
            Spacer(),
            ShimmerBox(height: 40, width: 40, radius: Dimensions.radiusDefault),
          ]) : Row(children: [
            Expanded(child: _isSearching ? TextField(
              controller: _searchController,
              autofocus: true,
              textInputAction: TextInputAction.search,
              style: robotoRegular.copyWith(fontSize: Dimensions.fontSizeDefault),
              decoration: InputDecoration(
                hintText: 'search_store'.tr,
                hintStyle: robotoRegular.copyWith(color: Theme.of(context).hintColor),
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeSmall, vertical: Dimensions.paddingSizeSmall),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
                  borderSide: BorderSide(color: Theme.of(context).disabledColor.withValues(alpha: 0.3)),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
                  borderSide: BorderSide(color: Theme.of(context).disabledColor.withValues(alpha: 0.3)),
                ),
              ),
              onChanged: (text) => _debouncer.run(() => controller.getStoreList(widget.type, search: text.trim())),
              onSubmitted: (text) => controller.getStoreList(widget.type, search: text.trim()),
            ) : Text(
              '${(widget.type == StoreManagementController.requested ? 'request_stores' : 'stores').tr} (${controller.total(widget.type)})',
              style: robotoMedium.copyWith(fontSize: Dimensions.fontSizeDefault),
            )),
            const SizedBox(width: Dimensions.paddingSizeSmall),

            InkWell(
              onTap: () => _isSearching ? _closeSearch(controller) : setState(() => _isSearching = true),
              borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
              child: Container(
                height: 40, width: 40,
                decoration: BoxDecoration(
                  color: Theme.of(context).disabledColor.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
                  border: Border.all(color: Theme.of(context).disabledColor.withValues(alpha: 0.3)),
                ),
                child: Icon(_isSearching ? Icons.close : Icons.search, color: Theme.of(context).hintColor, size: 22),
              ),
            ),
          ])),
        ),

        Expanded(child: RefreshIndicator(
          onRefresh: () => controller.getStoreList(widget.type),
          child: storeList == null ? ListView.separated(
            physics: const NeverScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(Dimensions.paddingSizeDefault, Dimensions.paddingSizeExtraSmall, Dimensions.paddingSizeDefault, Dimensions.paddingSizeDefault),
            itemCount: 6,
            separatorBuilder: (context, index) => const SizedBox(height: Dimensions.paddingSizeSmall),
            itemBuilder: (context, index) => const ManagedStoreCardShimmer(),
          ) : storeList.isEmpty ? ListView(children: [
            Padding(
              padding: const EdgeInsets.only(top: 200),
              child: Center(child: Text('no_store_found'.tr, style: robotoRegular.copyWith(color: Theme.of(context).hintColor))),
            ),
          ]) : NotificationListener<ScrollNotification>(
            onNotification: (notification) {
              if(notification.metrics.extentAfter < 300) {
                controller.loadMore(widget.type);
              }
              return false;
            },
            child: ListView.separated(
              physics: const AlwaysScrollableScrollPhysics(),
              // Bottom space keeps the last card clear of the add button.
              padding: const EdgeInsets.fromLTRB(Dimensions.paddingSizeDefault, Dimensions.paddingSizeExtraSmall, Dimensions.paddingSizeDefault, 90),
              itemCount: storeList.length + (controller.isPaginating(widget.type) ? 1 : 0),
              separatorBuilder: (context, index) => const SizedBox(height: Dimensions.paddingSizeSmall),
              itemBuilder: (context, index) {
                if(index == storeList.length) {
                  return const Center(child: Padding(padding: EdgeInsets.all(Dimensions.paddingSizeSmall), child: CircularProgressIndicator()));
                }
                return ManagedStoreCardWidget(store: storeList[index], type: widget.type);
              },
            ),
          ),
        )),
      ]);
    });
  }
}
