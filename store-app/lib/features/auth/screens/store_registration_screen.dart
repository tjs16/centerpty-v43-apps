import 'package:sixam_mart_store/common/widgets/custom_bottom_sheet_widget.dart';
import 'dart:io';

import 'package:card_swiper/card_swiper.dart';
import 'package:country_code_picker/country_code_picker.dart';
import 'package:dotted_border/dotted_border.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:image_picker/image_picker.dart';
import 'package:phone_numbers_parser/phone_numbers_parser.dart';
import 'package:sixam_mart_store/common/models/config_model.dart';
import 'package:sixam_mart_store/common/widgets/confirmation_bottom_sheet_widget.dart';
import 'package:sixam_mart_store/common/widgets/custom_app_bar_widget.dart';
import 'package:sixam_mart_store/common/widgets/custom_button_widget.dart';
import 'package:sixam_mart_store/common/widgets/custom_image_widget.dart';
import 'package:sixam_mart_store/common/widgets/custom_snackbar_widget.dart';
import 'package:sixam_mart_store/common/widgets/custom_text_field_widget.dart';
import 'package:sixam_mart_store/features/address/controllers/address_controller.dart';
import 'package:sixam_mart_store/features/address/widgets/module_view_widget.dart';
import 'package:sixam_mart_store/features/address/widgets/pickup_zone_widget.dart';
import 'package:sixam_mart_store/features/address/widgets/select_location_and_module_view_widget.dart';
import 'package:sixam_mart_store/features/auth/controllers/auth_controller.dart';
import 'package:sixam_mart_store/features/auth/widgets/custom_time_picker_widget.dart';
import 'package:sixam_mart_store/features/business/widgets/base_card_widget.dart';
import 'package:sixam_mart_store/features/business/widgets/package_card_widget.dart';
import 'package:sixam_mart_store/features/language/controllers/language_controller.dart';
import 'package:sixam_mart_store/features/provider_profile/controllers/store_management_controller.dart';
import 'package:sixam_mart_store/features/provider_profile/domain/models/managed_store_details_model.dart';
import 'package:sixam_mart_store/features/provider_profile/domain/models/store_plan_model.dart';
import 'package:sixam_mart_store/features/provider_profile/widgets/provider_shimmer_widgets.dart';
import 'package:sixam_mart_store/features/splash/controllers/splash_controller.dart';
import 'package:sixam_mart_store/helper/price_converter_helper.dart';
import 'package:sixam_mart_store/helper/route_helper.dart';
import 'package:sixam_mart_store/helper/validate_check.dart';
import 'package:sixam_mart_store/util/dimensions.dart';
import 'package:sixam_mart_store/util/images.dart';
import 'package:sixam_mart_store/util/styles.dart';

/// Add New Store: one scrolling form for the store's details, then the plan page.
/// Both go up together in one `POST business/stores` (tracker 3.4).
///
/// With a [storeId] it is Edit Store instead: the form opens filled from
/// `GET business/stores/details` and saves through `POST business/stores/update` (3.7),
/// with no plan step — the business model is not changed here.
class StoreRegistrationScreen extends StatefulWidget {
  final int? storeId;
  const StoreRegistrationScreen({super.key, this.storeId});

  @override
  State<StoreRegistrationScreen> createState() => _StoreRegistrationScreenState();
}

class _StoreRegistrationScreenState extends State<StoreRegistrationScreen> with TickerProviderStateMixin {

  final List<TextEditingController> _nameController = [];
  final List<TextEditingController> _addressController = [];
  final List<FocusNode> _nameFocus = [];
  final List<FocusNode> _addressFocus = [];
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _tinNumberController = TextEditingController();
  final FocusNode _emailFocus = FocusNode();
  final FocusNode _phoneFocus = FocusNode();
  final List<Language>? _languageList = Get.find<SplashController>().configModel!.language;

  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final ScrollController _scrollController = ScrollController();
  late final TabController _tabController;
  String? _countryDialCode;
  String? _lastPickedAddress;
  bool _isPlanStep = false;

  bool get _isEdit => widget.storeId != null;
  ManagedStoreDetailsModel? _details;
  bool _isPrefilling = false;
  LatLng? _initialPosition;
  String? _existingTinCertificateUrl;
  /// The map geocodes the store's own pin as it opens; that must not replace the saved address.
  bool _keepAddressOnFirstPin = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: _languageList!.length, vsync: this);
    _tabController.addListener(() => setState(() {}));
    _countryDialCode = CountryCode.fromCountryCode(Get.find<SplashController>().configModel!.country!).dialCode;
    for(int index = 0; index < _languageList.length; index++) {
      _nameController.add(TextEditingController());
      _addressController.add(TextEditingController());
      _nameFocus.add(FocusNode());
      _addressFocus.add(FocusNode());
    }

    final AuthController authController = Get.find<AuthController>();
    final AddressController addressController = Get.find<AddressController>();
    authController.resetData();
    authController.setDeliveryTimeTypeIndex(authController.deliveryTimeTypeList[0], false);
    authController.pickImageForReg(false, true);
    authController.resetBusiness();
    addressController.clearPickupZone();
    Get.find<StoreManagementController>().clearUnpaidStore();
    // An address geocoded on an earlier visit is not this store's.
    _lastPickedAddress = addressController.storeAddress;

    if(_isEdit) {
      _isPrefilling = true;
      addressController.getZoneList().then((_) => _prefill());
    }else {
      addressController.getZoneList().then((_) => addressController.clearZoneSelection());
    }
  }

  /// Fills the form from the store's details. Zone first, since its modules load with it.
  Future<void> _prefill() async {
    final ManagedStoreDetailsModel? details = await Get.find<StoreManagementController>().getStoreDetails(widget.storeId!);
    if(!mounted) {
      return;
    }
    if(details == null) {
      Get.back();
      return;
    }
    final AuthController authController = Get.find<AuthController>();
    final AddressController addressController = Get.find<AddressController>();
    _details = details;

    for(int index = 0; index < _languageList!.length; index++) {
      final String? locale = _languageList[index].key;
      _nameController[index].text = details.nameTranslations[locale] ?? (index == 0 ? details.name ?? '' : '');
      _addressController[index].text = details.addressTranslations[locale] ?? (index == 0 ? details.address ?? '' : '');
    }
    _emailController.text = details.email ?? '';
    _splitPhone(details.phone);
    _tinNumberController.text = details.tin ?? '';
    _existingTinCertificateUrl = details.tinCertificateImageFullUrl;

    final DateTime? tinExpireDate = DateTime.tryParse(details.tinExpireDate ?? '');
    if(tinExpireDate != null) {
      authController.setTinExpireDate(tinExpireDate);
    }
    final deliveryTime = details.deliveryTimeParts;
    if(deliveryTime != null) {
      authController.minTimeChange(deliveryTime.min);
      authController.maxTimeChange(deliveryTime.max);
      authController.timeUnitChange(deliveryTime.unit.tr);
    }

    final int zoneIndex = addressController.zoneList?.indexWhere((zone) => zone.id == details.zoneId) ?? -1;
    if(zoneIndex != -1) {
      await addressController.setZoneIndex(zoneIndex);
      final int moduleIndex = addressController.moduleList?.indexWhere((module) => module.id == details.moduleId) ?? -1;
      if(moduleIndex != -1) {
        addressController.selectModuleIndex(moduleIndex);
      }
      addressController.preloadPickupZones(pickupZoneList: details.pickupZoneIds);
    }else {
      addressController.clearZoneSelection();
    }
    if(details.latitude != null && details.longitude != null) {
      _initialPosition = LatLng(details.latitude!, details.longitude!);
      _keepAddressOnFirstPin = true;
    }

    if(mounted) {
      setState(() => _isPrefilling = false);
    }
  }

  void _splitPhone(String? phone) {
    if(phone == null || phone.isEmpty) {
      return;
    }
    try {
      final PhoneNumber phoneNumber = PhoneNumber.parse(phone);
      _countryDialCode = '+${phoneNumber.countryCode}';
      _phoneController.text = phoneNumber.nsn;
    }catch(_) {
      _phoneController.text = phone;
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  /// The server sends names like "Arabic(SA)"; the tab shows "Arabic (AR)": the name, then the language code.
  String _languageLabel(Language language) {
    final String name = (language.value ?? '').replaceAll(RegExp(r'\s*\(.*\)\s*$'), '').trim();
    final String code = (language.key ?? '').toUpperCase();
    return code.isEmpty ? name : '$name ($code)';
  }

  @override
  Widget build(BuildContext context) {
    return GetBuilder<AuthController>(builder: (authController) {
      return GetBuilder<AddressController>(builder: (addressController) {

        // The map's reverse-geocoded address fills the default address once per pin move,
        // so the vendor's own edits are not overwritten on every rebuild.
        if(addressController.storeAddress != null && addressController.storeAddress != _lastPickedAddress) {
          _lastPickedAddress = addressController.storeAddress;
          if(_keepAddressOnFirstPin) {
            _keepAddressOnFirstPin = false;
          }else {
            _addressController[0].text = addressController.storeAddress!;
          }
        }

        return PopScope(
          canPop: false,
          onPopInvokedWithResult: (didPop, result) {
            if(!didPop) {
              _onBack();
            }
          },
          child: Scaffold(
            appBar: CustomAppBarWidget(title: (_isEdit ? 'edit_store' : 'add_new_store').tr, onTap: _onBack),

            body: _isPrefilling ? const _FormShimmer() : Column(children: [
              Expanded(child: SingleChildScrollView(
                controller: _scrollController,
                padding: const EdgeInsets.all(Dimensions.paddingSizeDefault),
                child: _isPlanStep
                    ? GetBuilder<StoreManagementController>(builder: (storeManagementController) {
                        return _buildPlanStep(authController, addressController, storeManagementController);
                      })
                    : _buildInformationStep(authController, addressController),
              )),

              _buildBottomBar(authController, addressController),
            ]),
          ),
        );
      });
    });
  }

  // ─── Store information ─────────────────────────────────────────────────────

  Widget _buildInformationStep(AuthController authController, AddressController addressController) {
    final bool isRentalModule = addressController.moduleList != null && addressController.selectedModuleIndex != -1
        && addressController.moduleList![addressController.selectedModuleIndex!].moduleType == 'rental';
    final int tabIndex = _tabController.index;

    return Form(
      key: _formKey,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [

        _SectionCard(
          title: 'basic_information'.tr,
          subtitle: 'here_you_setup_your_all_business_information'.tr,
          children: [

            _FieldGroup(children: [
              TabBar(
                controller: _tabController,
                isScrollable: true,
                tabAlignment: TabAlignment.start,
                padding: EdgeInsets.zero,
                labelPadding: const EdgeInsets.only(right: Dimensions.paddingSizeLarge),
                indicatorColor: Theme.of(context).primaryColor,
                indicatorWeight: 2,
                labelColor: Theme.of(context).primaryColor,
                unselectedLabelColor: Theme.of(context).hintColor,
                labelStyle: robotoMedium.copyWith(fontSize: Dimensions.fontSizeDefault),
                unselectedLabelStyle: robotoRegular.copyWith(fontSize: Dimensions.fontSizeDefault),
                dividerColor: Theme.of(context).disabledColor.withValues(alpha: 0.3),
                tabs: [for(final Language language in _languageList!) Tab(height: 30, text: _languageLabel(language))],
              ),
              const SizedBox(height: Dimensions.paddingSizeDefault),

              CustomTextFieldWidget(
                key: ValueKey('name_$tabIndex'),
                hintText: 'type_your_business_name'.tr,
                labelText: 'business_name'.tr,
                controller: _nameController[tabIndex],
                focusNode: _nameFocus[tabIndex],
                inputType: TextInputType.name,
                capitalization: TextCapitalization.words,
                required: tabIndex == 0,
                validator: tabIndex == 0 ? (value) => ValidateCheck.validateEmptyText(value, 'business_name_field_is_required'.tr) : null,
              ),
              const SizedBox(height: Dimensions.paddingSizeDefault),

              /// Zone, then address, then the map: the shared registration layout.
              SelectLocationAndModuleViewWidget(
                fromView: true, forVendorRegistration: true, initialPosition: _initialPosition,
                addressController: _addressController[tabIndex], addressFocus: _addressFocus[tabIndex],
                fieldSpacing: Dimensions.paddingSizeDefault,
              ),
            ]),
            const SizedBox(height: Dimensions.paddingSizeLarge),

            _FieldGroup(children: [
              CustomTextFieldWidget(
                hintText: 'business_email'.tr,
                labelText: 'business_email'.tr,
                controller: _emailController,
                focusNode: _emailFocus,
                nextFocus: _phoneFocus,
                inputType: TextInputType.emailAddress,
                required: true,
                validator: (value) => ValidateCheck.validateEmail(value),
              ),
              const SizedBox(height: Dimensions.paddingSizeDefault),

              CustomTextFieldWidget(
                hintText: 'type_your_number'.tr,
                labelText: 'business_phone'.tr,
                controller: _phoneController,
                focusNode: _phoneFocus,
                inputType: TextInputType.phone,
                inputAction: TextInputAction.done,
                isPhone: true,
                onCountryChanged: (CountryCode countryCode) => _countryDialCode = countryCode.dialCode,
                countryDialCode: _countryDialCode != null ? CountryCode.fromCountryCode(Get.find<SplashController>().configModel!.country!).code
                    : Get.find<LocalizationController>().locale.countryCode,
                required: true,
                validator: (value) => ValidateCheck.validateEmptyText(value, null),
              ),
              const SizedBox(height: Dimensions.paddingSizeDefault),

              // The business type is the module; the plan on offer depends on it.
              // A store keeps its business type; the edit call does not take one.
              _isEdit ? _OutlinedPickerField(
                label: 'business_type'.tr, value: _details?.moduleName ?? '', icon: Icons.lock_outline,
              ) : _RequiredFormField(
                validator: () => Get.find<AddressController>().selectedModuleIndex == -1 ? 'please_select_module_first'.tr : null,
                builder: (hasError, revalidate) => addressController.selectedZoneIndex != -1
                    ? ModuleViewWidget(hasError: hasError, onChanged: revalidate)
                    : _HintBox(text: 'select_zone_to_choose_business_type'.tr, hasError: hasError),
              ),
              const SizedBox(height: Dimensions.paddingSizeDefault),

              if(isRentalModule) ...[
                _RequiredFormField(
                  validator: () => Get.find<AddressController>().pickupZoneIdList.isEmpty ? 'please_select_pickup_zone'.tr : null,
                  builder: (hasError, revalidate) => PickupZoneWidget(isRequired: true, onChanged: revalidate),
                ),
                const SizedBox(height: Dimensions.paddingSizeDefault),
              ],

              _RequiredFormField(
                validator: () => _deliveryTimeError(Get.find<AuthController>()),
                builder: (hasError, revalidate) => _OutlinedPickerField(
                  label: _timeLabelKey(addressController).tr, isRequired: true, hasError: hasError,
                  value: '${authController.storeMinTime} : ${authController.storeMaxTime} ${authController.storeTimeUnit}',
                  icon: Icons.access_time_filled,
                  onTap: () => Get.dialog(const CustomTimePickerWidget()).then((_) => revalidate()),
                ),
              ),
            ]),
            const SizedBox(height: Dimensions.paddingSizeLarge),

            _FieldGroup(children: [
              _UploadCard(
                title: 'business_logo'.tr, isRequired: true,
                subtitle: '${'jpg_jpeg_png_image_size_max_2_mb'.tr} (1:1)',
                child: _RequiredFormField(
                  validator: () => Get.find<AuthController>().pickedLogo == null && _details?.logoFullUrl == null ? 'select_business_logo'.tr : null,
                  center: true,
                  builder: (hasError, revalidate) => _ImageUploadBox(
                    file: authController.pickedLogo, networkUrl: _details?.logoFullUrl, width: 140, aspectRatio: 1, hasError: hasError,
                    onTap: () => authController.pickImageForReg(true, false).then((_) => revalidate()),
                  ),
                ),
              ),
              const SizedBox(height: Dimensions.paddingSizeDefault),

              _UploadCard(
                title: 'business_cover'.tr, isRequired: true,
                subtitle: '${'jpg_jpeg_png_image_size_max_2_mb'.tr} (3:1)',
                child: _RequiredFormField(
                  validator: () => Get.find<AuthController>().pickedCover == null && _details?.coverPhotoFullUrl == null ? 'select_business_cover_photo'.tr : null,
                  builder: (hasError, revalidate) => _ImageUploadBox(
                    file: authController.pickedCover, networkUrl: _details?.coverPhotoFullUrl, aspectRatio: 3, hasError: hasError,
                    onTap: () => authController.pickImageForReg(false, false).then((_) => revalidate()),
                  ),
                ),
              ),
            ]),
          ],
        ),
        const SizedBox(height: 12),

        _SectionCard(
          title: 'business_tin'.tr,
          subtitle: 'setup_your_business_tin'.tr,
          children: [
            _FieldGroup(children: [
              CustomTextFieldWidget(
                hintText: 'type_your_tin'.tr,
                labelText: 'taxpayer_identification_number_tin'.tr,
                controller: _tinNumberController,
                inputAction: TextInputAction.done,
                required: true,
                validator: (value) => ValidateCheck.validateEmptyText(value, 'enter_tin'.tr),
              ),
              const SizedBox(height: Dimensions.paddingSizeDefault),

              _RequiredFormField(
                validator: () => (Get.find<AuthController>().tinExpireDate?.isEmpty ?? true) ? 'select_tin_expire_date'.tr : null,
                builder: (hasError, revalidate) => _OutlinedPickerField(
                  label: 'expire_date'.tr, isRequired: true, hasError: hasError,
                  value: authController.tinExpireDate ?? 'select_expire_date'.tr,
                  icon: Icons.calendar_month_outlined,
                  onTap: () async {
                    final DateTime? pickedDate = await showDatePicker(
                      context: context, firstDate: DateTime.now(), initialDate: DateTime.now(), lastDate: DateTime(2100),
                    );
                    if(pickedDate != null) {
                      authController.setTinExpireDate(pickedDate);
                      revalidate();
                    }
                  },
                ),
              ),
              const SizedBox(height: Dimensions.paddingSizeDefault),

              _UploadCard(
                title: 'tin_certificate'.tr,
                subtitle: 'jpg_jpeg_png_image_size_max_2_mb'.tr,
                child: authController.tinFiles!.isNotEmpty ? _PickedFileTile(
                  fileName: authController.tinFiles!.first.path.split('/').last,
                  onRemove: () => authController.removeFile(0),
                ) : _existingTinCertificateUrl != null ? _PickedFileTile(
                  // The saved certificate; removing it only frees the slot for a new one.
                  fileName: _existingTinCertificateUrl!.split('/').last,
                  onRemove: () => setState(() => _existingTinCertificateUrl = null),
                ) : _ImageUploadBox(
                  aspectRatio: 3, onTap: () => authController.pickFiles(),
                ),
              ),
            ]),
          ],
        ),
      ]),
    );
  }

  // ─── Plan ──────────────────────────────────────────────────────────────────

  /// The plan offer depends on the module, so it is fetched only once the form is complete.
  void _loadPlan(AuthController authController, AddressController addressController) {
    final int? moduleId = addressController.moduleList![addressController.selectedModuleIndex!].id;
    if(moduleId == null) {
      return;
    }
    Get.find<StoreManagementController>().getStorePlan(moduleId).then((_) {
      final StorePlanModel? plan = Get.find<StoreManagementController>().storePlan;
      if(plan != null) {
        authController.setBusiness(_defaultBusiness(plan));
      }
    });
  }

  Widget _buildPlanStep(AuthController authController, AddressController addressController, StoreManagementController storeManagementController) {
    final StorePlanModel? plan = storeManagementController.storePlan;

    if(storeManagementController.isPlanLoading) {
      return const Padding(padding: EdgeInsets.only(top: 150), child: Center(child: CircularProgressIndicator()));
    }
    if(plan == null) {
      return Padding(
        padding: const EdgeInsets.only(top: 150),
        child: Center(child: TextButton.icon(
          onPressed: () => _loadPlan(authController, addressController),
          icon: const Icon(Icons.refresh),
          label: Text('retry'.tr),
        )),
      );
    }

    final bool isRentalModule = addressController.moduleList != null && addressController.selectedModuleIndex != -1
        && addressController.moduleList![addressController.selectedModuleIndex!].moduleType == 'rental';
    final bool isSubscription = authController.businessIndex == 1;

    return _SectionCard(
      title: isSubscription ? 'subscription_plan'.tr : 'business_plan'.tr,
      subtitle: 'here_you_setup_your_business_plan'.tr,
      children: [

        // Both models on offer: let the vendor choose. Only one: it is simply the plan.
        if(plan.commissionOn && plan.subscriptionOn) ...[
          Row(children: [
            Expanded(child: BaseCardWidget(authController: authController, title: 'commission_base'.tr, index: 0, onTap: () => authController.setBusiness(0))),
            const SizedBox(width: Dimensions.paddingSizeDefault),
            Expanded(child: BaseCardWidget(authController: authController, title: 'subscription_base'.tr, index: 1, onTap: () => authController.setBusiness(1))),
          ]),
          const SizedBox(height: Dimensions.paddingSizeLarge),
        ],

        if(!isSubscription) _FieldGroup(children: [
          Text(
            "${'vendor_will_pay'.tr} ${plan.commission}% ${'commission_to'.tr} ${Get.find<SplashController>().configModel!.businessName} ${'from_each_order_You_will_get_access_of_all'.tr}",
            style: robotoRegular.copyWith(fontSize: Dimensions.fontSizeSmall, color: Theme.of(context).textTheme.bodyLarge?.color?.withValues(alpha: 0.7)),
            textAlign: TextAlign.justify,
          ),
        ]) else ...[
          Container(
            height: 440,
            padding: const EdgeInsets.symmetric(vertical: Dimensions.paddingSizeDefault),
            decoration: BoxDecoration(
              color: Theme.of(context).disabledColor.withValues(alpha: 0.06),
              borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
            ),
            child: plan.packages.isNotEmpty ? Swiper(
              itemCount: plan.packages.length,
              viewportFraction: 0.75,
              scale: 0.9,
              itemBuilder: (context, index) => PackageCardWidget(
                currentIndex: authController.activeSubscriptionIndex == index ? index : null,
                package: plan.packages[index], isRental: isRentalModule,
              ),
              onIndexChanged: (index) => authController.selectSubscriptionCard(index),
            ) : Center(child: Text('no_package_available'.tr, style: robotoMedium)),
          ),

          if(plan.packages.isNotEmpty) ...[
            const SizedBox(height: Dimensions.paddingSizeLarge),
            Text('choose_payment_method'.tr, style: robotoBold),
            const SizedBox(height: Dimensions.paddingSizeDefault),

            if(plan.freeTrialOn) _PaymentOption(
              title: '${'continue_with'.tr} ${plan.freeTrialDays} ${'days'.tr} ${'days_free_trial'.tr}',
              isSelected: storeManagementController.planPayment == 'free_trial',
              onTap: () => storeManagementController.setPlanPayment('free_trial'),
            ),

            _PaymentOption(
              title: 'wallet'.tr,
              subtitle: '${'wallet_balance'.tr}: ${PriceConverterHelper.convertPrice(plan.walletBalance)}',
              isSelected: storeManagementController.planPayment == 'wallet',
              onTap: () => storeManagementController.setPlanPayment('wallet'),
            ),

            for(final StorePlanPaymentMethod method in plan.paymentMethods)
              if(method.key != null) _PaymentOption(
                title: method.title ?? method.key!,
                image: method.imageFullUrl,
                isSelected: storeManagementController.planPayment == method.key,
                onTap: () => storeManagementController.setPlanPayment(method.key!),
              ),
          ],
        ],
      ],
    );
  }

  // ─── Actions ───────────────────────────────────────────────────────────────

  Widget _buildBottomBar(AuthController authController, AddressController addressController) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeDefault, vertical: Dimensions.paddingSizeSmall),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 10, offset: const Offset(0, -2))],
      ),
      child: SafeArea(top: false, child: Row(children: [
        Expanded(child: CustomButtonWidget(
          buttonText: 'reset'.tr,
          color: Theme.of(context).disabledColor.withValues(alpha: 0.2),
          textColor: Theme.of(context).textTheme.bodyLarge?.color?.withValues(alpha: 0.7),
          onPressed: () => _isPlanStep ? _resetPlan(authController) : _isEdit ? _resetToSaved() : _resetForm(authController, addressController),
        )),
        const SizedBox(width: Dimensions.paddingSizeDefault),

        Expanded(child: GetBuilder<StoreManagementController>(builder: (storeManagementController) => CustomButtonWidget(
          buttonText: _isEdit ? 'update'.tr : _isPlanStep ? 'submit'.tr : 'next'.tr,
          isLoading: _isEdit ? storeManagementController.isUpdatingStore : storeManagementController.isAddingStore,
          onPressed: () => _isPlanStep ? _submit(authController, addressController) : _goToPlan(authController, addressController),
        ))),
      ])),
    );
  }

  void _goToPlan(AuthController authController, AddressController addressController) {
    // Only the default language's name and address are required, so check them on their own tab.
    if(_tabController.index != 0) {
      _tabController.index = 0;
      WidgetsBinding.instance.addPostFrameCallback((_) => _goToPlan(authController, addressController));
      return;
    }
    final bool fieldsValid = _formKey.currentState!.validate();
    final bool isRentalModule = addressController.moduleList != null && addressController.selectedModuleIndex != -1
        && addressController.moduleList![addressController.selectedModuleIndex!].moduleType == 'rental';

    // Module, delivery time, logo, cover and expire date are form fields, flagged in place by validate().
    String? error;
    if(!fieldsValid) {
      return;
    }else if(addressController.selectedZoneIndex == -1) {
      error = 'please_select_zone'.tr;
    }else if(_pickedLocation(addressController) == null) {
      error = 'set_business_location'.tr;
    }else if(isRentalModule && addressController.pickupZoneIdList.isEmpty) {
      error = 'please_select_pickup_zone'.tr;
    }

    if(error != null) {
      showCustomSnackBar(error);
      return;
    }
    if(_isEdit) {
      _update(authController, addressController);
      return;
    }
    setState(() => _isPlanStep = true);
    _scrollController.jumpTo(0);
    _loadPlan(authController, addressController);
  }

  /// Rental and service stores don't deliver, so their time field says "service time". No module picked yet counts as delivery.
  bool _isServiceTimeModule(AddressController addressController) {
    final int? index = addressController.selectedModuleIndex;
    if(addressController.moduleList == null || index == null || index == -1) {
      return false;
    }
    final String? moduleType = addressController.moduleList![index].moduleType;
    return moduleType == 'rental' || moduleType == 'service';
  }

  bool _isRentalModule(AddressController addressController) {
    final int? index = addressController.selectedModuleIndex;
    return addressController.moduleList != null && index != null && index != -1
        && addressController.moduleList![index].moduleType == 'rental';
  }

  /// Rental stores set a pickup time, service stores a service time, everything else a delivery time.
  String _timeLabelKey(AddressController addressController) {
    if(_isRentalModule(addressController)) {
      return 'min_max_pickup_time';
    }
    return _isServiceTimeModule(addressController) ? 'min_max_service_time' : 'min_max_delivery_time';
  }

  String? _deliveryTimeError(AuthController authController) {
    final AddressController addressController = Get.find<AddressController>();
    final bool isServiceTime = _isServiceTimeModule(addressController);
    final bool isPickupTime = _isRentalModule(addressController);
    final double? minTime = double.tryParse(authController.storeMinTime);
    final double? maxTime = double.tryParse(authController.storeMaxTime);
    if(minTime == null || maxTime == null) {
      return (isPickupTime ? 'please_enter_the_max_min_pickup_time' : isServiceTime ? 'please_enter_the_max_min_service_time' : 'please_enter_the_max_min_delivery_time').tr;
    }else if(minTime > maxTime) {
      return (isPickupTime ? 'maximum_pickup_time_can_not_be_smaller_then_minimum_pickup_time' : isServiceTime ? 'maximum_service_time_can_not_be_smaller_then_minimum_service_time' : 'maximum_delivery_time_can_not_be_smaller_then_minimum_delivery_time').tr;
    }
    // The 10-minute floor is a delivery promise; it doesn't apply to rental or service time.
    if(!isServiceTime && authController.isMinDeliveryTimeTooShort) {
      return 'minimum_delivery_time_cannot_be_less_than_10_minutes'.tr;
    }
    return null;
  }

  void _onBack() {
    // The store is already created and only its payment is left, so the payment methods stay on screen.
    if(_isPlanStep && Get.find<StoreManagementController>().unpaidStoreId != null) {
      showCustomSnackBar('please_complete_the_payment_to_add_your_store'.tr);
      return;
    }
    if(_isPlanStep) {
      setState(() => _isPlanStep = false);
    }else {
      showCustomBottomSheet(child: ConfirmationBottomSheetWidget(
        icon: Images.support, title: (_isEdit ? 'your_changes_are_not_saved_yet' : 'your_store_is_not_added_yet').tr,
        description: 'are_you_sure_to_go_back'.tr, isLogOut: true,
        onYesPressed: () {
          Get.back();
          Get.back();
        },
      ));
    }
  }

  void _resetForm(AuthController authController, AddressController addressController) {
    _formKey.currentState?.reset();
    for(final TextEditingController controller in [..._nameController, ..._addressController, _emailController, _phoneController, _tinNumberController]) {
      controller.clear();
    }
    _lastPickedAddress = null;
    _countryDialCode = CountryCode.fromCountryCode(Get.find<SplashController>().configModel!.country!).dialCode;
    _tabController.animateTo(0);
    authController.resetData();
    authController.pickImageForReg(false, true);
    addressController.getZoneList().then((_) => addressController.clearZoneSelection());
    addressController.clearPickupZone();
    _scrollController.jumpTo(0);
    setState(() {});
  }

  void _resetPlan(AuthController authController) {
    final StoreManagementController storeManagementController = Get.find<StoreManagementController>();
    final StorePlanModel? plan = storeManagementController.storePlan;
    if(plan != null) {
      authController.setBusiness(_defaultBusiness(plan));
    }
    storeManagementController.clearPlanPayment();
  }

  /// The first plan the business setup offers: commission (0) when it is on, else subscription (1).
  int _defaultBusiness(StorePlanModel plan) => plan.commissionOn || !plan.subscriptionOn ? 0 : 1;

  /// `POST business/stores` — the details and the business model in one call (tracker 3.4).
  void _submit(AuthController authController, AddressController addressController) {
    final StoreManagementController storeManagementController = Get.find<StoreManagementController>();
    final StorePlanModel? plan = storeManagementController.storePlan;
    if(plan == null) {
      return;
    }

    final bool isSubscription = authController.businessIndex == 1;
    if(isSubscription && plan.packages.isEmpty) {
      showCustomSnackBar('no_package_available'.tr);
      return;
    }
    if(isSubscription && storeManagementController.planPayment == null) {
      showCustomSnackBar('select_a_payment_method'.tr);
      return;
    }

    // The store already exists after a failed gateway payment: pay its plan instead of posting it again.
    final int? unpaidStoreId = storeManagementController.unpaidStoreId;
    if(unpaidStoreId != null) {
      final int? retryPackageId = isSubscription ? plan.packages[authController.activeSubscriptionIndex].id : null;
      storeManagementController.chooseStorePlan(
        storeId: unpaidStoreId, packageId: retryPackageId,
        body: isSubscription ? {
          'business_plan': 'subscription', 'package_id': retryPackageId.toString(),
          'payment': storeManagementController.planPayment!, 'callback': RouteHelper.success,
        } : {'business_plan': 'commission'},
      );
      return;
    }

    final Map<String, String> body = _storeBody(authController, addressController);
    body['module_id'] = addressController.moduleList![addressController.selectedModuleIndex!].id.toString();

    int? packageId;
    if(isSubscription) {
      packageId = plan.packages[authController.activeSubscriptionIndex].id;
      body['package_id'] = packageId.toString();
      body['payment'] = storeManagementController.planPayment!;
      body['callback'] = RouteHelper.success;
    }else {
      body['business_plan'] = 'commission';
    }

    storeManagementController.addStore(
      body, logo: authController.pickedLogo, cover: authController.pickedCover,
      tinCertificate: authController.tinFiles!.isNotEmpty ? authController.tinFiles!.first : null, packageId: packageId,
    );
  }

  /// The pin to save. When editing, the store's saved pin counts until the map reports one of its
  /// own, so an untouched location never blocks Update.
  LatLng? _pickedLocation(AddressController addressController) {
    return addressController.restaurantLocation ?? (_isEdit ? _initialPosition : null);
  }

  /// The fields add (3.4) and edit (3.7) share.
  Map<String, String> _storeBody(AuthController authController, AddressController addressController) {
    // The language tabs travel as parallel arrays: name[i] / address[i] is the i-th language.
    final Map<String, String> body = {};
    // The repository sends these as repeated `pickup_zones[]` fields.
    if(_isRentalModule(addressController)) {
      body['pickup_zones'] = addressController.pickupZoneIdList.join(',');
    }
    for(int index = 0; index < _languageList!.length; index++) {
      body['lang[$index]'] = _languageList[index].key ?? '';
      body['name[$index]'] = _nameController[index].text.trim();
      body['address[$index]'] = _addressController[index].text.trim();
    }
    body.addAll({
      'latitude': _pickedLocation(addressController)!.latitude.toString(),
      'longitude': _pickedLocation(addressController)!.longitude.toString(),
      'zone_id': addressController.zoneList![addressController.selectedZoneIndex!].id.toString(),
      'email': _emailController.text.trim(),
      'phone': '$_countryDialCode${_phoneController.text.trim()}',
      'minimum_delivery_time': authController.storeMinTime,
      'maximum_delivery_time': authController.storeMaxTime,
      'delivery_time_type': _deliveryTimeType(authController.storeTimeUnit),
      'tin': _tinNumberController.text.trim(),
      'tin_expire_date': authController.tinExpireDate ?? '',
    });
    return body;
  }

  /// The time picker keeps its unit as the translated label ("Minute", "মিনিট"…);
  /// the API takes `min`, `hours` or `days`.
  String _deliveryTimeType(String unit) {
    if(unit == 'hours' || unit == 'hours'.tr) {
      return 'hours';
    }
    if(unit == 'days' || unit == 'days'.tr) {
      return 'days';
    }
    return 'min';
  }

  /// `POST business/stores/update` — files only when the vendor picked new ones.
  void _update(AuthController authController, AddressController addressController) {
    Get.find<StoreManagementController>().updateStore(
      widget.storeId!, _storeBody(authController, addressController),
      logo: authController.pickedLogo, cover: authController.pickedCover,
      tinCertificate: authController.tinFiles!.isNotEmpty ? authController.tinFiles!.first : null,
    );
  }

  /// Edit's Reset puts the saved store back rather than emptying the form.
  void _resetToSaved() {
    final AuthController authController = Get.find<AuthController>();
    _formKey.currentState?.reset();
    authController.resetData();
    authController.pickImageForReg(false, true);
    _tabController.animateTo(0);
    _scrollController.jumpTo(0);
    setState(() => _isPrefilling = true);
    _prefill();
  }
}

// ─── Building blocks ─────────────────────────────────────────────────────────

/// A white card with a title and a line of help under it, as in the vendor sign-up.
class _SectionCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final List<Widget> children;
  const _SectionCard({required this.title, required this.subtitle, required this.children});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
        boxShadow: [BoxShadow(color: Colors.grey.withValues(alpha: 0.1), spreadRadius: 1, blurRadius: 10, offset: const Offset(0, 1))],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title, style: robotoBold.copyWith(fontSize: Dimensions.fontSizeLarge)),
        const SizedBox(height: Dimensions.paddingSizeExtraSmall),
        Text(subtitle, style: robotoRegular.copyWith(fontSize: Dimensions.fontSizeSmall, color: Theme.of(context).hintColor)),
        const SizedBox(height: Dimensions.paddingSizeLarge),
        ...children,
      ]),
    );
  }
}

/// The light grey block that groups related fields inside a section.
class _FieldGroup extends StatelessWidget {
  final List<Widget> children;
  const _FieldGroup({required this.children});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(Dimensions.paddingSizeSmall),
      decoration: BoxDecoration(
        color: Theme.of(context).disabledColor.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: children),
    );
  }
}

/// Puts a value set outside a text field (picker, dropdown, upload) into the form, so the
/// form's submit flags it in place like the text fields. [validator] reads the live value;
/// the child calls `revalidate` once it changes, which clears a shown error.
class _RequiredFormField extends StatelessWidget {
  final String? Function() validator;
  final Widget Function(bool hasError, VoidCallback revalidate) builder;
  final bool center;
  const _RequiredFormField({required this.validator, required this.builder, this.center = false});

  @override
  Widget build(BuildContext context) {
    return FormField<void>(
      validator: (_) => validator(),
      builder: (FormFieldState<void> field) => Column(
        crossAxisAlignment: center ? CrossAxisAlignment.center : CrossAxisAlignment.start,
        children: [
          if(center) const SizedBox(width: double.infinity),
          builder(field.hasError, () {
            if(field.mounted && field.hasError) {
              field.validate();
            }
          }),
          if(field.hasError) Padding(
            padding: EdgeInsets.only(left: center ? 0 : 12, top: Dimensions.paddingSizeExtraSmall),
            child: Text(field.errorText!, style: robotoRegular.copyWith(fontSize: Dimensions.fontSizeSmall, color: Theme.of(context).colorScheme.error)),
          ),
        ],
      ),
    );
  }
}

/// A tappable field drawn like an outlined text field, for values set by a picker.
class _OutlinedPickerField extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final bool isRequired;
  final bool hasError;
  final VoidCallback? onTap;
  const _OutlinedPickerField({required this.label, required this.value, required this.icon, this.onTap, this.isRequired = false, this.hasError = false});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
      child: Stack(clipBehavior: Clip.none, children: [
        Container(
          height: 56,
          padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeDefault),
          decoration: BoxDecoration(
            color: Theme.of(context).cardColor,
            borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
            border: Border.all(color: hasError ? Theme.of(context).colorScheme.error : Theme.of(context).disabledColor.withValues(alpha: 0.5)),
          ),
          child: Row(children: [
            Expanded(child: Text(value, style: robotoRegular.copyWith(fontSize: Dimensions.fontSizeDefault))),
            Icon(icon, color: Theme.of(context).primaryColor, size: 22),
          ]),
        ),
        Positioned(
          left: 10, top: -10,
          child: Container(
            color: Theme.of(context).cardColor,
            padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeExtraSmall),
            child: RichText(text: TextSpan(children: [
              TextSpan(text: label, style: robotoRegular.copyWith(fontSize: Dimensions.fontSizeSmall, color: Theme.of(context).hintColor)),
              if(isRequired) TextSpan(text: ' *', style: robotoRegular.copyWith(fontSize: Dimensions.fontSizeSmall, color: Theme.of(context).colorScheme.error)),
            ])),
          ),
        ),
      ]),
    );
  }
}

/// Stands in for the business type field until a zone is chosen, since the modules come per zone.
class _HintBox extends StatelessWidget {
  final String text;
  final bool hasError;
  const _HintBox({required this.text, this.hasError = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 56, width: double.infinity,
      alignment: Alignment.centerLeft,
      padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeDefault),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
        border: Border.all(color: hasError ? Theme.of(context).colorScheme.error : Theme.of(context).disabledColor.withValues(alpha: 0.5)),
      ),
      child: Text(text, style: robotoRegular.copyWith(color: Theme.of(context).hintColor)),
    );
  }
}

/// A white card holding one upload: its title, the format hint, then the upload box.
class _UploadCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final Widget child;
  final bool isRequired;
  const _UploadCard({required this.title, required this.subtitle, required this.child, this.isRequired = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: Theme.of(context).cardColor, borderRadius: BorderRadius.circular(Dimensions.radiusDefault)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        RichText(text: TextSpan(children: [
          TextSpan(text: title, style: robotoMedium.copyWith(fontSize: Dimensions.fontSizeDefault, color: Theme.of(context).textTheme.bodyLarge?.color)),
          if(isRequired) TextSpan(text: ' *', style: robotoMedium.copyWith(fontSize: Dimensions.fontSizeDefault, color: Theme.of(context).colorScheme.error)),
        ])),
        const SizedBox(height: Dimensions.paddingSizeExtraSmall),
        Text(subtitle, style: robotoRegular.copyWith(fontSize: Dimensions.fontSizeSmall, color: Theme.of(context).hintColor)),
        const SizedBox(height: Dimensions.paddingSizeLarge),
        child,
      ]),
    );
  }
}

/// The dashed "Click to Add" box; shows the picked image once there is one.
class _ImageUploadBox extends StatelessWidget {
  final XFile? file;
  final String? networkUrl;
  final double aspectRatio;
  final double? width;
  final bool hasError;
  final VoidCallback onTap;
  const _ImageUploadBox({this.file, this.networkUrl, required this.aspectRatio, this.width, this.hasError = false, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      child: AspectRatio(
        aspectRatio: aspectRatio,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
          child: DottedBorder(
            options: RoundedRectDottedBorderOptions(
              radius: const Radius.circular(Dimensions.radiusDefault),
              dashPattern: const [6, 4],
              strokeWidth: 1,
              color: hasError ? Theme.of(context).colorScheme.error : Theme.of(context).disabledColor.withValues(alpha: 0.6),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
              child: Container(
                width: double.infinity, height: double.infinity,
                color: Theme.of(context).disabledColor.withValues(alpha: 0.06),
                child: file != null ? (GetPlatform.isWeb
                    ? Image.network(file!.path, fit: BoxFit.cover)
                    : Image.file(File(file!.path), fit: BoxFit.cover)
                ) : (networkUrl != null && networkUrl!.isNotEmpty)
                    ? CustomImageWidget(image: networkUrl!, height: double.infinity, width: double.infinity, fit: BoxFit.cover)
                    : Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Icon(Icons.add_photo_alternate_outlined, size: 32, color: Theme.of(context).disabledColor),
                  const SizedBox(height: Dimensions.paddingSizeExtraSmall),
                  Text('click_to_add'.tr, style: robotoMedium.copyWith(fontSize: Dimensions.fontSizeSmall, color: Theme.of(context).colorScheme.tertiary)),
                ]),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The picked TIN certificate, with a way to take it off again.
class _PickedFileTile extends StatelessWidget {
  final String fileName;
  final VoidCallback onRemove;
  const _PickedFileTile({required this.fileName, required this.onRemove});

  @override
  Widget build(BuildContext context) {
    final String lower = fileName.toLowerCase();
    final IconData icon = lower.endsWith('.pdf') ? Icons.picture_as_pdf
        : (lower.endsWith('.doc') || lower.endsWith('.docx')) ? Icons.description : Icons.insert_drive_file;

    return Container(
      padding: const EdgeInsets.all(Dimensions.paddingSizeDefault),
      decoration: BoxDecoration(
        color: Theme.of(context).disabledColor.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
      ),
      child: Row(children: [
        Icon(icon, size: 32, color: Theme.of(context).colorScheme.error),
        const SizedBox(width: Dimensions.paddingSizeSmall),
        Expanded(child: Text(fileName, maxLines: 1, overflow: TextOverflow.ellipsis, style: robotoRegular)),
        IconButton(onPressed: onRemove, icon: Icon(Icons.delete_outline, color: Theme.of(context).colorScheme.error)),
      ]),
    );
  }
}

/// One way to pay for the chosen package.
class _PaymentOption extends StatelessWidget {
  final String title;
  final String? subtitle;
  final String? image;
  final bool isSelected;
  final VoidCallback onTap;
  const _PaymentOption({required this.title, this.subtitle, this.image, required this.isSelected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final Color primary = Theme.of(context).primaryColor;
    return Padding(
      padding: const EdgeInsets.only(bottom: Dimensions.paddingSizeDefault),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(Dimensions.paddingSizeDefault),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
            color: isSelected ? primary.withValues(alpha: 0.05) : Theme.of(context).cardColor,
            border: Border.all(color: isSelected ? primary : Theme.of(context).disabledColor.withValues(alpha: 0.2)),
          ),
          child: Row(children: [
            if(image != null && image!.isNotEmpty) ...[
              CustomImageWidget(image: image!, height: 24, width: 50, fit: BoxFit.contain),
              const SizedBox(width: Dimensions.paddingSizeSmall),
            ],
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: robotoMedium.copyWith(color: isSelected ? primary : Theme.of(context).textTheme.bodyLarge!.color)),
              if(subtitle != null) Text(subtitle!, style: robotoRegular.copyWith(fontSize: Dimensions.fontSizeSmall, color: Theme.of(context).hintColor)),
            ])),
            Icon(isSelected ? Icons.radio_button_checked : Icons.radio_button_off, color: isSelected ? primary : Theme.of(context).disabledColor),
          ]),
        ),
      ),
    );
  }
}

/// Edit Store while the saved store is being read.
class _FormShimmer extends StatelessWidget {
  const _FormShimmer();

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.all(Dimensions.paddingSizeDefault),
      children: const [
        ShimmerBox(height: 20, width: 160),
        SizedBox(height: Dimensions.paddingSizeSmall),
        ShimmerBox(height: 12, width: 240),
        SizedBox(height: Dimensions.paddingSizeLarge),
        ShimmerBox(height: 56, width: double.infinity, radius: Dimensions.radiusDefault),
        SizedBox(height: Dimensions.paddingSizeDefault),
        ShimmerBox(height: 56, width: double.infinity, radius: Dimensions.radiusDefault),
        SizedBox(height: Dimensions.paddingSizeDefault),
        ShimmerBox(height: 56, width: double.infinity, radius: Dimensions.radiusDefault),
        SizedBox(height: Dimensions.paddingSizeDefault),
        ShimmerBox(height: 150, width: double.infinity, radius: Dimensions.radiusDefault),
        SizedBox(height: Dimensions.paddingSizeDefault),
        ShimmerBox(height: 56, width: double.infinity, radius: Dimensions.radiusDefault),
        SizedBox(height: Dimensions.paddingSizeDefault),
        ShimmerBox(height: 56, width: double.infinity, radius: Dimensions.radiusDefault),
      ],
    );
  }
}
