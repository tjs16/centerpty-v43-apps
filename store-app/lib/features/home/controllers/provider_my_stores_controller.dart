import 'package:get/get.dart';
import 'package:sixam_mart_store/features/home/domain/models/provider_my_store_model.dart';
import 'package:sixam_mart_store/features/home/domain/services/provider_my_stores_service_interface.dart';
import 'package:sixam_mart_store/features/profile/domain/models/profile_model.dart';

class ProviderMyStoresController extends GetxController implements GetxService {
  final ProviderMyStoresServiceInterface myStoresServiceInterface;
  ProviderMyStoresController({required this.myStoresServiceInterface});

  /// `business/my-stores` sorts by name for `name`; anything else is newest first.
  static const List<String> sortTypes = ['newest', 'name'];

  List<ProviderMyStoreModel>? _storeList;
  List<ProviderMyStoreModel>? get storeList => _storeList;

  /// Drops what was loaded for the other level, so the next screen shows its shimmer instead of
  /// another store's (or the business's) numbers. No notify: the route is being replaced anyway.
  void clearMyStores() {
    _storeList = null;
    _hasDeliveryManAccess = false;
  }

  bool _hasDeliveryManAccess = false;
  bool get hasDeliveryManAccess => _hasDeliveryManAccess;

  /// The store menu's old rule for showing Delivery Man.
  static bool allowsDeliveryMan(ProfileModel profile) {
    final Store? store = profile.stores;
    return store?.selfDeliverySystem == 1 && (store?.storeBusinessModel != 'subscription' || profile.subscription?.selfDelivery == 1);
  }

  /// shortcut: one profile call per store because `business/my-stores` lacks these values; use them there once the backend sends them.
  Future<void> loadDeliveryManAccess() async {
    if(_storeList == null) {
      await getMyStores();
    }
    final List<ProviderMyStoreModel> stores = (_storeList ?? []).where((store) => store.approvalStatus != 'pending' && store.approvalStatus != 'denied' && store.moduleType != 'rental' && store.moduleType != 'service').toList();
    final List<ProfileModel?> profiles = await Future.wait(stores.map(myStoresServiceInterface.getStoreProfile));
    _hasDeliveryManAccess = profiles.any((profile) => profile != null && allowsDeliveryMan(profile));
    update();
  }

  String _sort = sortTypes.first;
  String get sort => _sort;

  Future<void> getMyStores({String? sort}) async {
    _sort = sort ?? _sort;
    List<ProviderMyStoreModel>? storeList = await myStoresServiceInterface.getMyStores(_sort);
    if(storeList != null) {
      _storeList = storeList;
    }
    update();
  }

}
