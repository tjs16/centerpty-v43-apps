import 'package:sixam_mart_store/features/provider_profile/controllers/provider_profile_controller.dart';
import 'package:sixam_mart_store/features/business_orders/controllers/business_orders_controller.dart';
import 'package:sixam_mart_store/features/home/controllers/provider_my_stores_controller.dart';
import 'package:sixam_mart_store/features/business_analytics/controllers/business_analytics_controller.dart';
import 'package:sixam_mart_store/features/order/controllers/order_controller.dart';
import 'package:file_picker/file_picker.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:sixam_mart_store/api/api_client.dart';
import 'package:sixam_mart_store/api/api_response.dart';
import 'package:sixam_mart_store/common/models/response_model.dart';
import 'package:sixam_mart_store/common/widgets/custom_snackbar_widget.dart';
import 'package:sixam_mart_store/features/auth/domain/services/auth_service_interface.dart';
import 'package:sixam_mart_store/features/business/domain/models/package_model.dart';
import 'package:sixam_mart_store/features/profile/controllers/profile_controller.dart';
import 'package:sixam_mart_store/features/profile/domain/models/profile_model.dart';
import 'package:sixam_mart_store/features/rental_module/profile/controllers/taxi_profile_controller.dart';
import 'package:sixam_mart_store/features/prescription_request/controllers/prescription_request_controller.dart';
import 'package:sixam_mart_store/features/splash/controllers/splash_controller.dart';
import 'package:sixam_mart_store/helper/date_converter_helper.dart';
import 'package:sixam_mart_store/helper/pusher_helper.dart';
import 'package:sixam_mart_store/helper/route_helper.dart';

class AuthController extends GetxController implements GetxService {
  final AuthServiceInterface authServiceInterface;
  AuthController({required this.authServiceInterface}){
    _notification = authServiceInterface.isNotificationActive();
  }

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  bool _notification = true;
  bool get notification => _notification;

  XFile? _pickedLogo;
  XFile? get pickedLogo => _pickedLogo;

  XFile? _pickedCover;
  XFile? get pickedCover => _pickedCover;

  final List<String?> _deliveryTimeTypeList = ['minute', 'hours', 'days'];
  List<String?> get deliveryTimeTypeList => _deliveryTimeTypeList;


  int _vendorTypeIndex = 0;
  int get vendorTypeIndex => _vendorTypeIndex;

  bool _lengthCheck = false;
  bool get lengthCheck => _lengthCheck;

  bool _numberCheck = false;
  bool get numberCheck => _numberCheck;

  bool _uppercaseCheck = false;
  bool get uppercaseCheck => _uppercaseCheck;

  bool _lowercaseCheck = false;
  bool get lowercaseCheck => _lowercaseCheck;

  bool _spatialCheck = false;
  bool get spatialCheck => _spatialCheck;


  String _storeMinTime = '--';
  String get storeMinTime => _storeMinTime;

  String _storeMaxTime = '--';
  String get storeMaxTime => _storeMaxTime;

  String _storeTimeUnit = 'minute';
  String get storeTimeUnit => _storeTimeUnit;

  bool _showPassView = false;
  bool get showPassView => _showPassView;

  bool _isActiveRememberMe = false;
  bool get isActiveRememberMe => _isActiveRememberMe;

  ProfileModel? _profileModel;
  ProfileModel? get profileModel => _profileModel;



  bool _notificationLoading = false;
  bool get notificationLoading => _notificationLoading;

  final List<XFile> _tinFiles = [];
  List<XFile>? get tinFiles => _tinFiles;

  String? _tinExpireDate;
  String? get tinExpireDate => _tinExpireDate;

  Future<ResponseModel?> login(String? email, String password, String type) async {
    _isLoading = true;
    update();
    Response response = await authServiceInterface.login(email, password, type);
    ResponseModel? responseModel = await authServiceInterface.manageLogin(response, type);
    _isLoading = false;
    update();
    return responseModel;
  }

  Future<void> pickImageForReg(bool isLogo, bool isRemove) async {
    if(isRemove) {
      _pickedLogo = null;
      _pickedCover = null;
    }else {
      if (isLogo) {
        _pickedLogo = await ImagePicker().pickImage(source: ImageSource.gallery);
      } else {
        _pickedCover = await ImagePicker().pickImage(source: ImageSource.gallery);
      }
      update();
    }
  }

  Future<void> updateToken() async {
    await authServiceInterface.updateToken();
  }


  void toggleRememberMe() {
    _isActiveRememberMe = !_isActiveRememberMe;
    update();
  }

  bool isLoggedIn() {
    return authServiceInterface.isLoggedIn();
  }

  /// A store can't promise a delivery faster than this when its time is given in minutes.
  static const int minDeliveryMinutes = 10;

  /// The unit starts as the raw `minute` and is stored as the translated label once the picker is used.
  bool get isStoreTimeInMinutes {
    final String unit = _storeTimeUnit.toLowerCase();
    return unit == 'minute' || unit == 'minute'.tr.toLowerCase();
  }

  /// True when the minimum delivery time is a number of minutes below [minDeliveryMinutes].
  bool get isMinDeliveryTimeTooShort {
    final int? min = int.tryParse(_storeMinTime);
    return isStoreTimeInMinutes && min != null && min < minDeliveryMinutes;
  }

  void minTimeChange(String time){
    _storeMinTime = time;
    update();
  }

  void maxTimeChange(String time){
    _storeMaxTime = time;
    update();
  }

  void timeUnitChange(String unit){
    _storeTimeUnit = unit;
    update();
  }

  void changeVendorType(int index, {bool isUpdate = true}){
    _vendorTypeIndex = index;
    if(isUpdate) {
      update();
    }
  }

  Future<bool> clearSharedData() async {
    PusherHelper.endSocketSession();
    _clearBusinessData();
    Get.find<SplashController>().setModule(null, null);
    return await authServiceInterface.clearSharedData();
  }

  void saveUserNumberAndPassword(String number, String password, String type) {
    authServiceInterface.saveUserNumberAndPassword(number, password, type);
  }

  String getUserNumber() {
    return authServiceInterface.getUserNumber();
  }
  String getUserPassword() {
    return authServiceInterface.getUserPassword();
  }
  String getUserType() {
    return authServiceInterface.getUserType();
  }

  List<String> getUserRoles() {
    return authServiceInterface.getUserRoles();
  }

  Future<bool> saveUserRoles(List<String> roles) async {
    return await authServiceInterface.saveUserRoles(roles);
  }

  Future<bool> clearUserNumberAndPassword() async {
    return authServiceInterface.clearUserNumberAndPassword();
  }

  String getUserToken() {
    return authServiceInterface.getUserToken();
  }

  Future<bool> setNotificationActive(bool isActive) async {
    _notificationLoading = true;
    update();
    _notification = isActive;
    await authServiceInterface.setNotificationActive(isActive);
    _notificationLoading = false;
    update();
    return _notification;
  }


  Future<void> toggleStoreClosedStatus() async {
    bool isSuccess = await authServiceInterface.toggleStoreClosedStatus();
    if(getModuleType() == 'rental'){
      if(isSuccess) {
        await Get.find<TaxiProfileController>().getProfile();
      }
    }else{
      // Reloaded either way: on success it shows the new state, on failure it drops the switch's local guess.
      Get.find<ProfileController>().getProfile();
    }
    update();
  }

  /// Sign-up, step one: the server checks the whole form and, only if it passes, texts a
  /// 6-digit code to the form's phone. Nothing is created yet.
  Future<bool> sendVendorRegistrationOtp(Map<String, String> data) async {
    _isLoading = true;
    update();
    Response response = await authServiceInterface.sendVendorRegistrationOtp(data, _pickedLogo);
    _isLoading = false;
    update();
    return response.statusCode == 200;
  }

  /// Sign-up, step two: the same form plus the code creates the account, which stays
  /// pending until the admin approves it. A wrong code comes back as a 403 with its message.
  Future<ResponseModel> registerVendor(Map<String, String> data, String otp) async {
    _isLoading = true;
    update();
    Response response = await authServiceInterface.registerVendor({...data, 'otp': otp}, _pickedLogo);
    _isLoading = false;
    update();
    if(response.statusCode == 200) {
      final String? message = response.contentMap['message']?.toString() ?? (response.body is Map ? response.body['message']?.toString() : null);
      return ResponseModel(true, message);
    }
    return ResponseModel(false, null);
  }

  void setDeliveryTimeTypeIndex(String? type, bool notify) {
    if(notify) {
      update();
    }
  }

  void showHidePass({bool isUpdate = true}){
    _showPassView = ! _showPassView;
    if(isUpdate) {
      update();
    }
  }

  void validPassCheck(String pass, {bool isUpdate = true}){
    _lengthCheck = false;
    _numberCheck = false;
    _uppercaseCheck = false;
    _lowercaseCheck = false;
    _spatialCheck = false;

    if(pass.length > 7){
      _lengthCheck = true;
    }
    if(pass.contains(RegExp(r'[a-z]'))){
      _lowercaseCheck = true;
    }
    if(pass.contains(RegExp(r'[A-Z]'))){
      _uppercaseCheck = true;
    }
    if(pass.contains(RegExp(r'[ .!@#$&*~^%]'))){
      _spatialCheck = true;
    }
    if(pass.contains(RegExp(r'[\d+]'))){
      _numberCheck = true;
    }
    if(isUpdate) {
      update();
    }
  }

  Future<bool> saveIsStoreRegistrationSharedPref(bool status) async {
    return await authServiceInterface.saveIsStoreRegistration(status);
  }

  bool getIsStoreRegistrationSharedPref() {
    return authServiceInterface.getIsStoreRegistration();
  }

  Future<bool> saveProviderGreetingShown() async {
    return await authServiceInterface.saveProviderGreetingShown();
  }

  bool isProviderGreetingShown() {
    return authServiceInterface.isProviderGreetingShown();
  }

  Future<bool> saveStoreWelcomeShown(int storeId) async {
    return await authServiceInterface.saveStoreWelcomeShown(storeId);
  }

  bool isStoreWelcomeShown(int storeId) {
    return authServiceInterface.isStoreWelcomeShown(storeId);
  }

  String _businessPlanStatus = 'business';
  String get businessPlanStatus => _businessPlanStatus;

  int _paymentIndex = 0;
  int get paymentIndex => _paymentIndex;

  int _businessIndex = 0;
  int get businessIndex => _businessIndex;

  int _activeSubscriptionIndex = 0;
  int get activeSubscriptionIndex => _activeSubscriptionIndex;

  bool _isFirstTime = true;
  bool get isFirstTime => _isFirstTime;

  PackageModel? _packageModel;
  PackageModel? get packageModel => _packageModel;

  void resetBusiness(){
    _businessIndex = (Get.find<SplashController>().configModel!.commissionBusinessModel == 0) ? 1 : 0;
    _activeSubscriptionIndex = 0;
    _businessPlanStatus = 'business';
    _isFirstTime = true;
    _paymentIndex = Get.find<SplashController>().configModel!.subscriptionFreeTrialStatus! ? 0 : 1;
  }

  Future<void> getPackageList({bool isUpdate = true, int? moduleId}) async {
    _packageModel = await authServiceInterface.getPackageList(moduleId: moduleId);
    if(isUpdate) {
      update();
    }
  }

  void setBusiness(int business){
    _activeSubscriptionIndex = 0;
    _businessIndex = business;
    update();
  }

  void selectSubscriptionCard(int index){
    _activeSubscriptionIndex = index;
    update();
  }

  String getModuleType() {
    return authServiceInterface.getModuleType();
  }

  void setModuleType(String type){
    authServiceInterface.setModuleType(type);
  }

  /// The store the app is working inside, or null at business level.
  int? get selectedStoreId => Get.find<ApiClient>().storeId;

  /// True while inside a store the admin hasn't approved yet; its store APIs answer 403 "store_under_review".
  bool _isStorePending = false;
  bool get isStorePending => _isStorePending;

  /// Business level → store level: every vendor endpoint now acts on [storeId] through the
  /// `storeId` header, and the dashboard rebuilds as that store's (module-specific) home.
  Future<void> switchToStore({required int storeId, required int? moduleId, required String? moduleType, bool isPending = false, String page = 'home'}) async {
    _clearLevelData();
    _isStorePending = isPending;
    await Get.find<ApiClient>().setStoreId(storeId, moduleId: moduleId);
    setModuleType(moduleType ?? '');
    Get.offAllNamed(RouteHelper.getMainRoute(page));
  }

  /// The last store's profile and orders, so the next store starts empty and shimmers. The business
  /// data stays: it is the same vendor's, so the provider home shows it at once and refreshes it in place.
  void _clearLevelData() {
    Get.find<ProfileController>().clearProfileData();
    Get.find<OrderController>().clearRunningOrders();
    Get.find<TaxiProfileController>().clearProfileData();
    Get.find<PrescriptionRequestController>().clearPrescriptionRequestData();
  }

  /// The business data cached across store switches; it belongs to this account only.
  void _clearBusinessData() {
    Get.find<BusinessAnalyticsController>().clearBusinessAnalytics();
    Get.find<ProviderMyStoresController>().clearMyStores();
    Get.find<BusinessOrdersController>().clearBusinessOrders();
    Get.find<ProviderProfileController>().clearProviderProfile();
  }

  /// Store level → business level: the header goes, and the dashboard opens on the provider home.
  Future<void> switchToBusiness() async {
    _clearLevelData();
    _isStorePending = false;
    await Get.find<ApiClient>().setStoreId(null);
    setModuleType('');
    Get.find<SplashController>().setModule(null, null);
    Get.offAllNamed(RouteHelper.getMainRoute('home'));
  }

  Future<void> pickFiles() async {
    PlatformFile? file = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: ['pdf', 'doc', 'docx', 'jpg', 'jpeg', 'png'],
    );

    if (file != null) {
      int fileSize = file.lengthSync() ?? await file.length() ?? 0;
      if (fileSize > 2000000) {
        showCustomSnackBar('please_upload_lower_size_file'.tr);
      } else {
        _tinFiles.add(file.xFile);
      }
      update();
    }
  }

  void removeFile(int index) {
    _tinFiles.removeAt(index);
    update();
  }

  Future<void> setTinExpireDate(DateTime dateTime) async {
    _tinExpireDate = DateConverterHelper.dateTimeForCoupon(dateTime);
    update();
  }

  void resetData(){
    _tinExpireDate = null;
    _tinFiles.clear();
    _storeMinTime = '--';
    _storeMaxTime = '--';
    _storeTimeUnit = 'minute';
  }

}