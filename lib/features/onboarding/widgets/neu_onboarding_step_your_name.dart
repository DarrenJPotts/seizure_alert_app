import 'package:seizure_app/features/onboarding/widgets/onboarding_phone_field.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:seizure_app/core/constants/dimensions.dart';
import 'package:seizure_app/core/themes/app_palette.dart';
import 'package:seizure_app/core/widgets/neu/neu.dart';
import 'package:seizure_app/features/onboarding/view_models/onboarding_view_model.dart';
import 'package:seizure_app/features/onboarding/widgets/neu_onboarding_parts.dart';

/// Step 1 of 2 in the Neumorphic style (board `NeuName`): the name the
/// Circle sees, with a live preview of the alert.
class NeuOnboardingStepYourName extends StatelessWidget {
  const NeuOnboardingStepYourName({super.key, required this.vm});

  final OnboardingViewModel vm;

  @override
  Widget build(BuildContext context) => NeuOnboardingPage(
    body: <Widget>[
      Obx(
        () => NeuOnboardingProgress(
          step: OnboardingScreen.name.step,
          total: OnboardingScreen.totalSteps,
          onBack: vm.canGoBack ? vm.back : null,
        ),
      ),
      const NeuOnboardingTitle(
        title: 'What should your Circle call you?',
        subtitle: 'This is the name people see when you send an alert.',
      ),
      NeuTextField(
        label: 'Your name',
        hint: 'e.g. Alex',
        controller: vm.nameController,
        textCapitalization: TextCapitalization.words,
        textInputAction: TextInputAction.next,
        autofillHints: const <String>[AutofillHints.givenName],
        fontSize: 20,
        fontWeight: FontWeight.w600,
        inkWhenFilled: true,
        onSubmitted: (_) => vm.continueFromName(),
      ),
      OnboardingPhoneField(vm: vm),
      Obx(() => NeuAlertPreview(name: vm.previewName)),
    ],
    footer: <Widget>[
      Obx(
        () => NeuOnboardingButton(
          label: 'Continue',
          onPressed: vm.canContinueFromName ? vm.continueFromName : null,
        ),
      ),
      Text(
        'You can update these details later in Profile.',
        textAlign: TextAlign.center,
        style: neuText(context, 13, color: context.neuMuted, height: 1.4),
      ),
    ],
  );
}

/// What a caregiver's phone shows for an SOS, with this person's name, on a
/// raised card. The wording matches the push the server sends.
class NeuAlertPreview extends StatelessWidget {
  const NeuAlertPreview({super.key, required this.name});

  final String name;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: Dimensions.twelve,
      children: <Widget>[
        Text(
          'WHAT YOUR CIRCLE WILL SEE',
          style: neuText(
            context,
            12,
            weight: FontWeight.w700,
            color: context.neuFaint,
            letterSpacing: 1.2,
          ),
        ),
        NeuCard(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: context.neuSos,
                  borderRadius: BorderRadius.circular(Dimensions.twelve),
                ),
                child: Icon(
                  Icons.emergency,
                  size: Dimensions.eighteen,
                  color: context.design.onAccent,
                ),
              ),
              const SizedBox(width: Dimensions.twelve),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: Dimensions.two,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: Text(
                            'Seizure Alert',
                            style: neuText(
                              context,
                              12,
                              weight: FontWeight.w600,
                              color: context.neuMuted,
                            ),
                          ),
                        ),
                        const SizedBox(width: Dimensions.eight),
                        Text(
                          'now',
                          style: neuText(
                            context,
                            12,
                            weight: FontWeight.w600,
                            color: context.neuMuted,
                          ),
                        ),
                      ],
                    ),
                    Text(
                      'SOS Alert',
                      style: neuText(context, 15, weight: FontWeight.w700),
                    ),
                    Text(
                      '$name has sent an emergency SOS. Check on them '
                      'immediately.',
                      style: neuText(
                        context,
                        14,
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
      ],
    ),
  );
}
