import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:seizure_app/core/constants/dimensions.dart';
import 'package:seizure_app/core/themes/app_palette.dart';
import 'package:seizure_app/core/widgets/onboarding_progress.dart';
import 'package:seizure_app/features/onboarding/view_models/onboarding_view_model.dart';
import 'package:seizure_app/features/onboarding/widgets/neu_onboarding_step_invite.dart';
import 'package:seizure_app/features/onboarding/widgets/onboarding_parts.dart';

/// Step 1 of 2 for someone with an invite code: the code, their name, and
/// whether they need SOS themselves.
///
/// Who sent the invite can only be looked up once signed in, so this screen
/// does not name them. After the account is created the invite screen shows
/// the sender, and the person accepts or declines there.
class OnboardingStepInvite extends StatelessWidget {
  const OnboardingStepInvite({super.key, required this.vm});

  final OnboardingViewModel vm;

  static const List<({String tag, String text})> _gets =
      <({String tag, String text})>[
        (tag: 'SOS', text: 'Their SOS alert, with their location'),
        (tag: 'HU', text: 'Their Heads Up check-ins'),
        (tag: 'CARD', text: 'Their medical details, during an alert'),
      ];

  @override
  Widget build(BuildContext context) {
    if (context.design.neumorphic) {
      return NeuOnboardingStepInvite(vm: vm, gets: _gets);
    }
    final TextTheme text = Theme.of(context).textTheme;
    return OnboardingPage(
      header: OnboardingProgress(
        step: OnboardingScreen.invite.step,
        total: OnboardingScreen.totalSteps,
        onBack: vm.back,
      ),
      body: <Widget>[
        Container(
          padding: const EdgeInsets.all(Dimensions.eighteen),
          decoration: BoxDecoration(
            color: context.heroSurface,
            borderRadius: BorderRadius.circular(context.design.cardRadius),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Semantics(
                header: true,
                child: Text(
                  "Join someone's Circle",
                  style: text.titleLarge?.copyWith(
                    color: context.heroInk,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(height: Dimensions.eight),
              Text(
                'Enter the code they sent you. Once your account is set up '
                "you'll see who invited you, and choose to accept.",
                style: text.bodyMedium?.copyWith(
                  color: context.heroInk,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: Dimensions.fourteen),
              Text(
                'If you accept, you get:',
                style: text.bodyMedium?.copyWith(color: context.heroInk),
              ),
              const SizedBox(height: Dimensions.ten),
              for (final item in _gets) ...<Widget>[
                Row(
                  children: <Widget>[
                    OnboardingTag(text: item.tag, color: context.heroInk),
                    const SizedBox(width: Dimensions.twelve),
                    Expanded(
                      child: Text(
                        item.text,
                        style: text.bodyMedium?.copyWith(
                          color: context.heroInk,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: Dimensions.eight),
              ],
            ],
          ),
        ),
        const SizedBox(height: Dimensions.twentyFour),
        OnboardingTextField(
          label: 'Invite code',
          hint: '00000000',
          controller: vm.inviteCodeController,
          textCapitalization: TextCapitalization.characters,
          textInputAction: TextInputAction.next,
          autofillHints: const <String>[AutofillHints.oneTimeCode],
          // Same rule as the invite screen in the app.
          inputFormatters: <TextInputFormatter>[
            FilteringTextInputFormatter.allow(RegExp('[0-9A-Fa-f]')),
            LengthLimitingTextInputFormatter(32),
          ],
        ),
        const SizedBox(height: Dimensions.twenty),
        OnboardingTextField(
          label: 'Your name',
          hint: 'e.g. Sam',
          controller: vm.nameController,
          textCapitalization: TextCapitalization.words,
          textInputAction: TextInputAction.done,
          autofillHints: const <String>[AutofillHints.givenName],
          helper: 'They see this when you respond to an alert.',
        ),
        const SizedBox(height: Dimensions.twentyFour),
        Semantics(
          header: true,
          child: Text(
            'Do you need SOS yourself?',
            style: text.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
        ),
        const SizedBox(height: Dimensions.ten),
        Obx(
          () => Column(
            children: <Widget>[
              SosChoiceOption(
                title: "No, I'm here to look out for them",
                detail:
                    'No SOS button or Daily log on this phone. You can turn '
                    'SOS on later.',
                selected: vm.needsSos.value == false,
                onTap: () => vm.chooseNeedsSos(false),
              ),
              const SizedBox(height: Dimensions.ten),
              SosChoiceOption(
                title: 'Yes, I may need help too',
                detail: 'You also get the SOS button and your own Circle.',
                selected: vm.needsSos.value == true,
                onTap: () => vm.chooseNeedsSos(true),
              ),
            ],
          ),
        ),
        const SizedBox(height: Dimensions.eight),
        Text(
          'You can change this later in Profile.',
          style: text.bodySmall?.copyWith(color: context.secondaryInk),
        ),
      ],
      footer: <Widget>[
        Obx(
          () => OnboardingPrimaryButton(
            label: 'Continue',
            onPressed: vm.canContinueFromInvite ? vm.continueFromInvite : null,
          ),
        ),
        Obx(() => OnboardingMissingHint(missing: vm.inviteMissing)),
        const SizedBox(height: Dimensions.four),
        TextButton(
          onPressed: vm.startStandard,
          child: const Text('Continue without a code'),
        ),
      ],
    );
  }
}

/// One answer to "Do you need SOS yourself?". Neither is selected at first.
class SosChoiceOption extends StatelessWidget {
  const SosChoiceOption({
    super.key,
    required this.title,
    required this.detail,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final String detail;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final Color fg = selected ? scheme.onPrimary : context.ink;
    final Duration duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 150);
    return Semantics(
      inMutuallyExclusiveGroup: true,
      checked: selected,
      button: true,
      label: '$title. $detail',
      excludeSemantics: true,
      onTap: onTap,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(context.design.cardRadius),
          onTap: () {
            HapticFeedback.selectionClick();
            onTap();
          },
          child: AnimatedContainer(
            duration: duration,
            curve: Curves.easeInOut,
            constraints: const BoxConstraints(minHeight: 72),
            padding: const EdgeInsets.symmetric(
              horizontal: Dimensions.fourteen,
              vertical: Dimensions.twelve,
            ),
            decoration: BoxDecoration(
              color: selected ? scheme.primary : Colors.transparent,
              border: Border.all(
                color: selected ? scheme.primary : scheme.outline,
                width: 1.5,
              ),
              borderRadius: BorderRadius.circular(context.design.cardRadius),
            ),
            child: Row(
              children: <Widget>[
                Icon(
                  selected
                      ? Icons.radio_button_checked
                      : Icons.radio_button_unchecked,
                  color: fg,
                ),
                const SizedBox(width: Dimensions.twelve),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        title,
                        style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                          color: fg,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: Dimensions.two),
                      Text(
                        detail,
                        style: Theme.of(
                          context,
                        ).textTheme.bodySmall?.copyWith(color: fg),
                      ),
                    ],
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
