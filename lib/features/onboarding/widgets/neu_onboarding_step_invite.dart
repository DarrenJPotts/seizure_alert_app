import 'package:seizure_app/core/widgets/invite_otp_field.dart';
import 'package:seizure_app/features/onboarding/widgets/onboarding_phone_field.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:seizure_app/core/constants/dimensions.dart';
import 'package:seizure_app/core/widgets/neu/neu.dart';
import 'package:seizure_app/core/widgets/neu_well.dart';
import 'package:seizure_app/features/onboarding/view_models/onboarding_view_model.dart';
import 'package:seizure_app/features/onboarding/widgets/neu_onboarding_parts.dart';

/// Step 1 of 2 for someone with an invite code, in the Neumorphic style
/// (board `NeuInvite`): what joining means on a raised card, the code and
/// their name, and the required "Do you need SOS yourself?" question.
///
/// Who sent the invite can only be looked up once signed in, so unlike the
/// board this screen does not name them.
class NeuOnboardingStepInvite extends StatelessWidget {
  const NeuOnboardingStepInvite({
    super.key,
    required this.vm,
    required this.gets,
  });

  final OnboardingViewModel vm;
  final List<({String tag, String text})> gets;

  @override
  Widget build(BuildContext context) => NeuOnboardingPage(
    gap: Dimensions.twentyTwo,
    footerGap: Dimensions.ten,
    body: <Widget>[
      NeuOnboardingProgress(
        step: OnboardingScreen.invite.step,
        total: OnboardingScreen.totalSteps,
        onBack: vm.back,
      ),
      _NeuInviteCard(gets: gets),
      InviteOtpField(controller: vm.inviteCodeController),
      NeuTextField(
        label: 'Your name',
        hint: 'e.g. Sam',
        controller: vm.nameController,
        textCapitalization: TextCapitalization.words,
        textInputAction: TextInputAction.done,
        autofillHints: const <String>[AutofillHints.givenName],
        fontSize: 20,
        fontWeight: FontWeight.w600,
        inkWhenFilled: true,
        helper: 'They see this when you respond to an alert.',
      ),
      OnboardingPhoneField(vm: vm),
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: Dimensions.fourteen,
        children: <Widget>[
          Semantics(
            header: true,
            child: Text(
              'Do you need SOS yourself?',
              style: neuText(context, 18, weight: FontWeight.w700),
            ),
          ),
          Obx(
            () => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: Dimensions.fourteen,
              children: <Widget>[
                NeuSosChoiceOption(
                  title: "No, I'm here to look out for them",
                  detail:
                      'No SOS button or Daily log on this phone. You can '
                      'turn SOS on later.',
                  selected: vm.needsSos.value == false,
                  onTap: () => vm.chooseNeedsSos(false),
                ),
                NeuSosChoiceOption(
                  title: 'Yes, I may need help too',
                  detail: 'You also get the SOS button and your own Circle.',
                  selected: vm.needsSos.value == true,
                  onTap: () => vm.chooseNeedsSos(true),
                ),
              ],
            ),
          ),
          Text(
            'You can change this later in Profile.',
            style: neuText(context, 13, color: context.neuMuted),
          ),
        ],
      ),
    ],
    footer: <Widget>[
      Obx(
        () => NeuOnboardingButton(
          label: 'Continue',
          onPressed: vm.canContinueFromInvite ? vm.continueFromInvite : null,
        ),
      ),
      Obx(() => NeuMissingHint(missing: vm.inviteMissing)),
      NeuTextLink(
        label: 'Continue without a code',
        weight: FontWeight.w600,
        center: true,
        onPressed: vm.startStandard,
      ),
    ],
  );
}

class _NeuInviteCard extends StatelessWidget {
  const _NeuInviteCard({required this.gets});

  final List<({String tag, String text})> gets;

  @override
  Widget build(BuildContext context) => NeuCard(
    padding: const EdgeInsets.all(Dimensions.twenty),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: Dimensions.fourteen,
      children: <Widget>[
        Builder(
          builder: (BuildContext context) {
            // At large text sizes the title needs the card's full width;
            // beside the icon, "someone's" broke mid-word at 200%.
            final bool stack = MediaQuery.textScalerOf(context).scale(1) > 1.3;
            final Widget icon = ExcludeSemantics(
              child: SizedBox.square(
                dimension: 68,
                child: NeuWell(
                  circle: true,
                  depth: Dimensions.four,
                  child: Center(
                    child: Container(
                      width: 50,
                      height: 50,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: context.neuBg,
                        boxShadow: context.neuRaise(5, 10),
                      ),
                      child: Icon(
                        Icons.group_outlined,
                        size: Dimensions.twentyTwo,
                        color: context.neuFg,
                      ),
                    ),
                  ),
                ),
              ),
            );
            final Widget title = Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: Dimensions.two,
              children: <Widget>[
                Text(
                  'INVITE',
                  style: neuText(
                    context,
                    12,
                    weight: FontWeight.w700,
                    color: context.neuFaint,
                    letterSpacing: 1.2,
                  ),
                ),
                Semantics(
                  header: true,
                  child: Text(
                    "Join someone's Circle",
                    style: neuText(
                      context,
                      24,
                      weight: FontWeight.w700,
                      letterSpacing: -0.24,
                      height: 1.15,
                    ),
                  ),
                ),
              ],
            );
            return stack
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: Dimensions.twelve,
                    children: <Widget>[icon, title],
                  )
                : Row(
                    children: <Widget>[
                      icon,
                      const SizedBox(width: Dimensions.fourteen),
                      Expanded(child: title),
                    ],
                  );
          },
        ),
        Text(
          'Enter the code they sent you. Once your account is set up '
          "you'll see who invited you, and choose to accept. If you "
          'accept, you get:',
          style: neuText(context, 14, color: context.neuMuted, height: 1.45),
        ),
        for (final item in gets)
          MergeSemantics(
            child: Row(
              children: <Widget>[
                ExcludeSemantics(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minWidth: 50),
                    child: NeuInset(
                      radius: Dimensions.circular,
                      depth: Dimensions.two,
                      padding: const EdgeInsets.symmetric(
                        horizontal: Dimensions.eight,
                        vertical: 5,
                      ),
                      child: Text(
                        item.tag,
                        textAlign: TextAlign.center,
                        textScaler: MediaQuery.textScalerOf(
                          context,
                        ).clamp(maxScaleFactor: 1.4),
                        style: neuText(
                          context,
                          10,
                          weight: FontWeight.w700,
                          letterSpacing: 0.6,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: Dimensions.twelve),
                Expanded(
                  child: Text(
                    item.text,
                    style: neuText(
                      context,
                      14,
                      weight: FontWeight.w600,
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    ),
  );
}

/// One answer to "Do you need SOS yourself?": raised until chosen, then
/// pressed in with a filled radio dot. Neither is chosen at first.
class NeuSosChoiceOption extends StatelessWidget {
  const NeuSosChoiceOption({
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
  Widget build(BuildContext context) => Semantics(
    inMutuallyExclusiveGroup: true,
    checked: selected,
    button: true,
    label: '$title. $detail',
    excludeSemantics: true,
    onTap: onTap,
    child: NeuPressable(
      radius: Dimensions.sixteen,
      minHeight: 76,
      selected: selected,
      padding: const EdgeInsets.symmetric(
        horizontal: Dimensions.sixteen,
        vertical: Dimensions.fourteen,
      ),
      onTap: onTap,
      child: Row(
        children: <Widget>[
          SizedBox.square(
            dimension: Dimensions.twentyFour,
            child: NeuWell(
              circle: true,
              depth: Dimensions.two,
              child: Center(
                child: AnimatedOpacity(
                  opacity: selected ? 1 : 0,
                  duration: MediaQuery.disableAnimationsOf(context)
                      ? Duration.zero
                      : const Duration(milliseconds: 150),
                  child: Container(
                    width: Dimensions.ten,
                    height: Dimensions.ten,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: context.neuFg,
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: Dimensions.fourteen),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              spacing: Dimensions.three,
              children: <Widget>[
                Text(
                  title,
                  style: neuText(context, 16, weight: FontWeight.w700),
                ),
                Text(
                  detail,
                  style: neuText(
                    context,
                    13,
                    color: context.neuMuted,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}
