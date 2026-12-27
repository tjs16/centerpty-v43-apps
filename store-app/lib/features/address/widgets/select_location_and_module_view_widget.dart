import 'dart:collection';

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:geolocator/geolocator.dart';
import 'package:get/get.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:sixam_mart_store/common/widgets/custom_app_bar_widget.dart';
import 'package:sixam_mart_store/common/widgets/custom_asset_image_widget.dart';
import 'package:sixam_mart_store/common/widgets/custom_button_widget.dart';
import 'package:sixam_mart_store/common/widgets/custom_dropdown_widget.dart';
import 'package:sixam_mart_store/common/widgets/custom_snackbar_widget.dart';
import 'package:sixam_mart_store/common/widgets/custom_text_field_widget.dart';
import 'package:sixam_mart_store/features/address/controllers/address_controller.dart';
import 'package:sixam_mart_store/features/address/domain/models/zone_model.dart';
import 'package:sixam_mart_store/features/address/widgets/location_search_dialog_widget.dart';
import 'package:sixam_mart_store/features/address/widgets/module_view_widget.dart';
import 'package:sixam_mart_store/features/address/widgets/permission_dialog_widget.dart';
import 'package:sixam_mart_store/features/address/widgets/pickup_zone_widget.dart';
import 'package:sixam_mart_store/features/address/widgets/zone_selection_widget.dart';
import 'package:sixam_mart_store/features/splash/controllers/splash_controller.dart';
import 'package:sixam_mart_store/helper/validate_check.dart';
import 'package:sixam_mart_store/util/dimensions.dart';
import 'package:sixam_mart_store/util/images.dart';
import 'package:sixam_mart_store/util/styles.dart';

class SelectLocationAndModuleViewWidget extends StatefulWidget {
  final bool fromView;
  final GoogleMapController? mapController;
  final TextEditingController? addressController;
  final FocusNode? addressFocus;
  final List<Widget>? footer;
  final bool forVendorRegistration;
  /// Where the map opens instead of the default location, e.g. an existing store's pin when editing it.
  final LatLng? initialPosition;
  /// The gap between the zone, address and map in the registration layout.
  final double fieldSpacing;
  const SelectLocationAndModuleViewWidget({super.key, required this.fromView, this.mapController, this.addressController, this.addressFocus, this.footer, this.forVendorRegistration = false, this.initialPosition, this.fieldSpacing = Dimensions.paddingSizeExtremeLarge});

  @override
  State<SelectLocationAndModuleViewWidget> createState() => _SelectLocationAndModuleViewWidgetState();
}

class _SelectLocationAndModuleViewWidgetState extends State<SelectLocationAndModuleViewWidget> {

  late CameraPosition _cameraPosition;
  Set<Polygon> _polygons = {};
  GoogleMapController? _mapController;

  @override
  Widget build(BuildContext context) {
    return GetBuilder<AddressController>(builder: (addressController) {

      List<int> zoneIndexList = [];
      List<DropdownItem<int>> zoneList = [];
      // `zoneIds` are the zones the map pin falls inside, known only once the pin is checked.
      // Registration lets the vendor pick any zone first, so it lists them all.
      if(addressController.zoneList != null && (addressController.zoneIds != null || widget.forVendorRegistration)) {
        for(int index = 0; index < addressController.zoneList!.length; index++) {
          zoneIndexList.add(index);
          zoneList.add(DropdownItem<int>(value: index, child: SizedBox(
            child: Padding(
              padding: const EdgeInsets.all(8.0),
              child: Text('${addressController.zoneList![index].name}'),
            ),
          )));
        }
      }

      bool isRentalModule = widget.fromView && addressController.moduleList != null && addressController.selectedModuleIndex != -1 &&
          addressController.moduleList![addressController.selectedModuleIndex!].moduleType == 'rental';

      if(widget.fromView && widget.forVendorRegistration) {
        // No zone chosen yet, so no zone outline either.
        if(addressController.selectedZoneIndex == -1) {
          _polygons = {};
        }
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _registrationZoneField(addressController, zoneList),
          SizedBox(height: widget.fieldSpacing),

          _addressField(),
          SizedBox(height: widget.fieldSpacing),

          mapView(addressController),

          if(widget.footer != null) ...widget.footer!,
        ]);
      }

      // Full screen is the map alone, filling the body; its Set Location button sits on the map.
      if(!widget.fromView) {
        return mapView(addressController);
      }

      return Container(
        decoration: widget.fromView ? BoxDecoration(
          color: Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
          boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 5, spreadRadius: 1)],
        ) : null,
        height: widget.fromView ? null : context.height,
        padding: widget.fromView ? const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeSmall, vertical: Dimensions.paddingSizeDefault) : EdgeInsets.zero,
        child: SizedBox(child: Padding(
          padding: EdgeInsets.all(widget.fromView ? 0 : Dimensions.paddingSizeSmall),
          child: SingleChildScrollView(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const SizedBox(height: Dimensions.paddingSizeExtraSmall),

              widget.fromView ? ZoneSelectionWidget(addressController: addressController, zoneList: zoneList, callBack: (){
                _setPolygon(addressController.zoneList![addressController.selectedZoneIndex!]);
              }) : const SizedBox(),
              SizedBox(height: widget.fromView ? Dimensions.paddingSizeExtremeLarge : 0),

              widget.fromView ? const ModuleViewWidget() : const SizedBox(),
              SizedBox(height: widget.fromView ? Dimensions.paddingSizeExtremeLarge : 0),

              isRentalModule ? const PickupZoneWidget() : const SizedBox(),
              isRentalModule ? const SizedBox(height: Dimensions.paddingSizeExtremeLarge) : const SizedBox(),

              mapView(addressController),

              SizedBox(height: widget.fromView ? Dimensions.paddingSizeExtremeLarge : 0),

              widget.fromView ? _addressField() : const SizedBox(),

              if(widget.fromView && widget.footer != null) ...widget.footer!,

            ]),
          ),
        )),
      );
    });
  }

  Widget _registrationZoneField(AddressController addressController, List<DropdownItem<int>> zoneList) {
    final Color? textColor = Theme.of(context).textTheme.bodyLarge?.color;
    final BoxDecoration fieldDecoration = BoxDecoration(
      color: Theme.of(context).cardColor,
      borderRadius: BorderRadius.circular(Dimensions.radiusMedium),
      border: Border.all(color: textColor?.withValues(alpha: 0.1) ?? Theme.of(context).disabledColor),
    );
    final TextStyle fieldTextStyle = robotoRegular.copyWith(fontSize: Dimensions.fontSizeDefault, color: textColor?.withValues(alpha: 0.8));

    // The server has no zone at all: the same bordered box, showing why none can be picked.
    // While the list is still loading the field simply shows its placeholder.
    if(addressController.zoneList != null && addressController.zoneList!.isEmpty) {
      return Container(
        height: 45,
        width: double.infinity,
        alignment: Alignment.centerLeft,
        padding: const EdgeInsets.symmetric(horizontal: 15),
        decoration: fieldDecoration,
        child: Text(
          'service_not_available_in_this_area'.tr,
          maxLines: 1, overflow: TextOverflow.ellipsis,
          style: fieldTextStyle.copyWith(color: Theme.of(context).disabledColor),
        ),
      );
    }

    // getZoneList() sets the index before the list arrives, so the list is checked too.
    bool zoneSelected() {
      final int? zoneIndex = addressController.selectedZoneIndex;
      return zoneIndex != null && zoneIndex != -1 && zoneIndex < (addressController.zoneList?.length ?? 0);
    }
    final bool hasZone = zoneSelected();

    // A form field, so the form's submit flags a missing zone in place like the text fields.
    // The validator reads the controller live: right after a pick this build's hasZone is stale.
    return FormField<int>(
      validator: (_) => zoneSelected() ? null : 'please_select_zone'.tr,
      builder: (FormFieldState<int> field) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _zoneDropdown(addressController, zoneList, field, hasZone, textColor, fieldTextStyle, field.hasError ? fieldDecoration.copyWith(
          border: Border.all(color: Theme.of(context).colorScheme.error),
        ) : fieldDecoration),

        if(field.hasError) Padding(
          padding: const EdgeInsets.only(left: 12, top: Dimensions.paddingSizeExtraSmall),
          child: Text(field.errorText!, style: robotoRegular.copyWith(fontSize: Dimensions.fontSizeSmall, color: Theme.of(context).colorScheme.error)),
        ),
      ]),
    );
  }

  Widget _zoneDropdown(AddressController addressController, List<DropdownItem<int>> zoneList, FormFieldState<int> field,
      bool hasZone, Color? textColor, TextStyle fieldTextStyle, BoxDecoration fieldDecoration) {
    return Stack(clipBehavior: Clip.none, children: [

      Container(
        decoration: fieldDecoration,
        child: CustomDropdown<int>(
          onChange: (int? value, int index) {
            addressController.setZoneIndex(value);
            _setPolygon(addressController.zoneList![addressController.selectedZoneIndex!]);
            // Re-checks the field now that a zone is picked, which clears its error.
            if(field.hasError) {
              field.validate();
            }
          },
          // 43 + the 1px border on each side = the design's 45.
          dropdownButtonStyle: DropdownButtonStyle(height: 43, primaryColor: textColor),
          // The dropdown already pads its row by 5, so these 10s land the content 15 in from each edge.
          icon: Padding(
            padding: const EdgeInsets.only(right: 10),
            child: SvgPicture.asset(
              Images.caretDown, width: 14, height: 14,
              colorFilter: textColor != null ? ColorFilter.mode(textColor.withValues(alpha: 0.8), BlendMode.srcIn) : null,
            ),
          ),
          dropdownStyle: DropdownStyle(
            elevation: 10,
            borderRadius: BorderRadius.circular(Dimensions.radiusMedium),
            padding: const EdgeInsets.all(Dimensions.paddingSizeExtraSmall),
          ),
          // Its own items, so a picked zone sits where the placeholder was. The picked item is also
          // drawn inside the 43px field, so it is centred by a min height (clamped there) instead of padding.
          items: [for(final DropdownItem<int> item in zoneList) DropdownItem<int>(value: item.value, child: Container(
            constraints: const BoxConstraints(minHeight: 40),
            alignment: Alignment.centerLeft,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Text(
              '${addressController.zoneList![item.value!].name}',
              maxLines: 1, overflow: TextOverflow.ellipsis, style: fieldTextStyle.copyWith(color: textColor),
            ),
          ))],
          child: Padding(
            padding: const EdgeInsets.only(left: 10),
            child: Text(
              hasZone ? addressController.zoneList![addressController.selectedZoneIndex!].name.toString() : '${'operation_zone'.tr}*',
              maxLines: 1, overflow: TextOverflow.ellipsis,
              style: hasZone ? fieldTextStyle.copyWith(color: textColor) : fieldTextStyle,
            ),
          ),
        ),
      ),

      if(hasZone) Positioned(
        left: 10, top: -9,
        child: Container(
          color: Theme.of(context).cardColor,
          padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeExtraSmall),
          child: RichText(text: TextSpan(children: [
            TextSpan(text: 'operation_zone'.tr, style: robotoRegular.copyWith(fontSize: Dimensions.fontSizeSmall, color: Theme.of(context).disabledColor.withValues(alpha: .75))),
            TextSpan(text: ' *', style: robotoRegular.copyWith(fontSize: Dimensions.fontSizeSmall, color: Theme.of(context).colorScheme.error)),
          ])),
        ),
      ),

    ]);
  }

  Widget _addressField() {
    return CustomTextFieldWidget(
      hintText: 'write_store_address'.tr,
      labelText: 'address'.tr,
      controller: widget.addressController,
      focusNode: widget.addressFocus,
      inputAction: TextInputAction.done,
      inputType: TextInputType.text,
      capitalization: TextCapitalization.sentences,
      maxLines: 1,
      required: true,
      validator: (value) => ValidateCheck.validateEmptyText(value, "store_address_field_is_required".tr),
    );
  }

  Widget mapView(AddressController addressController) {
    // Full screen keeps its bottom controls above the iPhone home indicator.
    final double bottomInset = widget.fromView ? 0 : MediaQuery.paddingOf(context).bottom;
    return (addressController.zoneList?.isNotEmpty ?? false) ? Center(
      child: Container(
        // Full screen fills the space under the app bar; a share of the whole screen could overflow it.
        height: widget.fromView ? 150 : double.infinity,
        width: MediaQuery.sizeOf(context).width,
        decoration: widget.fromView ? BoxDecoration(
          borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
          border: Border.all(width: 1, color: Theme.of(context).primaryColor),
        ) : null,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
          child: Stack(clipBehavior: Clip.none, children: [
            GoogleMap(
              initialCameraPosition: CameraPosition(
                target: widget.initialPosition ?? LatLng(
                  double.parse(Get.find<SplashController>().configModel!.defaultLocation!.lat ?? '0'),
                  double.parse(Get.find<SplashController>().configModel!.defaultLocation!.lng ?? '0'),
                ), zoom: 16,
              ),
              minMaxZoomPreference: const MinMaxZoomPreference(0, 16),
              zoomControlsEnabled: false,
              compassEnabled: false,
              indoorViewEnabled: true,
              mapToolbarEnabled: false,
              myLocationEnabled: false,
              // The app draws its own current location button below; iOS would add the native one too.
              myLocationButtonEnabled: false,
              zoomGesturesEnabled: true,
              polygons: _polygons,
              onCameraIdle: () {
                addressController.setLocation(
                  _cameraPosition.target, forStoreRegistration: true, zoneId: _selectedZoneId(addressController),
                );
                if(!widget.fromView) {
                  widget.mapController!.moveCamera(CameraUpdate.newCameraPosition(_cameraPosition));
                }
              },
              onCameraMove: ((position) => _cameraPosition = position),
              onMapCreated: (GoogleMapController controller) {
                _mapController = controller;
                if(addressController.selectedZoneIndex != -1) {
                  // An existing pin stays in view; fitting the zone would move it.
                  _setPolygon(addressController.zoneList![addressController.selectedZoneIndex!], fitBounds: widget.initialPosition == null);
                }
              },
              gestureRecognizers: <Factory<OneSequenceGestureRecognizer>>{
                Factory<OneSequenceGestureRecognizer>(() => EagerGestureRecognizer()),
                Factory<PanGestureRecognizer>(() => PanGestureRecognizer()),
                Factory<ScaleGestureRecognizer>(() => ScaleGestureRecognizer()),
                Factory<TapGestureRecognizer>(() => TapGestureRecognizer()),
                Factory<VerticalDragGestureRecognizer>(() => VerticalDragGestureRecognizer()),
              },
            ),
            const Center(child: CustomAssetImageWidget(Images.mapPin, height: 50, width: 40)),

            Positioned(
              top: widget.fromView ? 10 : 20, left: widget.fromView ? 10 : 20, right: widget.fromView ? null : 20,
              child: InkWell(
                onTap: () async {
                  var p = await Get.dialog(LocationSearchDialogWidget(mapController: _mapController));
                  Position? position = p;
                  if(position != null) {
                    _cameraPosition = CameraPosition(target: LatLng(position.latitude, position.longitude), zoom: 16);
                    if(!widget.fromView) {
                      widget.mapController!.moveCamera(CameraUpdate.newCameraPosition(_cameraPosition));
                      addressController.setLocation(
                        _cameraPosition.target, forStoreRegistration: true, zoneId: _selectedZoneId(addressController),
                      );
                    }
                  }
                },
                child: Container(
                  height: widget.fromView ? 30 : 40, width: 200,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(Dimensions.radiusSmall),
                    color: Theme.of(context).cardColor,
                    boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 5, spreadRadius: 1)],
                  ),
                  padding: const EdgeInsets.only(left: 10),
                  alignment: Alignment.centerLeft,
                  child: Text('search'.tr, style: robotoRegular.copyWith(color: Theme.of(context).hintColor)),
                ),
              ),
            ),

            widget.fromView ? Positioned(
              bottom: 50, right: 0,
              child: InkWell(
                onTap: () {
                  Get.to(Scaffold(
                    appBar: CustomAppBarWidget(title: 'set_your_store_location'.tr),
                    body: SelectLocationAndModuleViewWidget(fromView: false, mapController: _mapController),
                  ));
                },
                child: Container(
                  width: 30, height: 30,
                  margin: const EdgeInsets.only(right: Dimensions.paddingSizeDefault),
                  decoration: const BoxDecoration(shape: BoxShape.circle, color: Colors.white),
                  child: Icon(Icons.fullscreen, color: Theme.of(context).primaryColor, size: 20),
                ),
              ),
            ) : const SizedBox(),

            Positioned(
              bottom: widget.fromView ? 10 : 210 + bottomInset, right: 0,
              child: InkWell(
                onTap: () => _checkPermission(() {
                  addressController.getCurrentLocation(mapController: _mapController);
                }),
                child: Container(
                  padding: EdgeInsets.all(widget.fromView ? Dimensions.paddingSizeExtraSmall : Dimensions.paddingSizeSmall),
                  margin: const EdgeInsets.only(right: Dimensions.paddingSizeDefault),
                  decoration: BoxDecoration(borderRadius: BorderRadius.circular(50), color: Colors.white),
                  child: Icon(Icons.my_location_outlined, color: Theme.of(context).primaryColor, size: widget.fromView ? 20 : 25),
                ),
              ),
            ),

            !widget.fromView ? Positioned(
              bottom: 100 + bottomInset, right: 0,
              child: Container(
                margin: const EdgeInsets.only(right: Dimensions.paddingSizeDefault),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
                  color: Theme.of(context).cardColor,
                ),
                padding: const EdgeInsets.all(Dimensions.paddingSizeSmall),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  InkWell(
                    onTap: () async {
                      var currentZoomLevel = await _mapController?.getZoomLevel();
                      currentZoomLevel = (currentZoomLevel! + 1);
                      _mapController?.animateCamera(
                        CameraUpdate.newCameraPosition(
                          CameraPosition(
                            target: _cameraPosition.target,
                            zoom: currentZoomLevel,
                          ),
                        ),
                      );
                    },
                    child: const Icon(Icons.add, size: 25),
                  ),
                  const Divider(),

                  InkWell(
                    onTap: () async {
                      var currentZoomLevel = await _mapController?.getZoomLevel();
                      currentZoomLevel = (currentZoomLevel! - 1);
                      _mapController?.animateCamera(
                        CameraUpdate.newCameraPosition(
                          CameraPosition(
                            target: _cameraPosition.target,
                            zoom: currentZoomLevel,
                          ),
                        ),
                      );
                    },
                    child: const Icon(Icons.remove, size: 25),
                  ),
                ]),
              ),
            ) : const SizedBox(),

            !widget.fromView ? Positioned(
              left: 20, right: 20, bottom: 20 + bottomInset,
              child: CustomButtonWidget(
                buttonText: addressController.inZone ? 'set_location'.tr : 'not_in_zone'.tr,
                onPressed: addressController.inZone ? () {
                  try{
                    widget.mapController!.moveCamera(CameraUpdate.newCameraPosition(_cameraPosition));
                    Get.back();
                  } catch(e){
                    showCustomSnackBar('please_setup_the_marker_in_your_required_location'.tr);
                  }
                } : null,
              ),
            ) : const SizedBox(),

          ]),
        ),
      ),
    ) : const SizedBox();
  }

  /// The chosen zone's id, or null while none is chosen: the pin is still resolved, it is
  /// just not checked against one zone yet.
  int? _selectedZoneId(AddressController addressController) {
    final int? index = addressController.selectedZoneIndex;
    return (index == null || index == -1) ? null : addressController.zoneList![index].id;
  }

  void _setPolygon(ZoneModel zoneModel, {bool fitBounds = true}) {
    List<Polygon> polygonList = [];
    List<LatLng> zoneLatLongList = [];

    zoneModel.formattedCoordinates?.forEach((coordinate) {
      zoneLatLongList.add(LatLng(coordinate.lat!, coordinate.lng!));
    });

    polygonList.add(
      Polygon(
        polygonId: PolygonId('${zoneModel.id!}'),
        points: zoneLatLongList,
        strokeWidth: 2,
        strokeColor: Get.theme.colorScheme.primary,
        fillColor: Get.theme.colorScheme.primary.withValues(alpha: .2),
      ),
    );

    _polygons = HashSet<Polygon>.of(polygonList);

    if(fitBounds && zoneLatLongList.isNotEmpty) {
      // The delay lets a just-created map finish its layout; bounds need its real size.
      Future.delayed(const Duration(milliseconds: 300), () {
        if(!mounted) return;
        // Padding beyond half the map (the preview is 150px tall) makes the fit fail, so keep it small there.
        _mapController?.animateCamera(CameraUpdate.newLatLngBounds(
          boundsFromLatLngList(zoneLatLongList), widget.fromView ? 16 : 60,
        ));
      });
    }

    setState(() {});
  }

  static LatLngBounds boundsFromLatLngList(List<LatLng> list) {
    double? x0, x1, y0, y1;
    for (LatLng latLng in list) {
      if (x0 == null) {
        x0 = x1 = latLng.latitude;
        y0 = y1 = latLng.longitude;
      } else {
        if (latLng.latitude > x1!) x1 = latLng.latitude;
        if (latLng.latitude < x0) x0 = latLng.latitude;
        if (latLng.longitude > y1!) y1 = latLng.longitude;
        if (latLng.longitude < y0!) y0 = latLng.longitude;
      }
    }
    return LatLngBounds(northeast: LatLng(x1 ?? 0, y1 ?? 0), southwest: LatLng(x0 ?? 0, y0 ?? 0));
  }

  void _checkPermission(Function onTap) async {
    LocationPermission permission = await Geolocator.checkPermission();
    if(permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if(permission == LocationPermission.denied) {
      showCustomSnackBar('you_have_to_allow'.tr);
    }else if(permission == LocationPermission.deniedForever) {
      Get.dialog(const PermissionDialogWidget());
    }else {
      onTap();
    }
  }

}
