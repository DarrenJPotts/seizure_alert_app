import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:seizure_app/core/constants/dimensions.dart';
import 'package:seizure_app/core/enums/generic_screen_states.dart';
import 'package:seizure_app/core/routes/app_routes.dart';
import 'package:seizure_app/core/themes/app_palette.dart';
import 'package:seizure_app/features/login/view_models/login_view_model.dart';
import 'package:seizure_app/features/login/widgets/forgot_password_sheet.dart';
import 'package:seizure_app/features/login/widgets/neu_login_body.dart';
import 'package:seizure_app/features/onboarding/view_models/onboarding_view_model.dart';
import 'package:seizure_app/features/onboarding/widgets/onboarding_parts.dart';

/// Sign in for returning users.
class LoginView extends GetView<LoginViewModel> {
  const LoginView({super.key});

  @override
  Widget build(BuildContext context) {
    final bool canPop = Navigator.of(context).canPop();
    if (context.design.neumorphic) {
      return Scaffold(
        body: NeuLoginBody(
          controller: controller,
          canPop: canPop,
          onCreateAccount: () => _createAccount(canPop),
        ),
      );
    }
    return Scaffold(
      body: OnboardingPage(
        header: canPop
            ? Align(
                alignment: Alignment.centerLeft,
                child: IconButton(
                  onPressed: Get.back<void>,
                  tooltip: 'Back',
                  icon: const Icon(Icons.arrow_back),
                ),
              )
            : null,
        body: <Widget>[
          const OnboardingTitle(
            title: 'Welcome back',
            subtitle: 'Alerts on this phone resume as soon as you sign in.',
          ),
          const SizedBox(height: Dimensions.twentyEight),
          AutofillGroup(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                OnboardingTextField(
                  label: 'Email',
                  hint: 'you@example.com',
                  controller: controller.emailController,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  autofillHints: const <String>[AutofillHints.username],
                ),
                const SizedBox(height: Dimensions.twenty),
                OnboardingTextField(
                  label: 'Password',
                  controller: controller.passwordController,
                  password: true,
                  textInputAction: TextInputAction.done,
                  autofillHints: const <String>[AutofillHints.password],
                  onSubmitted: (_) => controller.login(),
                ),
              ],
            ),
          ),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: () => ForgotPasswordSheet.show(
                context,
                controller.emailController.text,
              ),
              child: const Text(
                'Forgot password?',
                style: TextStyle(decoration: TextDecoration.underline),
              ),
            ),
          ),
          Obx(() {
            final String? error = controller.errorMessage.value;
            if (error == null || error.isEmpty) return const SizedBox.shrink();
            return Semantics(
              liveRegion: true,
              child: Text(
                error,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.error,
                ),
              ),
            );
          }),
        ],
        footer: <Widget>[
          Obx(() {
            final bool loading =
                controller.screenState.value == GenericScreenStates.loading;
            return OnboardingPrimaryButton(
              label: 'Sign in',
              loading: loading,
              onPressed: controller.canSubmit.value ? controller.login : null,
            );
          }),
          const SizedBox(height: Dimensions.four),
          TextButton(
            onPressed: () => _createAccount(canPop),
            style: TextButton.styleFrom(foregroundColor: context.ink),
            child: const Text('New here? Create an account'),
          ),
        ],
      ),
    );
  }

  Future<void> _createAccount(bool cameFromIntro) async {
    if (cameFromIntro && Get.isRegistered<OnboardingViewModel>()) {
      Get.back<void>();
      Get.find<OnboardingViewModel>().startStandard();
      return;
    }
    await OnboardingViewModel.discardDraft();
    Get.offAllNamed(
      AppRoutes.onboarding,
      arguments: <String, Object>{
        'mode': OnboardingMode.preSignup,
        'screen': OnboardingScreen.name,
      },
    );
  }
}
