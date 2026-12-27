import 'package:sixam_mart_delivery/interface/repository_interface.dart';

abstract class SplashRepositoryInterface extends RepositoryInterface {
  Future<dynamic> getConfigData();
  Future<bool> initSharedData();
  bool handleInitialTopicSubscription();
  bool showLangIntro();
  Future<bool> disableLangIntro();
}