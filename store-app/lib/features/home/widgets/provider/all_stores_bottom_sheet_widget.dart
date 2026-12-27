import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:sixam_mart_store/features/home/controllers/provider_my_stores_controller.dart';
import 'package:sixam_mart_store/features/home/widgets/provider/my_stores_section_widget.dart';
import 'package:sixam_mart_store/util/dimensions.dart';
import 'package:sixam_mart_store/util/styles.dart';

class AllStoresBottomSheetWidget extends StatelessWidget {
  const AllStoresBottomSheetWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return GetBuilder<ProviderMyStoresController>(builder: (myStoresController) {
      final storeList = myStoresController.storeList ?? [];
      return Padding(
        padding: const EdgeInsets.fromLTRB(Dimensions.paddingSizeLarge, Dimensions.paddingSizeSmall, Dimensions.paddingSizeLarge, Dimensions.paddingSizeLarge),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Align(
            alignment: Alignment.centerRight,
            child: IconButton(
              onPressed: () => Get.back(),
              icon: Icon(Icons.close, color: Theme.of(context).disabledColor),
            ),
          ),

          Text('all_stores'.tr, style: robotoMedium.copyWith(fontSize: Dimensions.fontSizeExtraLarge)),
          const SizedBox(height: Dimensions.paddingSizeDefault),

          Flexible(child: ListView.separated(
            shrinkWrap: true,
            itemCount: storeList.length,
            separatorBuilder: (context, index) => const SizedBox(height: Dimensions.paddingSizeSmall),
            itemBuilder: (context, index) {
              return InkWell(
                onTap: () => openStore(storeList[index]),
                borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
                child: Container(
                  padding: const EdgeInsets.all(Dimensions.paddingSizeDefault),
                  decoration: BoxDecoration(
                    color: Theme.of(context).disabledColor.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
                  ),
                  child: Row(children: [
                    Expanded(child: StoreTitleWidget(store: storeList[index])),
                    Icon(Icons.chevron_right_rounded, color: Theme.of(context).disabledColor),
                  ]),
                ),
              );
            },
          )),
        ]),
      );
    });
  }
}
