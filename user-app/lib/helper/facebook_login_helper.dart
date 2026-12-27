import 'package:flutter_facebook_auth/flutter_facebook_auth.dart';
import 'package:get/get.dart';
import 'package:sixam_mart/common/models/response_model.dart';
import 'package:sixam_mart/common/widgets/custom_snackbar.dart';
import 'package:sixam_mart/features/auth/controllers/auth_controller.dart';
import 'package:sixam_mart/features/auth/domain/enum/centralize_login_enum.dart';
import 'package:sixam_mart/features/auth/domain/models/social_log_in_body.dart';

class FacebookLoginHelper {

  static Future<void> login({required Function(ResponseModel response, SocialLogInBody facebookBodyModel) onSuccess}) async {

    LoginResult result = await FacebookAuth.instance.login(
      permissions: ["public_profile", "email"],
      loginTracking: LoginTracking.limited,
    );
    if (result.status != LoginStatus.success || result.accessToken == null) {
      return;
    }

    Map userData = await FacebookAuth.instance.getUserData();

    SocialLogInBody facebookBodyModel = SocialLogInBody(
      email: userData['email'], token: result.accessToken!.tokenString, uniqueId: userData['id'],
      medium: 'facebook', loginType: CentralizeLoginType.social.name,
    );

    ResponseModel response = await Get.find<AuthController>().loginWithSocialMedia(facebookBodyModel);
    if (response.isSuccess) {
      onSuccess(response, facebookBodyModel);
    } else if (result.accessToken is LimitedToken) {
      // The backend verifies the token through the Graph API, which rejects Limited Login JWTs.
      await FacebookAuth.instance.logOut();
      showCustomSnackBar('facebook_login_could_not_be_completed'.tr);
    } else {
      showCustomSnackBar(response.message);
    }
  }

}

// SUMMARY
// Shared Facebook login flow used by all social-login entry points. Calls
// the backend with the resulting SocialLogInBody, and shows a translated error when a
// Limited Login token gets rejected instead of the raw backend message.
