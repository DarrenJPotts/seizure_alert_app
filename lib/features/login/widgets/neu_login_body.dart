import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:seizure_app/core/constants/dimensions.dart';
import 'package:seizure_app/core/enums/generic_screen_states.dart';
import 'package:seizure_app/core/widgets/neu/neu.dart';
import 'package:seizure_app/features/login/view_models/login_view_model.dart';
import 'package:seizure_app/features/login/widgets/forgot_password_sheet.dart';
import 'package:seizure_app/features/onboarding/widgets/neu_onboarding_parts.dart';

/// Sign in in the Neumorphic style (board `NeuSignIn`): round back button,
/// inset fields with "Forgot password?" beside the password label, and the
/// two raised pills at the bottom.
class NeuLoginBody extends StatelessWidget {
  const NeuLoginBody({
    super.key,
    required this.controller,
    required this.canPop,
    required this.onCreateAccount,
  });

  final LoginViewModel controller;
  final bool canPop;
  final VoidCallback onCreateAccount;

  @override
  Widget build(BuildContext context) => NeuOnboardingPage(
    gap: Dimensions.twenty,
    footerGap: Dimensions.sixteen,
    body: <Widget>[
      if (canPop)
        Align(
          alignment: Alignment.centerLeft,
          child: NeuBackButton(onPressed: Get.back<void>),
        ),
      const NeuOnboardingTitle(
        title: 'Welcome back',
        subtitle: 'Alerts on this phone resume as soon as you sign in.',
        gap: Dimensions.six,
        lineHeight: 1.2,
      ),
      AutofillGroup(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: Dimensions.twenty,
          children: <Widget>[
            NeuTextField(
              label: 'Email',
              hint: 'you@example.com',
              controller: controller.emailController,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              autofillHints: const <String>[AutofillHints.username],
            ),
            NeuTextField(
              label: 'Password',
              controller: controller.passwordController,
              password: true,
              fontSize: 17,
              textInputAction: TextInputAction.done,
              autofillHints: const <String>[AutofillHints.password],
              onSubmitted: (_) => controller.login(),
              labelTrailing: NeuTextLink(
                label: 'Forgot password?',
                onPressed: () => ForgotPasswordSheet.show(
                  context,
                  controller.emailController.text,
                ),
              ),
            ),
          ],
        ),
      ),
      Obx(() {
        final String? error = controller.errorMessage.value;
        if (error == null || error.isEmpty) return const SizedBox.shrink();
        return Semantics(
          liveRegion: true,
          child: Text(
            error,
            style: neuText(
              context,
              14,
              weight: FontWeight.w600,
              color: context.neuDanger,
              height: 1.45,
            ),
          ),
        );
      }),
    ],
    footer: <Widget>[
      Obx(() {
        final bool loading =
            controller.screenState.value == GenericScreenStates.loading;
        return NeuOnboardingButton(
          label: 'Sign in',
          loading: loading,
          onPressed: controller.canSubmit.value ? controller.login : null,
        );
      }),
      NeuOnboardingButton(
        label: 'New here? Create an account',
        secondary: true,
        onPressed: onCreateAccount,
      ),
    ],
  );
}
