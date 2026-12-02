import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:seizure_app/core/constants/privacy_notice.dart';
import 'package:seizure_app/core/controllers/firebase_auth_controller/firebase_auth_controller.dart';
import 'package:seizure_app/core/dtos/result_dto.dart';
import 'package:seizure_app/core/dtos/user_dto.dart';
import 'package:seizure_app/core/helpers/app_snackbar.dart';
import 'package:seizure_app/core/helpers/password_rules.dart';
import 'package:seizure_app/core/helpers/phone_number.dart';
import 'package:seizure_app/core/routes/app_routes.dart';
import 'package:seizure_app/core/services/app_mode_service.dart';
import 'package:seizure_app/core/services/firebase_collections_service.dart';
import 'package:seizure_app/core/services/firebase_messaging_service.dart';

/// [preSignup]: a new user, before an account exists. [completeProfile]: a
/// signed-in account whose profile or consent was never saved.
enum OnboardingMode { preSignup, completeProfile }

/// The screens of the flow. Name and invite are both step 1 of 2; the account
/// screen (consent and sign-up) is step 2 of 2.
enum OnboardingScreen {
  intro(0),
  name(1),
  invite(1),
  account(2);

  const OnboardingScreen(this.step);

  /// Position on the two-step progress bar; 0 for the intro, which has none.
  final int step;

  static const int totalSteps = 2;
}

class OnboardingBinding extends Bindings {
  @override
  void dependencies() {
    final Map<dynamic, dynamic>? args = Get.arguments as Map?;
    final OnboardingMode requestedMode =
        args?['mode'] as OnboardingMode? ?? OnboardingMode.preSignup;
    final OnboardingScreen? start = args?['screen'] as OnboardingScreen?;
    final OnboardingViewModel vm = Get.isRegistered<OnboardingViewModel>()
        ? Get.find<OnboardingViewModel>()
        : Get.put(OnboardingViewModel(), permanent: true);
    vm.setMode(requestedMode);
    if (start != null && requestedMode == OnboardingMode.preSignup) {
      vm.screen.value = start;
    }
  }
}

/// Onboarding runs before sign-up and keeps its answers here until there is an
/// account to attach them to. Nothing is written to Firestore before then.
///
/// Emergency contact and permissions are no longer asked here: they are items
/// in Home's Finish setup card, in any order, after the account exists.
class OnboardingViewModel extends GetxController {
  OnboardingViewModel({FirebaseAuthController? auth}) : _authOverride = auth {
    // In the constructor, not onInit, so the state is live in unit tests that
    // build the view model without Get.put.
    nameController.addListener(() => _name.value = nameController.text);
    phoneController.addListener(() => _phone.value = phoneController.text);
    emailController.addListener(() {
      _email.value = emailController.text;
      errorMessage.value = null;
    });
    passwordController.addListener(() {
      _password.value = passwordController.text;
      errorMessage.value = null;
    });
    inviteCodeController.addListener(
      () => _inviteCode.value = inviteCodeController.text,
    );
  }

  final FirebaseAuthController? _authOverride;
  FirebaseAuthController get _auth =>
      _authOverride ?? FirebaseAuthController.instance();

  final TextEditingController nameController = TextEditingController();
  final TextEditingController phoneController = TextEditingController();
  final TextEditingController emailController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();
  final TextEditingController inviteCodeController = TextEditingController();

  final Rx<OnboardingScreen> screen = OnboardingScreen.intro.obs;
  final Rx<OnboardingMode> mode = OnboardingMode.preSignup.obs;

  /// Must be a positive act: a pre-ticked box is not consent under POPIA.
  final RxBool privacyConsentGiven = false.obs;

  /// Came in with an invite code.
  final RxBool invited = false.obs;

  /// The invited person's answer to "Do you need SOS yourself?". Null until
  /// they choose: there is deliberately no default.
  final Rxn<bool> needsSos = Rxn<bool>();

  final RxBool isLoading = false.obs;
  final RxnString errorMessage = RxnString();

  // Mirrors of the text fields, so Obx rebuilds as people type.
  final RxString _name = ''.obs;
  final RxString _phone = ''.obs;
  final RxString _email = ''.obs;
  final RxString _password = ''.obs;
  final RxString _inviteCode = ''.obs;

  String get _uid => FirebaseAuth.instance.currentUser?.uid ?? '';
  String get _signedInEmail => FirebaseAuth.instance.currentUser?.email ?? '';

  @override
  void onClose() {
    nameController.dispose();
    phoneController.dispose();
    emailController.dispose();
    passwordController.dispose();
    inviteCodeController.dispose();
    super.onClose();
  }

  void setMode(OnboardingMode value) {
    mode.value = value;
    if (value == OnboardingMode.completeProfile &&
        screen.value == OnboardingScreen.intro) {
      screen.value = OnboardingScreen.name;
    }
  }

  // ---------------------------------------------------------------- state

  bool get isCompletingProfile => mode.value == OnboardingMode.completeProfile;

  String get name => _name.value.trim();
  bool get hasName => name.isNotEmpty;
  bool get emailValid => GetUtils.isEmail(_email.value.trim());
  bool get passwordValid => PasswordRules.isLongEnough(_password.value);
  String get passwordHint => PasswordRules.hint(_password.value);
  bool get hasInviteCode =>
      RegExp(r'^\d{6}$').hasMatch(_inviteCode.value.trim());

  /// The name shown in the live alert preview.
  String get previewName => hasName ? name : 'your name';

  String get phone => _phone.value.trim();
  String? get phoneError => PhoneNumber.validationError(phone);

  bool get canContinueFromName => hasName && phoneError == null;

  bool get canContinueFromInvite =>
      hasInviteCode && hasName && phoneError == null && needsSos.value != null;

  /// What is still missing on the invite screen, for the line under the
  /// disabled button.
  List<String> get inviteMissing => <String>[
    if (!hasInviteCode) 'enter your invite code',
    if (!hasName) 'add your name',
    if (phoneError != null) 'check your phone number',
    if (needsSos.value == null) 'answer the SOS question',
  ];

  bool get canCreateAccount =>
      privacyConsentGiven.value &&
      phoneError == null &&
      (isCompletingProfile || (emailValid && passwordValid));

  List<String> get accountMissing => <String>[
    if (phoneError != null) 'check your phone number',
    if (!privacyConsentGiven.value) 'agree to the privacy terms',
    if (!isCompletingProfile && !emailValid) 'add your email',
    if (!isCompletingProfile && !passwordValid)
      'use ${PasswordRules.minLength}+ characters',
  ];

  String get finishLabel =>
      isCompletingProfile ? 'Finish setup' : 'Create account';

  bool get canGoBack => switch (screen.value) {
    OnboardingScreen.intro => false,
    OnboardingScreen.name || OnboardingScreen.invite => !isCompletingProfile,
    OnboardingScreen.account => true,
  };

  // ------------------------------------------------------------ navigation

  /// "Get started" on the intro.
  void startStandard() {
    invited.value = false;
    needsSos.value = null;
    inviteCodeController.clear();
    screen.value = OnboardingScreen.name;
  }

  /// "Have an invite code?" on the intro.
  void startInvited() {
    invited.value = true;
    screen.value = OnboardingScreen.invite;
  }

  void continueFromName() {
    if (!canContinueFromName) return;
    screen.value = OnboardingScreen.account;
  }

  void continueFromInvite() {
    if (!canContinueFromInvite) return;
    screen.value = OnboardingScreen.account;
  }

  void chooseNeedsSos(bool value) => needsSos.value = value;

  void setPrivacyConsent(bool value) => privacyConsentGiven.value = value;

  /// Returns false when there is no earlier screen, so the route can pop.
  bool back() {
    if (!canGoBack) return false;
    screen.value = switch (screen.value) {
      OnboardingScreen.account =>
        invited.value ? OnboardingScreen.invite : OnboardingScreen.name,
      _ => OnboardingScreen.intro,
    };
    return true;
  }

  void goToSignIn() => Get.toNamed(AppRoutes.login);

  // --------------------------------------------------------------- submit

  Future<void> submit() async {
    if (!canCreateAccount || isLoading.value) return;
    isLoading.value = true;
    errorMessage.value = null;

    if (!isCompletingProfile) {
      try {
        await _auth.registerUser(
          emailController.text.trim(),
          passwordController.text,
        );
      } on FirebaseAuthException catch (e) {
        if (isClosed) return;
        isLoading.value = false;
        errorMessage.value = _mapAuthError(e.code);
        return;
      } catch (_) {
        if (isClosed) return;
        isLoading.value = false;
        errorMessage.value = 'Something went wrong. Please try again.';
        return;
      }
    }

    final bool saved = await commitDraft();
    if (isClosed) return;
    if (!saved) {
      // The account exists but the profile did not save. Stay here without
      // the email and password fields; "Finish setup" retries the save.
      isLoading.value = false;
      mode.value = OnboardingMode.completeProfile;
      return;
    }
    await _finish();
  }

  /// Writes the profile and consent. The data contract is unchanged:
  /// `users/{uid}` gets uid, email, displayName, phone, privacyConsentAt and
  /// privacyConsentVersion, and nothing else.
  Future<bool> commitDraft() async {
    final String uid = _uid;
    if (uid.isEmpty) {
      debugPrint('[OnboardingVM] commitDraft called with no signed-in user');
      return false;
    }

    if (!privacyConsentGiven.value || phoneError != null) {
      debugPrint(
        '[OnboardingVM] commitDraft refused: consent or phone validation missing',
      );
      return false;
    }

    try {
      final ResultDto<void> userResult = await FirestoreService.instance()
          .upsertUser(
            UserDto(
              uid: uid,
              email: _signedInEmail,
              displayName: name,
              phone: phone.isEmpty ? null : phone,
              privacyConsentAt: DateTime.now(),
              privacyConsentVersion: PrivacyNotice.version,
            ),
            profileSetupOnly: true,
          );

      if (!userResult.isSuccess) {
        debugPrint('[OnboardingVM] Commit failed: ${userResult.error}');
        showAppSnackbar(
          'Setup not saved',
          'Check your connection and try again.',
        );
        return false;
      }

      if (Get.isRegistered<FirebaseMessagingService>()) {
        await Get.find<FirebaseMessagingService>().refreshToken();
      }
      await AppModeService.instance().setOnboardingCompleted(true);
      return true;
    } catch (e) {
      debugPrint('[OnboardingVM] Commit failed: $e');
      showAppSnackbar(
        'Setup not saved',
        'Check your connection and try again.',
      );
      return false;
    }
  }

  Future<void> _finish() async {
    // Registering clears this phone's session preferences, so the invited
    // person's SOS answer is applied after the account and profile exist.
    // It goes through the "SOS on this phone" setting, which also syncs
    // users/{uid}.sosEnabled.
    final bool? sos = invited.value ? needsSos.value : null;
    if (sos != null) {
      await AppModeService.instance().setCaregiverMode(!sos);
      // Already answered here, so Circle does not ask again after the code.
      await AppModeService.instance().setAskedSosAfterInvite(true);
    }
    final String code = invited.value ? inviteCodeController.text.trim() : '';

    isLoading.value = false;
    Get.offAllNamed(AppRoutes.root);
    if (code.isNotEmpty) {
      // Who sent the invite is only known once signed in, so it is shown,
      // and accepted or declined, on the invite screen.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        Get.toNamed(
          AppRoutes.circleInvite,
          arguments: <String, String>{'code': code},
        );
      });
    }
    // After the route transition, so the leaving page does not flash back
    // to the intro.
    Future<void>.delayed(const Duration(seconds: 1), () {
      if (!isClosed) resetDraft();
    });
  }

  /// Clears every answer, including the password, and returns to the intro.
  void resetDraft() {
    nameController.clear();
    phoneController.clear();
    emailController.clear();
    passwordController.clear();
    inviteCodeController.clear();
    privacyConsentGiven.value = false;
    invited.value = false;
    needsSos.value = null;
    errorMessage.value = null;
    isLoading.value = false;
    mode.value = OnboardingMode.preSignup;
    screen.value = OnboardingScreen.intro;
  }

  /// Drops any unsaved answers. The view model is kept registered: an
  /// onboarding page may still be on the stack and use its controllers.
  static Future<void> discardDraft() async {
    if (Get.isRegistered<OnboardingViewModel>()) {
      Get.find<OnboardingViewModel>().resetDraft();
    }
  }

  String _mapAuthError(String code) => switch (code) {
    'email-already-in-use' =>
      'An account with this email already exists. Sign in instead.',
    'invalid-email' => 'Enter a valid email address.',
    'weak-password' =>
      'Password is too weak. Use at least ${PasswordRules.minLength} characters.',
    'network-request-failed' => 'Network error. Check your connection.',
    _ => 'Registration failed. Please try again.',
  };
}
