import 'package:sixam_mart_store/common/widgets/custom_bottom_sheet_widget.dart';
import 'dart:io';

import 'package:country_code_picker/country_code_picker.dart';
import 'package:dotted_border/dotted_border.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:sixam_mart_store/common/widgets/confirmation_bottom_sheet_widget.dart';
import 'package:sixam_mart_store/common/widgets/custom_app_bar_widget.dart';
import 'package:sixam_mart_store/common/widgets/custom_button_widget.dart';
import 'package:sixam_mart_store/common/widgets/custom_snackbar_widget.dart';
import 'package:sixam_mart_store/common/widgets/custom_text_field_widget.dart';
import 'package:sixam_mart_store/features/address/controllers/address_controller.dart';
import 'package:sixam_mart_store/features/address/widgets/select_location_and_module_view_widget.dart';
import 'package:sixam_mart_store/features/auth/controllers/auth_controller.dart';
import 'package:sixam_mart_store/features/auth/widgets/pass_view_widget.dart';
import 'package:sixam_mart_store/features/forgot_password/screens/verification_screen.dart';
import 'package:sixam_mart_store/features/language/controllers/language_controller.dart';
import 'package:sixam_mart_store/features/splash/controllers/splash_controller.dart';
import 'package:sixam_mart_store/helper/route_helper.dart';
import 'package:sixam_mart_store/helper/validate_check.dart';
import 'package:sixam_mart_store/util/dimensions.dart';
import 'package:sixam_mart_store/util/images.dart';
import 'package:sixam_mart_store/util/styles.dart';

class VendorRegistrationScreen extends StatefulWidget {
  const VendorRegistrationScreen({super.key});

  @override
  State<VendorRegistrationScreen> createState() => _VendorRegistrationScreenState();
}

class _VendorRegistrationScreenState extends State<VendorRegistrationScreen> {

  final TextEditingController _businessNameController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _addressController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController = TextEditingController();
  final FocusNode _businessNameFocus = FocusNode();
  final FocusNode _phoneFocus = FocusNode();
  final FocusNode _addressFocus = FocusNode();
  final FocusNode _emailFocus = FocusNode();
  final FocusNode _passwordFocus = FocusNode();
  final FocusNode _confirmPasswordFocus = FocusNode();

  final ScrollController _scrollController = ScrollController();
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  String? _countryDialCode;

  @override
  void initState() {
    super.initState();
    _countryDialCode = CountryCode.fromCountryCode(Get.find<SplashController>().configModel!.country!).dialCode;
    Get.find<AuthController>().resetData();
    Get.find<AddressController>().getZoneList().then((_) => Get.find<AddressController>().clearZoneSelection());
    if(Get.find<AuthController>().showPassView){
      Get.find<AuthController>().showHidePass(isUpdate: false);
    }
    Get.find<AuthController>().pickImageForReg(false, true);
    Get.find<AddressController>().clearPickupZone();
  }

  @override
  void dispose() {
    _businessNameController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _businessNameFocus.dispose();
    _phoneFocus.dispose();
    _addressFocus.dispose();
    _emailFocus.dispose();
    _passwordFocus.dispose();
    _confirmPasswordFocus.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GetBuilder<AuthController>(builder: (authController) {
      return GetBuilder<AddressController>(builder: (addressController) {

        if(addressController.storeAddress != null) {
          _addressController.text = addressController.storeAddress.toString();
        }

        return PopScope(
          canPop: false,
          onPopInvokedWithResult: (didPop, result) async {
            if(!didPop) {
              await _showBackPressedDialogue('your_registration_not_setup_yet'.tr);
            }
          },
          child: Scaffold(
            appBar: CustomAppBarWidget(title: 'join_as_vendor'.tr, onTap: () => _showBackPressedDialogue('your_registration_not_setup_yet'.tr)),

            body: Column(children: [

              Expanded(child: SingleChildScrollView(
                controller: _scrollController,
                padding: const EdgeInsets.all(Dimensions.paddingSizeDefault),
                child: Form(
                  key: _formKey,
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [

                    _SectionCard(
                      title: 'basic_information'.tr,
                      subtitle: 'here_you_setup_your_all_business_information'.tr,
                      children: [

                        CustomTextFieldWidget(
                          hintText: 'vendor_name'.tr,
                          labelText: 'vendor_name'.tr,
                          controller: _businessNameController,
                          focusNode: _businessNameFocus,
                          nextFocus: _phoneFocus,
                          inputType: TextInputType.name,
                          capitalization: TextCapitalization.words,
                          required: true,
                          validator: (value) => ValidateCheck.validateEmptyText(value, 'business_name_field_is_required'.tr),
                        ),
                        const SizedBox(height: Dimensions.paddingSizeExtremeLarge),

                        CustomTextFieldWidget(
                          hintText: 'type_your_number'.tr,
                          labelText: 'vendor_phone'.tr,
                          controller: _phoneController,
                          focusNode: _phoneFocus,
                          nextFocus: _addressFocus,
                          inputType: TextInputType.phone,
                          isPhone: true,
                          onCountryChanged: (CountryCode countryCode) {
                            _countryDialCode = countryCode.dialCode;
                          },
                          countryDialCode: _countryDialCode != null ? CountryCode.fromCountryCode(Get.find<SplashController>().configModel!.country!).code
                              : Get.find<LocalizationController>().locale.countryCode,
                          required: true,
                          validator: (value) => ValidateCheck.validateEmptyText(value, null),
                        ),
                        const SizedBox(height: Dimensions.paddingSizeExtremeLarge),

                        /// Zone, address and the map stay exactly as the shared widget lays them out.
                        SelectLocationAndModuleViewWidget(
                          fromView: true, forVendorRegistration: true, addressController: _addressController, addressFocus: _addressFocus,
                        ),
                        const SizedBox(height: Dimensions.paddingSizeLarge),

                        _buildVendorLogo(authController),
                      ],
                    ),
                    const SizedBox(height: Dimensions.paddingSizeDefault),

                    _SectionCard(
                      title: 'login_credential'.tr,
                      subtitle: 'by_this_you_will_get_vendor_panel_and_app_login_credentials'.tr,
                      children: [

                        CustomTextFieldWidget(
                          hintText: 'email'.tr,
                          labelText: 'email'.tr,
                          controller: _emailController,
                          focusNode: _emailFocus,
                          nextFocus: _passwordFocus,
                          inputType: TextInputType.emailAddress,
                          required: true,
                          validator: (value) => ValidateCheck.validateEmail(value),
                        ),
                        const SizedBox(height: Dimensions.paddingSizeExtremeLarge),

                        CustomTextFieldWidget(
                          hintText: 'password'.tr,
                          labelText: 'password'.tr,
                          controller: _passwordController,
                          focusNode: _passwordFocus,
                          nextFocus: _confirmPasswordFocus,
                          inputType: TextInputType.visiblePassword,
                          isPassword: true,
                          onChanged: (value) {
                            if(value != null && value.isNotEmpty) {
                              if(!authController.showPassView) {
                                authController.showHidePass();
                              }
                              authController.validPassCheck(value);
                            }else if(authController.showPassView) {
                              authController.showHidePass();
                            }
                          },
                          required: true,
                          validator: (value) => ValidateCheck.validatePassword(value, 'password_field_is_required'.tr),
                        ),
                        authController.showPassView ? const PassViewWidget() : const SizedBox(),
                        const SizedBox(height: Dimensions.paddingSizeExtremeLarge),

                        CustomTextFieldWidget(
                          hintText: 'confirm_password'.tr,
                          labelText: 'confirm_password'.tr,
                          controller: _confirmPasswordController,
                          focusNode: _confirmPasswordFocus,
                          inputType: TextInputType.visiblePassword,
                          inputAction: TextInputAction.done,
                          isPassword: true,
                          required: true,
                          validator: (value) => ValidateCheck.validateConfirmPassword(value, _passwordController.text),
                        ),
                      ],
                    ),

                  ]),
                ),
              )),

              Container(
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
                    onPressed: () => _resetForm(authController, addressController),
                  )),
                  const SizedBox(width: Dimensions.paddingSizeDefault),

                  Expanded(child: CustomButtonWidget(
                    buttonText: 'save_information'.tr,
                    isLoading: authController.isLoading,
                    onPressed: () => _saveInformation(authController, addressController),
                  )),

                ])),
              ),

            ]),
          ),
        );
      });
    });
  }

  void _resetForm(AuthController authController, AddressController addressController) {
    _formKey.currentState?.reset();
    _businessNameController.clear();
    _phoneController.clear();
    _addressController.clear();
    _emailController.clear();
    _passwordController.clear();
    _confirmPasswordController.clear();
    _countryDialCode = CountryCode.fromCountryCode(Get.find<SplashController>().configModel!.country!).dialCode;
    if(authController.showPassView) {
      authController.showHidePass();
    }
    authController.pickImageForReg(false, true);
    addressController.getZoneList().then((_) => addressController.clearZoneSelection());
    addressController.clearPickupZone();
    _scrollController.jumpTo(_scrollController.position.minScrollExtent);
    setState(() {});
  }

  /// Sign-up, step one. The server validates the whole form before texting a code, so a
  /// taken email or a pin outside the zone is reported here and costs no SMS. On success
  /// the code screen takes the same form to create the account.
  void _saveInformation(AuthController authController, AddressController addressController) {
    if(!_formKey.currentState!.validate()) {
      return;
    }
    if(authController.pickedLogo == null) {
      showCustomSnackBar('select_vendor_profile_picture'.tr);
    }else if(addressController.selectedZoneIndex == -1) {
      showCustomSnackBar('please_select_zone'.tr);
    }else if(addressController.restaurantLocation == null) {
      showCustomSnackBar('set_vendor_location'.tr);
    }else {
      final String phone = '$_countryDialCode${_phoneController.text.trim()}';
      final Map<String, String> data = {
        'name': _businessNameController.text.trim(),
        'phone': phone,
        'zone_id': addressController.zoneList![addressController.selectedZoneIndex!].id.toString(),
        'address': _addressController.text.trim(),
        'latitude': addressController.restaurantLocation!.latitude.toString(),
        'longitude': addressController.restaurantLocation!.longitude.toString(),
        'email': _emailController.text.trim(),
        'password': _passwordController.text.trim(),
      };

      authController.sendVendorRegistrationOtp(data).then((bool isSent) {
        if(isSent) {
          Get.to(() => VerificationScreen(phone: phone, registrationData: data));
        }
      });
    }
  }


  Widget _buildVendorLogo(AuthController authController) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [

      Row(children: [
        Text('vendor_profile_picture'.tr, style: robotoMedium.copyWith(fontSize: Dimensions.fontSizeDefault)),
        Text(' (${'1:1'})', style: robotoRegular.copyWith(color: Theme.of(context).hintColor, fontSize: Dimensions.fontSizeSmall)),
        Text(' *', style: robotoRegular.copyWith(color: Colors.red, fontSize: Dimensions.fontSizeDefault)),
      ]),
      const SizedBox(height: Dimensions.paddingSizeDefault),

      Align(alignment: Alignment.center, child: Stack(children: [
        Padding(
          padding: const EdgeInsets.all(Dimensions.paddingSizeExtraSmall),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(Dimensions.radiusSmall),
            child: authController.pickedLogo != null ? GetPlatform.isWeb ? Image.network(
              authController.pickedLogo!.path, width: 120, height: 120, fit: BoxFit.cover,
            ) : Image.file(
              File(authController.pickedLogo!.path), width: 120, height: 120, fit: BoxFit.cover,
            ) : SizedBox(
              width: 120, height: 120,
              child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [

                Icon(CupertinoIcons.photo_camera_solid, size: 30, color: Theme.of(context).disabledColor.withValues(alpha: 0.6)),

                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeSmall),
                  child: Text(
                    'upload_vendor_profile_picture'.tr,
                    style: robotoRegular.copyWith(color: Theme.of(context).textTheme.bodyLarge?.color?.withValues(alpha: 0.7), fontSize: Dimensions.fontSizeSmall), textAlign: TextAlign.center,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeSmall),
                  child: Text(
                    'thumbnail_image_format'.tr,
                    style: robotoRegular.copyWith(color: Theme.of(context).disabledColor.withValues(alpha: 0.6), fontSize: Dimensions.fontSizeSmall),
                    textAlign: TextAlign.center,
                  ),
                ),

              ]),
            ),
          ),
        ),
        Positioned(
          bottom: 0, right: 0, top: 0, left: 0,
          child: InkWell(
            onTap: () => authController.pickImageForReg(true, false),
            child: DottedBorder(
              options: RoundedRectDottedBorderOptions(
                color: Theme.of(context).primaryColor,
                strokeWidth: 1,
                strokeCap: StrokeCap.butt,
                dashPattern: const [5, 5],
                padding: const EdgeInsets.all(0),
                radius: const Radius.circular(Dimensions.radiusDefault),
              ),
              child: Center(
                child: Visibility(
                  visible: authController.pickedLogo != null,
                  child: Container(
                    padding: const EdgeInsets.all(Dimensions.paddingSizeExtraLarge),
                    decoration: BoxDecoration(
                      border: Border.all(width: 2, color: Colors.white),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(CupertinoIcons.photo_camera_solid, color: Colors.white),
                  ),
                ),
              ),
            ),
          ),
        ),
      ])),
    ]);
  }

  Future<void> _showBackPressedDialogue(String title) async {
    showCustomBottomSheet(child: ConfirmationBottomSheetWidget(icon: Images.support,
      title: title,
      description: 'are_you_sure_to_go_back'.tr, isLogOut: true,
      onYesPressed: () => Get.offAllNamed(RouteHelper.getSignInRoute()),
    ));
  }

}

class _SectionCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final List<Widget> children;
  const _SectionCard({required this.title, required this.subtitle, required this.children});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(Dimensions.paddingSizeDefault),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
        boxShadow: [BoxShadow(color: Colors.grey.withValues(alpha: 0.1), spreadRadius: 1, blurRadius: 10, offset: const Offset(0, 1))],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title, style: robotoBold.copyWith(fontSize: Dimensions.fontSizeLarge)),
        const SizedBox(height: Dimensions.paddingSizeExtraSmall),
        Text(subtitle, style: robotoRegular.copyWith(fontSize: Dimensions.fontSizeSmall, color: Theme.of(context).hintColor)),
        const SizedBox(height: Dimensions.paddingSizeExtraLarge),
        ...children,
      ]),
    );
  }
}
