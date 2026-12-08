import 'package:seizure_app/features/onboarding/widgets/onboarding_phone_field.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:seizure_app/core/constants/dimensions.dart';
import 'package:seizure_app/core/themes/app_palette.dart';
import 'package:seizure_app/core/widgets/onboarding_progress.dart';
import 'package:seizure_app/features/onboarding/view_models/onboarding_view_model.dart';
import 'package:seizure_app/features/onboarding/widgets/neu_onboarding_step_your_name.dart';
import 'package:seizure_app/features/onboarding/widgets/onboarding_parts.dart';

/// Step 1 of 2: the name the Circle sees, with a live preview of the alert.
class OnboardingStepYourName extends StatelessWidget {
  const OnboardingStepYourName({super.key, required this.vm});

  final OnboardingViewModel vm;

  @override
  Widget build(BuildContext context) => context.design.neumorphic
      ? NeuOnboardingStepYourName(vm: vm)
      : OnboardingPage(
          header: Obx(
            () => OnboardingProgress(
              step: OnboardingScreen.name.step,
              total: OnboardingScreen.totalSteps,
              onBack: vm.canGoBack ? vm.back : null,
            ),
          ),
          body: <Widget>[
            const OnboardingTitle(
              title: 'What should your Circle call you?',
              subtitle: 'This is the name people see when you send an alert.',
            ),
            const SizedBox(height: Dimensions.twentyFour),
            OnboardingTextField(
              label: 'Your name',
              hint: 'e.g. Alex',
              controller: vm.nameController,
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.next,
              autofillHints: const <String>[AutofillHints.givenName],
              onSubmitted: (_) => vm.continueFromName(),
            ),
            const SizedBox(height: Dimensions.twentyFour),
            OnboardingPhoneField(vm: vm),
            const SizedBox(height: Dimensions.twentyFour),
            Obx(() => AlertPreview(name: vm.previewName)),
          ],
          footer: <Widget>[
            Obx(
              () => OnboardingPrimaryButton(
                label: 'Continue',
                onPressed: vm.canContinueFromName ? vm.continueFromName : null,
              ),
            ),
            const SizedBox(height: Dimensions.twelve),
            Text(
              'You can update these details later in Profile.',
              textAlign: TextAlign.center,
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: context.secondaryInk),
            ),
          ],
        );
}

/// What a caregiver's phone shows for an SOS, with this person's name. The
/// wording matches the push the server sends.
class AlertPreview extends StatelessWidget {
  const AlertPreview({super.key, required this.name});

  final String name;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    return ExcludeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            'WHAT YOUR CIRCLE WILL SEE',
            style: text.labelSmall?.copyWith(color: context.secondaryInk),
          ),
          const SizedBox(height: Dimensions.ten),
          Container(
            padding: const EdgeInsets.all(Dimensions.fourteen),
            decoration: BoxDecoration(
              color: context.cardSurface,
              border: context.designBorder,
              borderRadius: BorderRadius.circular(context.design.cardRadius),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Container(
                  width: Dimensions.thirtySix,
                  height: Dimensions.thirtySix,
                  decoration: BoxDecoration(
                    color: context.design.accent ?? context.heroSurface,
                    borderRadius: BorderRadius.circular(Dimensions.ten),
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
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: Text(
                              'Seizure Alert',
                              style: text.bodySmall?.copyWith(
                                color: context.secondaryInk,
                              ),
                            ),
                          ),
                          Text(
                            'now',
                            style: text.bodySmall?.copyWith(
                              color: context.secondaryInk,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: Dimensions.two),
                      Text(
                        'SOS Alert',
                        style: text.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        '$name has sent an emergency SOS. Check on them '
                        'immediately.',
                        style: text.bodySmall?.copyWith(
                          color: context.secondaryInk,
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
}
