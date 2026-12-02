import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seizure_app/core/themes/app_design.dart';
import 'package:seizure_app/core/themes/app_theme.dart';
import 'package:seizure_app/features/onboarding/widgets/neu_onboarding_parts.dart';
import 'package:seizure_app/features/onboarding/widgets/onboarding_parts.dart';

void main() {
  for (final inset in [0.0, 24.0, 48.0]) {
    for (final style in AppDesignStyle.values) {
      testWidgets('onboarding footer clears native bar $inset $style', (
        tester,
      ) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1;
        tester.view.padding = FakeViewPadding(bottom: inset);
        tester.view.viewPadding = FakeViewPadding(bottom: inset);
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.view.resetPadding);
        addTearDown(tester.view.resetViewPadding);
        addTearDown(tester.view.resetViewInsets);
        final footer = ElevatedButton(
          onPressed: () {},
          child: const Text('Continue'),
        );
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightFor(style),
            home: Scaffold(
              body: style == AppDesignStyle.neumorphic
                  ? NeuOnboardingPage(
                      body: const [Text('Your details'), TextField()],
                      footer: [footer],
                    )
                  : OnboardingPage(
                      body: const [Text('Your details'), TextField()],
                      footer: [footer],
                    ),
            ),
          ),
        );
        final button = find.byType(ElevatedButton);
        expect(
          tester.getRect(button).bottom,
          lessThanOrEqualTo(844 - inset - 24),
        );
        tester.view.viewInsets = const FakeViewPadding(bottom: 300);
        tester.view.padding = FakeViewPadding.zero;
        await tester.pump();
        await tester.ensureVisible(button);
        await tester.pumpAndSettle();
        expect(tester.getRect(button).bottom, lessThanOrEqualTo(544));
        expect(tester.takeException(), isNull);
      });
    }
  }
}
