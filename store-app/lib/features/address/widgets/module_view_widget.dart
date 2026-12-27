import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:sixam_mart_store/features/address/controllers/address_controller.dart';
import 'package:sixam_mart_store/features/auth/controllers/auth_controller.dart';
import 'package:sixam_mart_store/util/dimensions.dart';
import 'package:sixam_mart_store/common/widgets/custom_dropdown_widget.dart';
import 'package:sixam_mart_store/util/styles.dart';

class ModuleViewWidget extends StatelessWidget {
  final bool hasError;
  final VoidCallback? onChanged;
  const ModuleViewWidget({super.key, this.hasError = false, this.onChanged});

  @override
  Widget build(BuildContext context) {
    return GetBuilder<AddressController>(builder: (addressController) {

      List<int> moduleIndexList = [];
      List<DropdownItem<int>> moduleList = [];
      if(addressController.moduleList != null) {
        for(int index=0; index < addressController.moduleList!.length; index++) {
          // A store cannot be opened under these modules.
          if(!const {'parcel', 'ride-share'}.contains(addressController.moduleList![index].moduleType)) {
            moduleIndexList.add(index);
            moduleList.add(DropdownItem<int>(value: index, child: SizedBox(
              child: Padding(
                padding: const EdgeInsets.all(8.0),
                child: Text('${addressController.moduleList![index].moduleName}'),
              ),
            )));
          }
        }
      }

      return addressController.moduleList != null ? Stack(clipBehavior: Clip.none, children: [

        Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
            color: Theme.of(context).cardColor,
            border: hasError ? Border.all(color: Theme.of(context).colorScheme.error)
                : Border.all(color: Theme.of(context).disabledColor, width: 0.3),
          ),
          child: CustomDropdown<int>(
            onChange: (int? value, int index) {
              addressController.selectModuleIndex(value);
              Get.find<AuthController>().getPackageList(moduleId: addressController.moduleList![value!].id);
              onChanged?.call();
            },
            dropdownButtonStyle: DropdownButtonStyle(
              height: 50,
              padding: const EdgeInsets.symmetric(vertical: Dimensions.paddingSizeExtraSmall, horizontal: Dimensions.paddingSizeExtraSmall),
              primaryColor: Theme.of(context).textTheme.bodyLarge!.color,
            ),
            iconColor: Theme.of(context).disabledColor,
            dropdownStyle: DropdownStyle(
              elevation: 10,
              borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
              padding: const EdgeInsets.all(Dimensions.paddingSizeExtraSmall),
            ),
            items: moduleList,
            child: Padding(
              padding: const EdgeInsets.only(left: 8),
              child: Text(addressController.selectedModuleIndex == -1 ? 'select_module'.tr : addressController.moduleList![addressController.selectedModuleIndex!].moduleName.toString()),
            ),
          ),
        ),

        Positioned(
          left: 10, top: -15,
          child: Container(
            decoration: BoxDecoration(
              color: Theme.of(context).cardColor,
            ),
            padding: const EdgeInsets.all(Dimensions.paddingSizeExtraSmall),
            child: RichText(text: TextSpan(
              children: [
                TextSpan(text:'select_module'.tr, style: robotoRegular.copyWith(color: Theme.of(context).disabledColor, fontSize: Dimensions.fontSizeDefault)),
                TextSpan(text:' *'.tr, style: robotoRegular.copyWith(color: Colors.red, fontSize: Dimensions.fontSizeDefault)),
              ],
            )),
          ),
        ),

      ]) : Center(child: Text('not_available_module'.tr));
    });
  }
}
