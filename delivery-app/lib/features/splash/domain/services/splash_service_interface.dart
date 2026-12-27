import 'package:get/get.dart';

abstract class SplashServiceInterface {
  Future<Response> getConfigData();
  Future<bool> initSharedData();
  bool handleInitialTopicSubscription();
  bool showLangIntro();
  Future<bool> disableLangIntro();
}