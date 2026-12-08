import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:seizure_app/features/onboarding/view_models/onboarding_view_model.dart';
import 'package:seizure_app/features/onboarding/widgets/onboarding_intro.dart';
import 'package:seizure_app/features/onboarding/widgets/onboarding_step_account.dart';
import 'package:seizure_app/features/onboarding/widgets/onboarding_step_invite.dart';
import 'package:seizure_app/features/onboarding/widgets/onboarding_step_your_name.dart';

/// Intro, then two steps: name (or invite) and account. Emergency contacts
/// and permissions come later, from Home's Finish setup card.
class OnboardingView extends GetView<OnboardingViewModel> {
  const OnboardingView({super.key});

  @override
  Widget build(BuildContext context) => Obx(() {
    final OnboardingScreen screen = controller.screen.value;
    return PopScope(
      // System back steps back through the flow before leaving it.
      canPop: !controller.canGoBack,
      onPopInvokedWithResult: (bool didPop, Object? _) {
        if (!didPop) controller.back();
      },
      child: Scaffold(
        body: AnimatedSwitcher(
          duration: MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : const Duration(milliseconds: 250),
          switchInCurve: Curves.easeOut,
          switchOutCurve: Curves.easeIn,
          child: KeyedSubtree(
            key: ValueKey<OnboardingScreen>(screen),
            child: switch (screen) {
              OnboardingScreen.intro => OnboardingIntro(vm: controller),
              OnboardingScreen.name => OnboardingStepYourName(vm: controller),
              OnboardingScreen.invite => OnboardingStepInvite(vm: controller),
              OnboardingScreen.account => OnboardingStepAccount(vm: controller),
            },
          ),
        ),
      ),
    );
  });
}
