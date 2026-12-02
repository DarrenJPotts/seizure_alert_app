import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:seizure_app/core/themes/app_design.dart';
import 'package:seizure_app/features/onboarding/view_models/onboarding_view_model.dart';
import 'package:seizure_app/features/onboarding/widgets/neu_onboarding_parts.dart';
import 'package:seizure_app/features/onboarding/widgets/onboarding_parts.dart';

class OnboardingPhoneField extends StatelessWidget {
  const OnboardingPhoneField({super.key, required this.vm});

  final OnboardingViewModel vm;

  @override
  Widget build(BuildContext context) => Obx(() {
    final helper =
        vm.phoneError ?? 'Optional. Use a South African phone number.';
    if (context.design.neumorphic) {
      return NeuTextField(
        label: 'Phone number (optional)',
        hint: 'e.g. 082 123 4567',
        controller: vm.phoneController,
        keyboardType: TextInputType.phone,
        textInputAction: TextInputAction.done,
        autofillHints: const [AutofillHints.telephoneNumber],
        helper: helper,
      );
    }
    return OnboardingTextField(
      label: 'Phone number (optional)',
      hint: 'e.g. 082 123 4567',
      controller: vm.phoneController,
      keyboardType: TextInputType.phone,
      textInputAction: TextInputAction.done,
      autofillHints: const [AutofillHints.telephoneNumber],
      helper: helper,
    );
  });
}
