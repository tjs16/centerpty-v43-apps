import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:sixam_mart_store/common/widgets/custom_drop_down_button.dart.dart';
import 'package:sixam_mart_store/features/address/controllers/address_controller.dart';
import 'package:sixam_mart_store/features/address/domain/models/zone_model.dart';
import 'package:sixam_mart_store/util/dimensions.dart';
import 'package:sixam_mart_store/util/styles.dart';

/// The zone a delivery man, driver or serviceman works in. The choice stays with the form,
/// so screens sharing [AddressController]'s selected zone are not affected.
class ZoneDropdownWidget extends StatefulWidget {
  final int? selectedZoneId;
  final ValueChanged<int?> onChanged;
  const ZoneDropdownWidget({super.key, required this.selectedZoneId, required this.onChanged});

  @override
  State<ZoneDropdownWidget> createState() => _ZoneDropdownWidgetState();
}

class _ZoneDropdownWidgetState extends State<ZoneDropdownWidget> {
  List<ZoneModel> _zones = [];

  @override
  void initState() {
    super.initState();
    _loadZones();
  }

  Future<void> _loadZones() async {
    final List<ZoneModel>? zones = await Get.find<AddressController>().loadZones();
    if(mounted && zones != null) {
      setState(() => _zones = zones);
    }
  }

  @override
  Widget build(BuildContext context) {
    // The dropdown only accepts a listed value; a saved zone missing from the list stays unshown but is kept.
    final bool isListed = _zones.any((zone) => zone.id == widget.selectedZoneId);

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      RichText(text: TextSpan(children: [
        TextSpan(text: 'zone'.tr, style: robotoRegular.copyWith(fontSize: Dimensions.fontSizeSmall, color: Theme.of(context).disabledColor)),
        TextSpan(text: ' *', style: robotoRegular.copyWith(fontSize: Dimensions.fontSizeSmall, color: Theme.of(context).colorScheme.error)),
      ])),
      const SizedBox(height: Dimensions.paddingSizeExtraSmall),

      CustomDropdownButton(
        hintText: 'select_zone'.tr,
        selectedValue: isListed ? widget.selectedZoneId.toString() : null,
        dropdownMenuItems: _zones.map((zone) => DropdownMenuItem<String>(
          value: zone.id.toString(),
          child: Text(zone.name ?? '', style: robotoRegular),
        )).toList(),
        onChanged: (String? value) => widget.onChanged(int.tryParse(value ?? '')),
      ),
    ]);
  }
}
