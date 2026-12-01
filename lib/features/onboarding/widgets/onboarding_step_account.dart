import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:seizure_app/core/constants/dimensions.dart';
import 'package:seizure_app/core/constants/privacy_notice.dart';
import 'package:seizure_app/core/themes/app_palette.dart';
import 'package:seizure_app/core/widgets/onboarding_progress.dart';
import 'package:seizure_app/core/widgets/privacy_notice_sheet.dart';
import 'package:seizure_app/features/onboarding/view_models/onboarding_view_model.dart';
import 'package:seizure_app/features/onboarding/widgets/neu_onboarding_step_account.dart';
import 'package:seizure_app/features/onboarding/widgets/onboarding_parts.dart';

/// Step 2 of 2: privacy summary and explicit consent, then email and
/// password. One "Create account". In complete-profile mode (signed in, but
/// the profile never saved) only the consent and "Finish setup" remain.
class OnboardingStepAccount extends StatelessWidget {
  const OnboardingStepAccount({super.key, required this.vm});

  final OnboardingViewModel vm;

  @override
  Widget build(BuildContext context) => context.design.neumorphic
      ? NeuOnboardingStepAccount(vm: vm)
      : OnboardingPage(
          header: OnboardingProgress(
            step: OnboardingScreen.account.step,
            total: OnboardingScreen.totalSteps,
            onBack: vm.back,
          ),
          body: <Widget>[
            const OnboardingTitle(
              title: 'Save your setup',
              subtitle: 'First, how your health information is handled.',
            ),
            const SizedBox(height: Dimensions.twenty),
            _ConsentCard(vm: vm),
            Obx(() {
              if (vm.isCompletingProfile) return const SizedBox.shrink();
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  const SizedBox(height: Dimensions.twentyFour),
                  OnboardingTextField(
                    label: 'Email',
                    hint: 'you@example.com',
                    controller: vm.emailController,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.next,
                    autofillHints: const <String>[AutofillHints.email],
                  ),
                  const SizedBox(height: Dimensions.twenty),
                  OnboardingTextField(
                    label: 'Password',
                    controller: vm.passwordController,
                    password: true,
                    textInputAction: TextInputAction.done,
                    autofillHints: const <String>[AutofillHints.newPassword],
                    helper: vm.passwordHint,
                    onSubmitted: (_) => vm.submit(),
                  ),
                ],
              );
            }),
            Obx(() {
              final String? error = vm.errorMessage.value;
              if (error == null) return const SizedBox.shrink();
              return Padding(
                padding: const EdgeInsets.only(top: Dimensions.sixteen),
                child: Semantics(
                  liveRegion: true,
                  child: Text(
                    error,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ),
              );
            }),
          ],
          footer: <Widget>[
            Obx(
              () => OnboardingPrimaryButton(
                label: vm.finishLabel,
                loading: vm.isLoading.value,
                onPressed: vm.canCreateAccount ? vm.submit : null,
              ),
            ),
            Obx(
              () => vm.isLoading.value
                  ? const SizedBox.shrink()
                  : OnboardingMissingHint(missing: vm.accountMissing),
            ),
          ],
        );
}

class _ConsentCard extends StatelessWidget {
  const _ConsentCard({required this.vm});

  final OnboardingViewModel vm;

  static const List<String> _points = <String>[
    'Only the contacts you add can see your details, and only when you '
        'send an alert.',
    'Your location is captured when you alert, never continuously.',
    'You can delete your account and everything in it at any time.',
  ];

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(Dimensions.sixteen),
      decoration: BoxDecoration(
        color: context.cardSurface,
        border: context.designBorder,
        borderRadius: BorderRadius.circular(context.design.cardRadius),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          for (final String point in _points) ...<Widget>[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                ExcludeSemantics(
                  child: Text(
                    '·',
                    style: text.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: Dimensions.ten),
                Expanded(
                  child: Text(
                    point,
                    style: text.bodyMedium?.copyWith(height: 1.4),
                  ),
                ),
              ],
            ),
            const SizedBox(height: Dimensions.eight),
          ],
          Divider(
            height: Dimensions.twenty,
            color: context.ink.withValues(alpha: 0.12),
          ),
          Obx(
            () => ConsentCheckbox(
              value: vm.privacyConsentGiven.value,
              onChanged: vm.setPrivacyConsent,
            ),
          ),
          const SizedBox(height: Dimensions.four),
          TextButton(
            onPressed: () => PrivacyNoticeSheet.show(
              context,
              agreed: vm.privacyConsentGiven.value,
              onAgree: () => vm.setPrivacyConsent(true),
            ),
            style: TextButton.styleFrom(
              padding: EdgeInsets.zero,
              alignment: Alignment.centerLeft,
            ),
            child: const Text(
              'Read the full privacy notice',
              style: TextStyle(decoration: TextDecoration.underline),
            ),
          ),
        ],
      ),
    );
  }
}

/// The consent tick box. Unticked until the person ticks it. The wording is
/// [PrivacyNotice.consentSummary], which goes with [PrivacyNotice.version].
class ConsentCheckbox extends StatelessWidget {
  const ConsentCheckbox({
    super.key,
    required this.value,
    required this.onChanged,
  });

  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    return Semantics(
      checked: value,
      label: PrivacyNotice.consentSummary,
      onTap: () => onChanged(!value),
      excludeSemantics: true,
      child: InkWell(
        onTap: () {
          HapticFeedback.selectionClick();
          onChanged(!value);
        },
        borderRadius: BorderRadius.circular(Dimensions.eight),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: Dimensions.fortyEight),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: Dimensions.six),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                AnimatedContainer(
                  duration: MediaQuery.disableAnimationsOf(context)
                      ? Duration.zero
                      : const Duration(milliseconds: 150),
                  curve: Curves.easeInOut,
                  width: Dimensions.twentyFour,
                  height: Dimensions.twentyFour,
                  decoration: BoxDecoration(
                    color: value ? scheme.primary : Colors.transparent,
                    border: value
                        ? null
                        : Border.all(color: scheme.outline, width: 1.5),
                    borderRadius: BorderRadius.circular(Dimensions.six),
                  ),
                  child: value
                      ? Icon(
                          Icons.check,
                          size: Dimensions.eighteen,
                          color: scheme.onPrimary,
                        )
                      : null,
                ),
                const SizedBox(width: Dimensions.fourteen),
                Expanded(
                  child: Text(
                    PrivacyNotice.consentSummary,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w500,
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
}
