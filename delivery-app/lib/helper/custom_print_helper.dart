import 'package:flutter/foundation.dart';

void customPrint(Object? text){
  if (kDebugMode) {
    debugPrint(text.toString());
  }
}