import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:seizure_app/core/controllers/firebase_auth_controller/firebase_auth_controller.dart';
import 'package:seizure_app/core/themes/app_theme.dart';
import 'package:seizure_app/core/widgets/buttons/button_styles/primary_button_style.dart';
import 'package:seizure_app/features/login/view_models/login_view_model.dart';
import 'package:seizure_app/features/login/views/login_view.dart';

class _Auth extends Fake implements FirebaseAuthController {}

void main() {
  setUp(() => Get.testMode = true);
  tearDown(Get.reset);

  for (final bool dark in <bool>[false, true]) {
    testWidgets('Sign in is enabled by a valid email and a password, '
        'and readable (dark=$dark)', (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      Get.put(LoginViewModel(_Auth()));

      await tester.pumpWidget(
        GetMaterialApp(
          theme: dark ? AppTheme.darkTheme : AppTheme.lightTheme,
          home: const LoginView(),
        ),
      );
      await tester.pump();

      expect(find.text('Welcome back'), findsOneWidget);
      expect(find.text('Forgot password?'), findsOneWidget);
      ElevatedButton signIn() => tester.widget<ElevatedButton>(
        find.ancestor(
          of: find.text('Sign in'),
          matching: find.byType(ElevatedButton),
        ),
      );
      expect(signIn().onPressed, isNull);

      await tester.enterText(
        find.widgetWithText(TextField, 'Email'),
        'thandi@example.com',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Password'),
        'anything',
      );
      await tester.pump();
      expect(signIn().onPressed, isNotNull);

      final ColorScheme scheme = Theme.of(
        tester.element(find.text('Sign in')),
      ).colorScheme;
      final RichText label = tester.widget<RichText>(
        find.descendant(
          of: find.text('Sign in'),
          matching: find.byType(RichText),
        ),
      );
      expect(label.text.style?.color, scheme.onPrimary);
      expect(scheme.onPrimary, isNot(scheme.primary));
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('the shared primary button style uses the primary pair', (
    WidgetTester tester,
  ) async {
    // It used ThemeData.primaryColor with paper text: near-black on
    // near-black in dark mode, the unreadable Login button.
    late PrimaryButtonStyle style;
    late ColorScheme scheme;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkTheme,
        home: Builder(
          builder: (BuildContext context) {
            style = PrimaryButtonStyle(context: context);
            scheme = Theme.of(context).colorScheme;
            return const SizedBox.shrink();
          },
        ),
      ),
    );
    expect(style.buttonColor, scheme.primary);
    expect(style.textColor, scheme.onPrimary);
  });
}
