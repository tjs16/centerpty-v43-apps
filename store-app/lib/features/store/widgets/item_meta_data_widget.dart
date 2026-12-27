import 'dart:io';

import 'package:dotted_border/dotted_border.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:sixam_mart_store/common/widgets/custom_card.dart';
import 'package:sixam_mart_store/common/widgets/custom_image_widget.dart';
import 'package:sixam_mart_store/common/widgets/custom_text_field_widget.dart';
import 'package:sixam_mart_store/common/widgets/custom_tool_tip_widget.dart';
import 'package:sixam_mart_store/features/store/controllers/store_controller.dart';
import 'package:sixam_mart_store/features/store/widgets/invalid_image_view_widget.dart';
import 'package:sixam_mart_store/features/store/widgets/meta_seo_item_widget.dart';
import 'package:sixam_mart_store/util/debouncer.dart';
import 'package:sixam_mart_store/util/dimensions.dart';
import 'package:sixam_mart_store/util/styles.dart';

/// SEO meta data of an item: title, description, image and robots settings, kept in [StoreController].
class ItemMetaDataWidget extends StatelessWidget {
  final StoreController storeController;
  final TextEditingController metaTitleController;
  final FocusNode metaTitleNode;
  final TextEditingController metaDescriptionController;
  final FocusNode metaDescriptionNode;
  final Debouncer metaImagePickDebouncer;
  final TextEditingController maxSnippetController;
  final TextEditingController maxVideoPreviewController;
  /// The saved image of an item being edited.
  final String? metaImageUrl;
  final bool isRequired;
  const ItemMetaDataWidget({
    super.key, required this.storeController, required this.metaTitleController, required this.metaTitleNode,
    required this.metaDescriptionController, required this.metaDescriptionNode, required this.metaImagePickDebouncer,
    required this.maxSnippetController, required this.maxVideoPreviewController, this.metaImageUrl, this.isRequired = false,
  });

  @override
  Widget build(BuildContext context) {
    return Column( crossAxisAlignment: CrossAxisAlignment.start, children: [
      const SizedBox(height: Dimensions.paddingSizeDefault),
      Text('meta_data'.tr, style: robotoBold),
      const SizedBox(height: Dimensions.paddingSizeSmall),
      Text('meta_data_des'.tr, style: robotoRegular.copyWith(fontSize: Dimensions.fontSizeSmall, color: Theme.of(context).disabledColor)),
      const SizedBox(height: Dimensions.paddingSizeSmall),
      CustomCard(width: context.width, padding: const EdgeInsets.all(Dimensions.paddingSizeDefault),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          CustomTextFieldWidget(
            hintText: 'title'.tr,
            labelText: 'title'.tr,
            controller: metaTitleController,
            capitalization: TextCapitalization.words,
            focusNode: metaTitleNode,
            nextFocus: metaDescriptionNode,
            showTitle: false,
            required: isRequired
          ),
          const SizedBox(height: Dimensions.paddingSizeExtraLarge),

          CustomTextFieldWidget(
            hintText: 'meta_description'.tr,
            labelText: 'description'.tr,
            controller: metaDescriptionController,
            focusNode: metaDescriptionNode,
            capitalization: TextCapitalization.sentences,
            maxLines: 5,
            inputAction: TextInputAction.done,
            nextFocus:  null,
            showTitle: false,
            required: isRequired
          ),
          const SizedBox(height: Dimensions.paddingSizeDefault),
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('meta_image'.tr, style: robotoMedium.copyWith(fontWeight: FontWeight.w600)),
            Text('image_format_and_ratio_for_business_logo'.tr, style: robotoRegular.copyWith(fontSize: Dimensions.fontSizeSmall, color: Theme.of(context).hintColor)),
            const SizedBox(height: Dimensions.paddingSizeSmall),
            Stack(clipBehavior: Clip.none, children: [

              Padding(
                padding: const EdgeInsets.all(2),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
                  child: storeController.pickedMetaImage != null ?
                  Image.file(File(storeController.pickedMetaImage!.path), width: double.infinity, height: 150, fit: BoxFit.cover)
                      : metaImageUrl != null ?
                  CustomImageWidget(image: metaImageUrl!, height: 150, width: double.infinity, fit: BoxFit.cover)
                      : SizedBox(height: 150, width: double.infinity, child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                    Icon(CupertinoIcons.photo_camera_solid, color: Theme.of(context).disabledColor.withValues(alpha: 0.5), size: 30),
                    const SizedBox(height: Dimensions.paddingSizeDefault),
                    Text('click_to_upload'.tr, style: robotoBold.copyWith(fontSize: Dimensions.fontSizeSmall, color: Theme.of(context).disabledColor)),
                  ])
                  )
                )
              ),

              if(storeController.pickedMetaImage != null && !storeController.isMetaImageValid) const InvalidImageViewWidget(),

              Positioned(bottom: 0, right: 0, top: 0, left: 0,
                child: InkWell(
                  onTap: () => metaImagePickDebouncer.run(() => storeController.pickMetaImage()),
                  child: DottedBorder(
                    options: RoundedRectDottedBorderOptions(
                      radius: const Radius.circular(Dimensions.radiusDefault),
                      dashPattern: const [8, 4],
                      strokeWidth: 1,
                      color: Theme.of(context).hintColor
                    ),
                    child: const SizedBox(width: 120, height: 120)
                  )
                )
              ),

              Positioned(
                top: -10, right: -10,
                child: InkWell(
                  onTap: () => metaImagePickDebouncer.run(() => storeController.pickMetaImage()),
                  child: Container(
                    padding: const EdgeInsets.all(Dimensions.paddingSizeExtraSmall),
                    decoration: BoxDecoration(
                      color: Theme.of(context).cardColor,
                      boxShadow: const [BoxShadow(color: Colors.black12, spreadRadius: 0, blurRadius: 5)],
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.blue, width: 0.5)
                    ),
                    child: const Icon(Icons.edit, color: Colors.blue, size: 16)
                  )
                )
              ),
            ]),
          ]),
          const SizedBox(height: Dimensions.paddingSizeDefault),

          Container(
            width: double.infinity, padding: EdgeInsets.all(Dimensions.paddingSizeSmall),
            decoration: BoxDecoration(
              color: Theme.of(context).disabledColor.withValues(alpha: 0.07),
              borderRadius: BorderRadius.circular(Dimensions.radiusDefault)
            ),
            child: Container(
              padding: const EdgeInsets.all(Dimensions.paddingSizeSmall),
              decoration: BoxDecoration(color: Theme.of(context).cardColor, borderRadius: BorderRadius.circular(Dimensions.radiusDefault)),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const SizedBox(height: Dimensions.paddingSizeDefault),
                InkWell(
                  onTap: () {
                    storeController.setMetaIndex('index');
                    storeController.setNoFollow('0');
                    storeController.setNoImageIndex('0');
                    storeController.setNoArchive('0');
                    storeController.setNoSnippet('0');
                  },
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.start,
                    children: [
                      const SizedBox(width: Dimensions.paddingSizeExtraSmall  + 2),
                      SizedBox(
                        height: 20, width: 20,
                        child: RadioGroup<String>(
                          groupValue: storeController.metaIndex,
                          onChanged: (value) {
                            storeController.setMetaIndex(value!);
                            storeController.setNoFollow('0');
                            storeController.setNoImageIndex('0');
                            storeController.setNoArchive('0');
                            storeController.setNoSnippet('0');
                          },
                          child: Radio<String>(value: 'index')
                        )
                      ),
                      const SizedBox(width: Dimensions.paddingSizeSmall),

                      Text('index'.tr, style: robotoRegular.copyWith(fontSize: Dimensions.fontSizeDefault,  color: Theme.of(context).textTheme.bodyLarge?.color)),
                      const SizedBox(width: Dimensions.paddingSizeSmall),

                      CustomToolTipWidget(
                        message: 'allow_search_engines_to_index_this_page'.tr,
                        size: 16
                      ),
                    ]
                  )
                ),
                SizedBox(height: Dimensions.paddingSizeSmall),

                MetaSeoItemWidget(
                  title: 'no_follow'.tr,
                  value: storeController.noFollow == 'nofollow' ? true : false,
                  callback: (bool? value){
                    storeController.setNoFollow(value! ? 'nofollow' : '0');
                  },
                  message: 'instruct_search_engines_not_to_follow_links_from_this_page'.tr
                ),

                MetaSeoItemWidget(
                  title: 'no_image_index'.tr,
                  value: storeController.noImageIndex == 'noimageindex' ? true : false,
                  callback: (bool? value){
                    storeController.setNoImageIndex(value! ? 'noimageindex' : '0');
                  },
                  message: 'prevent_images_from_being_indexed'.tr
                ),
                const SizedBox(height: Dimensions.paddingSizeSmall),

                InkWell(
                  onTap: () {
                    storeController.setMetaIndex('noindex');
                    storeController.setNoFollow('nofollow');
                    storeController.setNoImageIndex('noimageindex');
                    storeController.setNoArchive('noarchive');
                    storeController.setNoSnippet('nosnippet');
                  },
                  child: Row(mainAxisSize: MainAxisSize.min, mainAxisAlignment: MainAxisAlignment.start, children: [
                    const SizedBox(width: Dimensions.paddingSizeExtraSmall  + 2),
                    SizedBox(
                      height: 20, width: 20,
                      child: RadioGroup<String>(
                        groupValue: storeController.metaIndex,
                        onChanged: (value) {
                          storeController.setMetaIndex(value!);
                          storeController.setNoFollow('nofollow');
                          storeController.setNoImageIndex('noimageindex');
                          storeController.setNoArchive('noarchive');
                          storeController.setNoSnippet('nosnippet');
                        },
                        child: Radio<String>(value: 'noindex')
                      )
                    ),
                    const SizedBox(width: Dimensions.paddingSizeSmall),

                    Text('no_index'.tr, style: robotoRegular.copyWith(fontSize: Dimensions.fontSizeDefault,  color: Theme.of(context).textTheme.bodyLarge?.color)),
                    const SizedBox(width: Dimensions.paddingSizeSmall),

                    CustomToolTipWidget(
                      message: 'disallow_search_engines_from_indexing_this_page'.tr,
                      size: 16
                    ),
                  ])
                ),
                SizedBox(height: Dimensions.paddingSizeSmall),

                MetaSeoItemWidget(
                  title: 'no_archive'.tr,
                  value: storeController.noArchive == 'noarchive' ? true : false,
                  callback: (bool? value){
                    storeController.setNoArchive(value! ? 'noarchive' : '0');
                  },
                  message: 'prevent_search_engines_from_caching_this_page'.tr
                ),

                MetaSeoItemWidget(
                  title: 'no_snippet'.tr,
                  value: storeController.noSnippet == 'nosnippet' ? true : false,
                  callback: (bool? value){
                    storeController.setNoSnippet(value! ? 'nosnippet' : '0');
                  },
                  message: 'prevent_search_engines_from_showing_snippet'.tr
                ),

              ])
            )
          ),
          const SizedBox(height: Dimensions.paddingSizeLarge),

          Container(
            width: double.infinity, padding: EdgeInsets.all(Dimensions.paddingSizeSmall),
            decoration: BoxDecoration(
              color: Theme.of(context).disabledColor.withValues(alpha: 0.07),
              borderRadius: BorderRadius.circular(Dimensions.radiusDefault)
            ),
            child: Container(
              padding: const EdgeInsets.all(Dimensions.paddingSizeSmall),
              decoration: BoxDecoration(color: Theme.of(context).cardColor, borderRadius: BorderRadius.circular(Dimensions.radiusDefault)),
              child: Row(children: [
                Expanded(flex: 3,
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    MetaSeoItemWidget(
                      title: 'max_snippet'.tr,
                      value: storeController.maxSnippet == '1' ? true : false,
                      callback: (bool? value){
                        storeController.setMaxSnippet(value! ? '1' : '0');
                      }
                    ),
                    SizedBox(height: Dimensions.paddingSizeSmall),
                    MetaSeoItemWidget(
                      title: 'max_video_preview'.tr,
                      value: storeController.maxVideoPreview == '1' ? true : false,
                      callback: (bool? value){
                        storeController.setMaxVideoPreview(value! ? '1' : '0');
                      }
                    ),
                    SizedBox(height: Dimensions.paddingSizeSmall),
                    MetaSeoItemWidget(
                      title: 'max_image_preview'.tr,
                      value: storeController.maxImagePreview == '1' ? true : false,
                      callback: (bool? value){
                        storeController.setMaxImagePreview(value! ? '1' : '0');
                      }
                    ),
                  ])
                ),
                const SizedBox(width: Dimensions.paddingSizeDefault),

                Expanded(
                  flex: 2,
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    SizedBox(
                      height: 48,
                      child: CustomTextFieldWidget(
                        hintText: 'ex_1'.tr,
                        showLabelText: false,
                        inputType: TextInputType.number,
                        controller: maxSnippetController
                      )
                    ),
                    SizedBox(height: Dimensions.paddingSizeSmall),

                    SizedBox(
                      height: 48,
                      child: CustomTextFieldWidget(
                        hintText: 'ex_1'.tr,
                        showLabelText: false,
                        inputType: TextInputType.number,
                        controller: maxVideoPreviewController
                      )
                    ),
                    SizedBox(height: Dimensions.paddingSizeSmall),

                    Container(
                      height: 48,
                      padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeSmall),
                      decoration: BoxDecoration(
                        border: Border.all(color: Theme.of(context).disabledColor),
                        borderRadius: BorderRadius.circular(Dimensions.radiusDefault)
                      ),
                      child: DropdownButton<String>(
                        icon: Icon(Icons.arrow_drop_down),
                        value: storeController.imagePreviewSelectedType,
                        items: storeController.imagePreviewType.map((String value) {
                          return DropdownMenuItem<String>(
                            value: value,
                            child: Text(value.tr, style: robotoRegular.copyWith(fontSize: Dimensions.fontSizeDefault, color: Theme.of(context).textTheme.bodyLarge?.color))
                          );
                        }).toList(),
                        onChanged: (value) {
                          storeController.setImagePreviewType(value!);
                        },
                        isExpanded: true,
                        underline: const SizedBox()
                      )
                    ),

                  ])
                ),

              ])
            )
          ),
        ])
      ),
    ]
    );
  }
}
