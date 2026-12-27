import 'package:sixam_mart_store/util/dimensions.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

int _openSheets = 0;

void closeOpenConfirmation({dynamic result}) {
  if(_openSheets > 0 || Get.isDialogOpen == true) {
    Get.key.currentState?.pop(result);
  }
}

/// `T` is what the sheet pops with, e.g. `Get.back(result: true)` from a confirmation; null when dismissed.
/// `isDismissible: false` also turns off the drag, so a sheet that must be answered can't be swiped away.
Future<T?> showCustomBottomSheet<T>({required Widget child, double? height, bool isDismissible = true}) {
  _openSheets++;
  return showModalBottomSheet<T>(
    isScrollControlled: true, useRootNavigator: true, context: Get.context!,
    isDismissible: isDismissible, enableDrag: isDismissible,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.only(
        topLeft: Radius.circular(Dimensions.radiusExtraLarge),
        topRight: Radius.circular(Dimensions.radiusExtraLarge),
      ),
    ),
    builder: (context) {
      return ConstrainedBox(
        constraints: BoxConstraints(maxHeight: height ?? MediaQuery.sizeOf(context).height * 0.85),
        child: child,
      );
    },
  ).whenComplete(() => _openSheets--);
}