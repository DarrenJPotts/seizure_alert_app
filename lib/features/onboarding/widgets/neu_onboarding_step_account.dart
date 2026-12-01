import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:seizure_app/core/constants/dimensions.dart';
import 'package:seizure_app/core/constants/privacy_notice.dart';
import 'package:seizure_app/core/widgets/neu/neu.dart';
import 'package:seizure_app/features/onboarding/view_models/onboarding_view_model.dart';
import 'package:seizure_app/features/onboarding/widgets/neu_onboarding_parts.dart';
import 'package:seizure_app/features/onboarding/widgets/neu_privacy_notice_sheet.dart';

/// Step 2 of 2 in the Neumorphic style (board `NeuAccount`): privacy summary
/// and explicit consent on a raised card, then email and password. In
/// complete-profile mode only the consent and "Finish setup" remain.
class NeuOnboardingStepAccount extends StatelessWidget {
  const NeuOnboardingStepAccount({super.key, required this.vm});

  final OnboardingViewModel vm;

  @override
  Widget build(BuildContext context) => NeuOnboardingPage(
    gap: Dimensions.eighteen,
    footerGap: Dimensions.ten,
    body: <Widget>[
      NeuOnboardingProgress(
        step: OnboardingScreen.account.step,
        total: OnboardingScreen.totalSteps,
        onBack: vm.back,
      ),
      const NeuOnboardingTitle(
        title: 'Save your setup',
        subtitle: 'First, how your health information is handled.',
        size: 28,
        gap: Dimensions.six,
      ),
      _NeuConsentCard(vm: vm),
      Obx(() {
        if (vm.isCompletingProfile) return const SizedBox.shrink();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: Dimensions.eighteen,
          children: <Widget>[
            NeuTextField(
              label: 'Email',
              hint: 'you@example.com',
              controller: vm.emailController,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              autofillHints: const <String>[AutofillHints.email],
            ),
            NeuTextField(
              label: 'Password',
              controller: vm.passwordController,
              password: true,
              fontSize: 17,
              textInputAction: TextInputAction.done,
              autofillHints: const <String>[AutofillHints.newPassword],
              helper: vm.passwordHint,
              helperStrong: vm.passwordValid,
              onSubmitted: (_) => vm.submit(),
            ),
          ],
        );
      }),
      Obx(() {
        final String? error = vm.errorMessage.value;
        if (error == null) return const SizedBox.shrink();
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
      Obx(
        () => NeuOnboardingButton(
          label: vm.finishLabel,
          loading: vm.isLoading.value,
          onPressed: vm.canCreateAccount ? vm.submit : null,
        ),
      ),
      Obx(
        () => vm.isLoading.value
            ? const SizedBox.shrink()
            : NeuMissingHint(missing: vm.accountMissing),
      ),
    ],
  );
}

class _NeuConsentCard extends StatelessWidget {
  const _NeuConsentCard({required this.vm});

  final OnboardingViewModel vm;

  static const List<String> _points = <String>[
    'Only the contacts you add can see your details, and only when you '
        'send an alert.',
    'Your location is captured when you alert, never continuously.',
    'You can delete your account and everything in it at any time.',
  ];

  @override
  Widget build(BuildContext context) {
    final TextStyle body = neuText(context, 14, height: 1.45);
    return NeuCard(
      padding: const EdgeInsets.fromLTRB(
        Dimensions.sixteen,
        Dimensions.twenty,
        Dimensions.sixteen,
        Dimensions.fourteen,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: Dimensions.twelve,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: Dimensions.two),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: Dimensions.eight,
              children: <Widget>[
                for (final String point in _points)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Padding(
                        // Centres the dot on the first line of text.
                        padding: EdgeInsets.only(
                          top: MediaQuery.textScalerOf(context).scale(7.7),
                        ),
                        child: Container(
                          width: Dimensions.six,
                          height: Dimensions.six,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: context.neuFg,
                          ),
                        ),
                      ),
                      const SizedBox(width: Dimensions.ten),
                      Expanded(child: Text(point, style: body)),
                    ],
                  ),
              ],
            ),
          ),
          Obx(
            () => NeuConsentCheckbox(
              value: vm.privacyConsentGiven.value,
              onChanged: vm.setPrivacyConsent,
            ),
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: NeuTextLink(
              label: 'Read the full privacy notice',
              onPressed: () => NeuPrivacyNoticeSheet.show(
                context,
                agreed: vm.privacyConsentGiven.value,
                onAgree: () => vm.setPrivacyConsent(true),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The consent tick box: an inset square and the consent wording.
/// Unticked until the person ticks it. The wording is
/// [PrivacyNotice.consentSummary], which goes with [PrivacyNotice.version].
class NeuConsentCheckbox extends StatelessWidget {
  const NeuConsentCheckbox({
    super.key,
    required this.value,
    required this.onChanged,
  });

  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => Semantics(
    checked: value,
    label: PrivacyNotice.consentSummary,
    onTap: () => onChanged(!value),
    excludeSemantics: true,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        HapticFeedback.selectionClick();
        onChanged(!value);
      },
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: Dimensions.fortyEight),
        child: Padding(
          padding: const EdgeInsets.all(Dimensions.two),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              NeuConsentTick(value: value),
              const SizedBox(width: Dimensions.twelve),
              Expanded(
                child: Text(
                  PrivacyNotice.consentSummary,
                  style: neuText(
                    context,
                    14,
                    weight: FontWeight.w600,
                    height: 1.45,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
