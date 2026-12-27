import 'package:fluttertoast/fluttertoast.dart';
import 'package:sixam_mart_delivery/util/dimensions.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

void showCustomSnackBar(String? message, {bool isError = true, bool getXSnackBar = true}) {
  /// `GetSnackBar` asserts on a null or empty message and brings the frame down with it, so a
  /// failure with nothing to say about itself would crash the screen instead of being ignored.
  if (message == null || message.isEmpty) {
    debugPrint('snackbar skipped: no message to show');
    return;
  }

  if (getXSnackBar) {
    Get.showSnackbar(GetSnackBar(
      backgroundColor: isError ? Colors.red : const Color(0xFF004AB3),
      message: message,
      duration: const Duration(seconds: 3),
      snackStyle: SnackStyle.FLOATING,
      margin: const EdgeInsets.all(Dimensions.paddingSizeSmall),
      borderRadius: 10,
      isDismissible: true,
      dismissDirection: DismissDirection.horizontal,
    ));
  }else{
    Fluttertoast.showToast(
      msg: message,
      toastLength: Toast.LENGTH_SHORT,
      gravity: ToastGravity.BOTTOM,
      timeInSecForIosWeb: 1,
      backgroundColor: isError ? Colors.red : const Color(0xFF004AB3),
      textColor: Colors.white,
      fontSize: Dimensions.fontSizeLarge,
    );
  }
}