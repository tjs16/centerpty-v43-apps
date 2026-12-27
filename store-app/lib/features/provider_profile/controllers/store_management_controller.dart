import 'package:sixam_mart_store/api/api_client.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:sixam_mart_store/api/api_response.dart';
import 'package:sixam_mart_store/common/widgets/custom_snackbar_widget.dart';
import 'package:sixam_mart_store/features/auth/controllers/auth_controller.dart';
import 'package:sixam_mart_store/features/business_analytics/controllers/business_analytics_controller.dart';
import 'package:sixam_mart_store/features/home/controllers/provider_my_stores_controller.dart';
import 'package:sixam_mart_store/features/provider_profile/domain/models/managed_store_model.dart';
import 'package:sixam_mart_store/features/provider_profile/domain/models/store_plan_model.dart';
import 'package:sixam_mart_store/features/provider_profile/domain/models/managed_store_details_model.dart';
import 'package:sixam_mart_store/features/provider_profile/domain/models/store_wallet_model.dart';
import 'package:sixam_mart_store/helper/route_helper.dart';
import 'package:sixam_mart_store/features/provider_profile/domain/services/store_management_service_interface.dart';

class StoreManagementController extends GetxController implements GetxService {
  final StoreManagementServiceInterface storeManagementServiceInterface;
  StoreManagementController({required this.storeManagementServiceInterface});

  /// The `type` values of `GET business/stores`: the Store List and the Requested List tab.
  static const String approved = 'approved';
  static const String requested = 'requested';

  /// Each tab keeps its own rows, page and search, so switching tabs does not reload the other.
  final Map<String, List<ManagedStoreModel>?> _storeLists = {approved: null, requested: null};
  final Map<String, int> _totals = {approved: 0, requested: 0};
  final Map<String, String> _searches = {approved: '', requested: ''};
  final Map<String, int> _offsets = {approved: 1, requested: 1};
  final Map<String, bool> _hasNextPage = {approved: false, requested: false};
  final Map<String, bool> _isPaginating = {approved: false, requested: false};

  List<ManagedStoreModel>? storeList(String type) => _storeLists[type];
  int total(String type) => _totals[type] ?? 0;
  String search(String type) => _searches[type] ?? '';
  bool isPaginating(String type) => _isPaginating[type] ?? false;

  final Set<int> _busyStoreIds = {};
  bool isBusy(int? storeId) => _busyStoreIds.contains(storeId);

  Future<void> getStoreList(String type, {String? search}) async {
    _searches[type] = search ?? _searches[type]!;
    _offsets[type] = 1;
    _storeLists[type] = null;
    update();
    await _fetch(type);
  }

  Future<void> loadMore(String type) async {
    if(_isPaginating[type]! || !_hasNextPage[type]! || _storeLists[type] == null) {
      return;
    }
    _offsets[type] = _offsets[type]! + 1;
    _isPaginating[type] = true;
    update();
    await _fetch(type);
  }

  Future<void> _fetch(String type) async {
    final int offset = _offsets[type]!;
    final String search = _searches[type]!;
    ManagedStoreListModel? storeList = await storeManagementServiceInterface.getStoreList(type: type, search: search, offset: offset);
    // A newer search has started since this request went out; its answer wins.
    if(search != _searches[type]) {
      return;
    }
    if(storeList != null) {
      _storeLists[type] = offset == 1 ? storeList.stores : [...?_storeLists[type], ...storeList.stores];
      _totals[type] = storeList.pagination?.total ?? _storeLists[type]!.length;
      _hasNextPage[type] = storeList.pagination?.hasNextPage ?? false;
    }else {
      if(offset > 1) {
        _offsets[type] = offset - 1;
      }
      _storeLists[type] ??= [];
    }
    _isPaginating[type] = false;
    update();
  }

  Future<void> toggleStoreActive(ManagedStoreModel store) async {
    if(store.id == null || isBusy(store.id)) {
      return;
    }
    _busyStoreIds.add(store.id!);
    update();
    bool? active = await storeManagementServiceInterface.toggleStoreActive(store.id!);
    if(active != null) {
      // The list row and the details screen hold separate copies of the store; both follow.
      store.active = active;
      for(final List<ManagedStoreModel>? rows in _storeLists.values) {
        for(final ManagedStoreModel row in rows ?? []) {
          if(row.id == store.id) {
            row.active = active;
          }
        }
      }
      if(_storeDetails?.id == store.id) {
        _storeDetails!.active = active;
      }
      showCustomSnackBar('store_status_updated_successfully'.tr, isError: false);
    }
    _busyStoreIds.remove(store.id);
    update();
  }

  Future<bool> deleteStore(ManagedStoreModel store, String type) async {
    if(store.id == null || isBusy(store.id)) {
      return false;
    }
    _busyStoreIds.add(store.id!);
    update();
    bool isSuccess = await storeManagementServiceInterface.deleteStore(store.id!);
    _busyStoreIds.remove(store.id);
    if(isSuccess) {
      // Whichever tab holds the row, it goes, along with the cached details of the same store.
      for(final String key in _storeLists.keys) {
        final int before = _storeLists[key]?.length ?? 0;
        _storeLists[key]?.removeWhere((row) => row.id == store.id);
        if((_storeLists[key]?.length ?? 0) < before) {
          _totals[key] = (_totals[key]! - 1).clamp(0, 1 << 31);
        }
      }
      if(_storeDetails?.id == store.id) {
        _storeDetails = null;
      }
      _refreshBusinessScreens();
    }
    update();
    if(isSuccess) {
      showCustomSnackBar('store_deleted_successfully'.tr, isError: false);
    }
    return isSuccess;
  }

  /// Add New Store, the plan step: what `GET business/stores/plan?module_id=` offers.
  StorePlanModel? _storePlan;
  StorePlanModel? get storePlan => _storePlan;

  bool _isPlanLoading = false;
  bool get isPlanLoading => _isPlanLoading;

  /// How a subscription is paid: `free_trial`, `wallet`, or a gateway key.
  String? _planPayment;
  String? get planPayment => _planPayment;

  bool _isAddingStore = false;
  bool get isAddingStore => _isAddingStore;

  Future<void> getStorePlan(int moduleId) async {
    _storePlan = null;
    _planPayment = null;
    _isPlanLoading = true;
    update();
    _storePlan = await storeManagementServiceInterface.getStorePlan(moduleId);
    _isPlanLoading = false;
    update();
  }

  void setPlanPayment(String payment) {
    _planPayment = payment;
    update();
  }

  void clearPlanPayment() {
    _planPayment = null;
    update();
  }

  /// Posts the store with its business model. A gateway answers with `redirect_link`, which
  /// opens the payment page; otherwise the store is created on the spot and waits for approval.
  Future<void> addStore(Map<String, String> body, {XFile? logo, XFile? cover, XFile? tinCertificate, int? packageId}) async {
    _isAddingStore = true;
    update();
    Response response = await storeManagementServiceInterface.addStore(body, logo: logo, cover: cover, tinCertificate: tinCertificate);
    _isAddingStore = false;
    update();
    if(response.statusCode != 200) {
      return;
    }

    _refreshAfterNewStore();
    final int? storeId = int.tryParse(response.contentMap['store_id'].toString());
    _openPaymentOrFinish(response, storeId: storeId, payment: body['payment'], packageId: packageId);
  }

  /// A store created through a gateway that was not paid. A retry pays its plan with
  /// `business/stores/plan` instead of posting the store again, which would duplicate it.
  int? _unpaidStoreId;
  int? get unpaidStoreId => _unpaidStoreId;

  /// A new Add Store form starts clean.
  void clearUnpaidStore() => _unpaidStoreId = null;

  /// The retry from the plan step after a failed payment.
  Future<void> chooseStorePlan({required int storeId, required Map<String, String> body, int? packageId}) async {
    _isAddingStore = true;
    update();
    Response response = await storeManagementServiceInterface.chooseStorePlan({...body, 'store_id': storeId.toString()});
    _isAddingStore = false;
    update();
    if(response.statusCode != 200) {
      return;
    }
    _refreshAfterNewStore();
    _openPaymentOrFinish(response, storeId: storeId, payment: body['payment'], packageId: packageId);
  }

  /// A gateway answers with `redirect_link`: the payment page opens over the Add Store screen, which
  /// stays underneath so a failed payment can come back to its plan step. Otherwise it is done.
  void _openPaymentOrFinish(Response response, {required int? storeId, required String? payment, int? packageId}) {
    final String? redirectLink = response.contentMap['redirect_link']?.toString();
    if(redirectLink != null && redirectLink.isNotEmpty) {
      _unpaidStoreId = storeId;
      Get.toNamed(RouteHelper.getPaymentRoute(payment, redirectLink, storeId, false, packageId, fromAddStore: true));
    }else {
      _unpaidStoreId = null;
      Get.back();
      showCustomSnackBar('store_request_submitted_successfully'.tr, isError: false);
    }
  }

  /// The gateway reported success: the store is paid for.
  void onStorePaymentSucceeded() {
    _unpaidStoreId = null;
    _refreshAfterNewStore();
  }

  void _refreshAfterNewStore() {
    getStoreList(requested);
    _refreshBusinessScreens();
  }

  /// The home screen's store list and analytics count the vendor's stores too.
  void _refreshBusinessScreens() {
    if(Get.isRegistered<ProviderMyStoresController>()) {
      Get.find<ProviderMyStoresController>().getMyStores();
    }
    if(Get.isRegistered<BusinessAnalyticsController>()) {
      Get.find<BusinessAnalyticsController>().getBusinessAnalytics();
      Get.find<BusinessAnalyticsController>().getEarningChart();
      Get.find<BusinessAnalyticsController>().getTopItems();
    }
  }

  /// Store Details and the edit form: one store from `GET business/stores/details`.
  ManagedStoreDetailsModel? _storeDetails;
  ManagedStoreDetailsModel? get storeDetails => _storeDetails;

  bool _isUpdatingStore = false;
  bool get isUpdatingStore => _isUpdatingStore;

  Future<ManagedStoreDetailsModel?> getStoreDetails(int storeId) async {
    if(_storeDetails?.id != storeId) {
      _storeDetails = null;
      update();
    }
    final ManagedStoreDetailsModel? details = await storeManagementServiceInterface.getStoreDetails(storeId);
    if(details != null) {
      _storeDetails = details;
    }
    update();
    return details;
  }

  Future<void> updateStore(int storeId, Map<String, String> body, {XFile? logo, XFile? cover, XFile? tinCertificate}) async {
    _isUpdatingStore = true;
    update();
    Response response = await storeManagementServiceInterface.updateStore({...body, 'store_id': storeId.toString()}, logo: logo, cover: cover, tinCertificate: tinCertificate);
    _isUpdatingStore = false;
    update();
    if(response.statusCode != 200) {
      return;
    }

    // A denied store goes back for review on save, so both tabs and the open details are re-read.
    getStoreList(approved);
    getStoreList(requested);
    getStoreDetails(storeId);
    if(Get.isRegistered<ProviderMyStoresController>()) {
      Get.find<ProviderMyStoresController>().getMyStores();
    }
    Get.back();
    final bool sentForReview = response.contentMap['approval_status'] == 'pending';
    showCustomSnackBar((sentForReview ? 'store_updated_and_sent_for_review' : 'store_updated_successfully').tr, isError: false);
  }

  /// The open store's own earnings; null until loaded or while another store's are held.
  StoreWalletModel? _storeWallet;
  StoreWalletModel? storeWalletOf(int? storeId) => (storeId != null && _storeWallet?.storeId == storeId) ? _storeWallet : null;

  /// The store the app is inside, if any — the one whose home is on screen.
  int? get openStoreId => Get.find<ApiClient>().storeId;

  /// `business/store-wallet` answers 403 to an employee whose role lacks `business_overview` (the key
  /// the dashboard's analytics, earning chart, top items and orders need too); the owner has no role and
  /// may always call it. Reads the cached role keys so it is right before the profile has reloaded.
  bool get canReadStoreWallet {
    final AuthController authController = Get.find<AuthController>();
    return authController.getUserType() == 'owner' || authController.getUserRoles().contains('business_overview');
  }

  /// `business/stores/details` (a store's request or page) needs `business_management` first, then
  /// `store_management`; either missing is a 403. The owner has no role and may always open it.
  bool get canViewStoreDetails {
    final AuthController authController = Get.find<AuthController>();
    if(authController.getUserType() == 'owner') return true;
    final List<String> roles = authController.getUserRoles();
    return roles.contains('business_management') && roles.contains('store_management');
  }

  /// For a store home's load and pull-to-refresh; does nothing at business level or without access.
  Future<void> loadOpenStoreWallet() async {
    final int? storeId = openStoreId;
    if(storeId != null && canReadStoreWallet) {
      await getStoreWallet(storeId);
    }
  }

  Future<void> getStoreWallet(int storeId) async {
    final StoreWalletModel? wallet = await storeManagementServiceInterface.getStoreWallet(storeId);
    if(wallet != null) {
      // Older servers may leave `store_id` out of the reply; the request named the store anyway.
      wallet.storeId ??= storeId;
      _storeWallet = wallet;
    }
    update();
  }

}
