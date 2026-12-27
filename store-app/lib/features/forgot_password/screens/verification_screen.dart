import 'dart:async';
import 'package:sixam_mart_store/common/models/response_model.dart';
import 'package:sixam_mart_store/features/auth/controllers/auth_controller.dart';
import 'package:sixam_mart_store/features/forgot_password/controllers/forgot_password_controller.dart';
import 'package:sixam_mart_store/features/splash/controllers/splash_controller.dart';
import 'package:sixam_mart_store/helper/route_helper.dart';
import 'package:sixam_mart_store/util/dimensions.dart';
import 'package:sixam_mart_store/util/styles.dart';
import 'package:sixam_mart_store/common/widgets/custom_app_bar_widget.dart';
import 'package:sixam_mart_store/common/widgets/custom_button_widget.dart';
import 'package:sixam_mart_store/common/widgets/custom_snackbar_widget.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:pin_code_fields/pin_code_fields.dart';

class VerificationScreen extends StatefulWidget {
  final String? email;
  /// Vendor sign-up: the code went to [phone], and [registrationData] is the form that is
  /// sent again, with the code, to create the account. Without it this is the
  /// forgot-password check for [email].
  final String? phone;
  final Map<String, String>? registrationData;
  const VerificationScreen({super.key, this.email, this.phone, this.registrationData});

  @override
  VerificationScreenState createState() => VerificationScreenState();
}

class VerificationScreenState extends State<VerificationScreen> {
  Timer? _timer;
  int _seconds = 0;
  String _registrationCode = '';

  bool get _isRegistration => widget.registrationData != null;
  /// Sign-up codes are 6 digits; the forgot-password one is 4.
  int get _codeLength => _isRegistration ? 6 : 4;

  @override
  void initState() {
    super.initState();

    _startTimer();
  }

  void _startTimer() {
    _seconds = 60;
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      _seconds = _seconds - 1;
      if(_seconds == 0) {
        timer.cancel();
        _timer?.cancel();
      }
      setState(() {});
    });
  }

  @override
  void dispose() {
    super.dispose();

    _timer?.cancel();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: CustomAppBarWidget(title: 'otp_verification'.tr),
      body: SafeArea(child: Center(child: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.all(Dimensions.paddingSizeSmall),
        child: Center(child: SizedBox(width: 1170, child: GetBuilder<AuthController>(builder: (authController) {
          return GetBuilder<ForgotPasswordController>(builder: (forgotPasswordController) {
          final String code = _isRegistration ? _registrationCode : forgotPasswordController.verificationCode;
          final bool isLoading = _isRegistration ? authController.isLoading : forgotPasswordController.isLoading;

          return Column(children: [

            Get.find<SplashController>().configModel!.demo! ? Text(
              _isRegistration ? 'for_demo_purpose_registration'.tr : 'for_demo_purpose'.tr, style: robotoRegular,
            ) : RichText(text: TextSpan(children: [
              TextSpan(text: 'enter_the_verification_sent_to'.tr, style: robotoRegular.copyWith(color: Theme.of(context).disabledColor)),
              TextSpan(text: ' ${_isRegistration ? widget.phone : widget.email}', style: robotoMedium.copyWith(color: Theme.of(context).textTheme.bodyLarge!.color)),
            ])),

            Padding(
              padding: EdgeInsets.symmetric(horizontal: _isRegistration ? Dimensions.paddingSizeLarge : 39, vertical: 35),
              child: MaterialPinField(
                length: _codeLength,
                keyboardType: TextInputType.number,
                mainAxisSize: MainAxisSize.max,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                theme: MaterialPinTheme(
                  shape: MaterialPinShape.outlined,
                  cellSize: _isRegistration ? const Size(48, 48) : const Size(60, 60),
                  spacing: 0,
                  borderWidth: 1,
                  focusedBorderWidth: 1,
                  borderRadius: BorderRadius.circular(Dimensions.radiusSmall),
                  focusedBorderColor: Theme.of(context).primaryColor.withValues(alpha: 0.2),
                  focusedFillColor: Colors.white,
                  fillColor: Theme.of(context).disabledColor.withValues(alpha: 0.2),
                  borderColor: Theme.of(context).primaryColor.withValues(alpha: 0.2),
                  filledBorderColor: Theme.of(context).primaryColor.withValues(alpha: 0.4),
                  filledFillColor: Theme.of(context).disabledColor.withValues(alpha: 0.2),
                  entryAnimation: MaterialPinAnimation.slide,
                  animationDuration: const Duration(milliseconds: 300),
                ),
                onChanged: _isRegistration ? (String value) => setState(() => _registrationCode = value) : forgotPasswordController.updateVerificationCode,
              ),
            ),

            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              Text(
                'did_not_receive_the_code'.tr,
                style: robotoRegular.copyWith(color: Theme.of(context).disabledColor),
              ),
              TextButton(
                onPressed: _seconds < 1 ? () {
                  if(_isRegistration) {
                    // Sends the same form again; the server texts a fresh code once the minute is up.
                    authController.sendVendorRegistrationOtp(widget.registrationData!).then((bool isSent) {
                      if(isSent) {
                        _startTimer();
                        showCustomSnackBar('resend_code_successful'.tr, isError: false);
                      }
                    });
                    return;
                  }
                  forgotPasswordController.forgetPassword(widget.email).then((value) {
                    if (value.isSuccess) {
                      _startTimer();
                      showCustomSnackBar('resend_code_successful'.tr, isError: false);
                    } else {
                      showCustomSnackBar(value.message);
                    }
                  });
                } : null,
                child: Text('${'resend'.tr}${_seconds > 0 ? ' ($_seconds)' : ''}'),
              ),
            ]),

            code.length == _codeLength ? !isLoading ? CustomButtonWidget(
              buttonText: 'verify'.tr,
              onPressed: () {
                if(_isRegistration) {
                  _register(authController);
                  return;
                }
                forgotPasswordController.verifyToken(widget.email).then((value) {
                  if(value.isSuccess) {
                    Get.toNamed(RouteHelper.getResetPasswordRoute(widget.email, forgotPasswordController.verificationCode, 'reset-password'));
                  }else {
                    showCustomSnackBar(value.message);
                  }
                });
              },
            ) : const Center(child: CircularProgressIndicator()) : const SizedBox.shrink(),

          ]);
          });
        }))),
      ))),
    );
  }

  /// The account is created pending admin approval, so the vendor cannot sign in yet:
  /// they go back to sign-in with the server's confirmation. A wrong or expired code is
  /// reported by the API check and leaves them here to try again.
  void _register(AuthController authController) {
    authController.registerVendor(widget.registrationData!, _registrationCode).then((ResponseModel response) {
      if(response.isSuccess) {
        Get.offAllNamed(RouteHelper.getSignInRoute());
        showCustomSnackBar(response.message ?? 'registration_successful_wait_for_approval'.tr, isError: false);
      }
    });
  }
}