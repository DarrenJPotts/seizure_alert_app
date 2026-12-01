import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:seizure_app/core/controllers/firebase_auth_controller/firebase_auth_controller.dart';
import 'package:seizure_app/features/login/view_models/login_view_model.dart';
import 'package:seizure_app/features/login/views/login_view.dart';
import 'package:seizure_app/features/login/widgets/neu_login_body.dart';
import 'package:seizure_app/features/onboarding/view_models/onboarding_view_model.dart';
import 'package:seizure_app/features/onboarding/widgets/onboarding_intro.dart';
import 'package:seizure_app/features/onboarding/widgets/onboarding_step_account.dart';
import 'package:seizure_app/features/onboarding/widgets/onboarding_step_invite.dart';
import 'package:seizure_app/features/onboarding/widgets/onboarding_step_your_name.dart';

import '../support/neu_shot.dart';

class _Auth extends Fake implements FirebaseAuthController {}

/// A phone's status bar, so the screens sit where the boards put them
/// (board top padding = status bar + the screen's own space).
Widget _phone(Widget screen, {double textScale = 1}) => Builder(
  builder: (BuildContext context) => MediaQuery(
    data: MediaQuery.of(context).copyWith(
      padding: const EdgeInsets.only(top: 44),
      viewPadding: const EdgeInsets.only(top: 44),
      textScaler: TextScaler.linear(textScale),
    ),
    child: Scaffold(body: screen),
  ),
);

void main() {
  late OnboardingViewModel vm;

  setUp(() {
    Get.testMode = true;
    vm = OnboardingViewModel();
  });
  tearDown(() {
    vm.onClose();
    Get.reset();
  });

  Future<void> tapText(WidgetTester tester, String text) async {
    await tester.ensureVisible(find.text(text));
    await tester.pump();
    await tester.tap(find.text(text));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
  }

  for (final bool dark in <bool>[false, true]) {
    group('dark=$dark', () {
      testWidgets('intro', (WidgetTester tester) async {
        await neuShot(
          tester,
          'onboarding-intro',
          dark: dark,
          _phone(OnboardingIntro(vm: vm)),
        );
        expect(tester.takeException(), isNull);
      });

      testWidgets('intro, whole page', (WidgetTester tester) async {
        await neuShot(
          tester,
          'onboarding-intro-full',
          dark: dark,
          size: const Size(390, 1000),
          _phone(OnboardingIntro(vm: vm)),
        );
      });

      testWidgets('name, empty', (WidgetTester tester) async {
        vm.startStandard();
        await neuShot(
          tester,
          'onboarding-name-empty',
          dark: dark,
          _phone(OnboardingStepYourName(vm: vm)),
        );
      });

      testWidgets('name, filled', (WidgetTester tester) async {
        vm.startStandard();
        vm.nameController.text = 'Alex';
        await neuShot(
          tester,
          'onboarding-name',
          dark: dark,
          _phone(OnboardingStepYourName(vm: vm)),
        );
      });

      testWidgets('account, empty', (WidgetTester tester) async {
        vm.startStandard();
        vm.nameController.text = 'Alex';
        vm.continueFromName();
        await neuShot(
          tester,
          'onboarding-account-empty',
          dark: dark,
          _phone(OnboardingStepAccount(vm: vm)),
        );
      });

      testWidgets('account, ready', (WidgetTester tester) async {
        vm.startStandard();
        vm.nameController.text = 'Alex';
        vm.continueFromName();
        vm.emailController.text = 'alex@example.com';
        vm.passwordController.text = 'correct-horse';
        vm.setPrivacyConsent(true);
        await neuShot(
          tester,
          'onboarding-account-ready',
          dark: dark,
          _phone(OnboardingStepAccount(vm: vm)),
        );
      });

      testWidgets('account, privacy notice sheet', (WidgetTester tester) async {
        vm.startStandard();
        vm.nameController.text = 'Alex';
        vm.continueFromName();
        await neuShot(
          tester,
          'onboarding-account-privacy-sheet',
          dark: dark,
          _phone(OnboardingStepAccount(vm: vm)),
          before: (WidgetTester tester) =>
              tapText(tester, 'Read the full privacy notice'),
        );
      });

      testWidgets('invite, empty', (WidgetTester tester) async {
        vm.startInvited();
        await neuShot(
          tester,
          'onboarding-invite-empty',
          dark: dark,
          _phone(OnboardingStepInvite(vm: vm)),
        );
      });

      testWidgets('invite, answered', (WidgetTester tester) async {
        vm.startInvited();
        vm.inviteCodeController.text = 'AB12CD34';
        vm.nameController.text = 'Sam';
        vm.chooseNeedsSos(false);
        await neuShot(
          tester,
          'onboarding-invite',
          dark: dark,
          size: const Size(390, 1200),
          _phone(OnboardingStepInvite(vm: vm)),
        );
      });

      testWidgets('sign in, empty', (WidgetTester tester) async {
        final LoginViewModel login = Get.put(LoginViewModel(_Auth()));
        await neuShot(
          tester,
          'login-sign-in-empty',
          dark: dark,
          _phone(
            NeuLoginBody(
              controller: login,
              canPop: true,
              onCreateAccount: () {},
            ),
          ),
        );
      });

      testWidgets('sign in, filled', (WidgetTester tester) async {
        final LoginViewModel login = Get.put(LoginViewModel(_Auth()));
        login.emailController.text = 'thandi@example.com';
        login.passwordController.text = 'anything';
        await neuShot(
          tester,
          'login-sign-in',
          dark: dark,
          _phone(const LoginView()),
        );
      });

      testWidgets('sign in, forgot password sheet', (
        WidgetTester tester,
      ) async {
        Get.put(LoginViewModel(_Auth()));
        await neuShot(
          tester,
          'login-forgot-password-sheet',
          dark: dark,
          _phone(const LoginView()),
          before: (WidgetTester tester) => tapText(tester, 'Forgot password?'),
        );
      });
    });
  }

  group('200% text', () {
    testWidgets('intro', (WidgetTester tester) async {
      await neuShot(
        tester,
        'onboarding-intro-200',
        _phone(OnboardingIntro(vm: vm), textScale: 2),
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('name', (WidgetTester tester) async {
      vm.startStandard();
      await neuShot(
        tester,
        'onboarding-name-200',
        _phone(OnboardingStepYourName(vm: vm), textScale: 2),
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('account', (WidgetTester tester) async {
      vm.screen.value = OnboardingScreen.account;
      await neuShot(
        tester,
        'onboarding-account-200',
        _phone(OnboardingStepAccount(vm: vm), textScale: 2),
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('invite', (WidgetTester tester) async {
      vm.startInvited();
      await neuShot(
        tester,
        'onboarding-invite-200',
        _phone(OnboardingStepInvite(vm: vm), textScale: 2),
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('sign in', (WidgetTester tester) async {
      final LoginViewModel login = Get.put(LoginViewModel(_Auth()));
      await neuShot(
        tester,
        'login-sign-in-200',
        _phone(
          NeuLoginBody(controller: login, canPop: true, onCreateAccount: () {}),
          textScale: 2,
        ),
      );
      expect(tester.takeException(), isNull);
    });
  });
}
