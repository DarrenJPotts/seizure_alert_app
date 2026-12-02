import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seizure_app/core/themes/app_design.dart';
import 'package:seizure_app/core/themes/app_theme.dart';
import 'package:seizure_app/features/onboarding/view_models/onboarding_view_model.dart';
import 'package:seizure_app/features/onboarding/widgets/onboarding_intro.dart';

void main() {
  for (final style in AppDesignStyle.values) {
    for (final scale in [1.0, 2.0]) {
      testWidgets('intro lays out and starts onboarding: $style at $scale', (
        tester,
      ) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final vm = OnboardingViewModel();
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightFor(style),
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: TextScaler.linear(scale)),
              child: child!,
            ),
            home: Scaffold(body: OnboardingIntro(vm: vm)),
          ),
        );
        await tester.pump(const Duration(milliseconds: 300));
        expect(tester.takeException(), isNull);
        final start = find.text('Get started');
        await tester.ensureVisible(start);
        await tester.pump(const Duration(milliseconds: 300));
        await tester.tap(start);
        expect(vm.screen.value, OnboardingScreen.name);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
        vm.onClose();
      });
    }
  }
}
