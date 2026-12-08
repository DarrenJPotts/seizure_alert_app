import 'package:seizure_app/features/onboarding/widgets/neu_onboarding_step_account.dart';
import 'package:seizure_app/features/onboarding/widgets/neu_onboarding_step_invite.dart';
import 'package:seizure_app/core/widgets/neu/neu.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:seizure_app/core/helpers/password_rules.dart';
import 'package:seizure_app/core/themes/app_theme.dart';
import 'package:seizure_app/core/themes/app_design.dart';
import 'package:seizure_app/core/widgets/onboarding_progress.dart';
import 'package:seizure_app/features/onboarding/view_models/onboarding_view_model.dart';
import 'package:seizure_app/features/onboarding/widgets/onboarding_step_account.dart';
import 'package:seizure_app/features/onboarding/widgets/onboarding_step_invite.dart';
import 'package:seizure_app/features/onboarding/widgets/onboarding_step_your_name.dart';

import '../../support/pump.dart';

/// Onboarding runs *before* sign-up: intro, name (or invite), then account and
/// consent. The answers live on the view model until an account exists.
/// Emergency contact and permissions moved to Home's Finish setup card.
void main() {
  // The view model builds TextEditingControllers as fields, so the binding
  // has to exist before the constructor runs.
  TestWidgetsFlutterBinding.ensureInitialized();

  group('OnboardingScreen', () {
    test('has two steps after the intro', () {
      expect(OnboardingScreen.totalSteps, 2);
      expect(OnboardingScreen.intro.step, 0);
      expect(OnboardingScreen.name.step, 1);
      expect(OnboardingScreen.invite.step, 1, reason: 'the invited step 1');
      expect(OnboardingScreen.account.step, 2);
    });
  });

  group('OnboardingViewModel', () {
    late OnboardingViewModel vm;

    setUp(() => vm = OnboardingViewModel());
    tearDown(() => vm.onClose());

    test('starts on the intro', () {
      expect(vm.screen.value, OnboardingScreen.intro);
      expect(vm.canGoBack, isFalse);
    });

    test('Get started goes to the name step, back returns to the intro', () {
      vm.startStandard();
      expect(vm.screen.value, OnboardingScreen.name);
      expect(vm.invited.value, isFalse);
      expect(vm.back(), isTrue);
      expect(vm.screen.value, OnboardingScreen.intro);
    });

    test('gates the name step on a name being entered', () {
      vm.startStandard();
      expect(vm.canContinueFromName, isFalse);

      vm.nameController.text = '   ';
      expect(
        vm.canContinueFromName,
        isFalse,
        reason: 'whitespace is not a name',
      );
      vm.continueFromName();
      expect(vm.screen.value, OnboardingScreen.name);

      vm.nameController.text = 'Thandi';
      expect(vm.canContinueFromName, isTrue);
      vm.continueFromName();
      expect(vm.screen.value, OnboardingScreen.account);
    });

    test('back from the account step returns to the step that led there', () {
      vm.startStandard();
      vm.nameController.text = 'Thandi';
      vm.continueFromName();
      vm.back();
      expect(vm.screen.value, OnboardingScreen.name);

      vm.startInvited();
      vm.inviteCodeController.text = '012345';
      vm.nameController.text = 'Sam';
      vm.chooseNeedsSos(false);
      vm.continueFromInvite();
      expect(vm.screen.value, OnboardingScreen.account);
      vm.back();
      expect(vm.screen.value, OnboardingScreen.invite);
    });

    test('the live preview uses the name, or a placeholder', () {
      expect(vm.previewName, 'your name');
      vm.nameController.text = '  Thandi ';
      expect(vm.previewName, 'Thandi');
    });

    group('invite step', () {
      test('has no default answer to the SOS question', () {
        vm.startInvited();
        expect(vm.needsSos.value, isNull);
      });

      test('needs a code, a name and an SOS answer', () {
        vm.startInvited();
        expect(vm.canContinueFromInvite, isFalse);
        expect(vm.inviteMissing, <String>[
          'enter your invite code',
          'add your name',
          'answer the SOS question',
        ]);

        vm.inviteCodeController.text = '012345';
        vm.nameController.text = 'Sam';
        expect(vm.canContinueFromInvite, isFalse);
        expect(vm.inviteMissing, <String>['answer the SOS question']);

        vm.chooseNeedsSos(true);
        expect(vm.canContinueFromInvite, isTrue);
        expect(vm.inviteMissing, isEmpty);
      });

      test('Continue without a code drops the invite answers', () {
        vm.startInvited();
        vm.inviteCodeController.text = '012345';
        vm.chooseNeedsSos(false);
        vm.startStandard();
        expect(vm.invited.value, isFalse);
        expect(vm.needsSos.value, isNull);
        expect(vm.inviteCodeController.text, isEmpty);
      });
    });

    group('account step', () {
      test('needs consent, a valid email and an 8+ character password', () {
        expect(vm.canCreateAccount, isFalse);
        expect(vm.accountMissing, <String>[
          'agree to the privacy terms',
          'add your email',
          'use ${PasswordRules.minLength}+ characters',
        ]);

        vm.emailController.text = 'thandi@example.com';
        vm.passwordController.text = '1234567';
        vm.setPrivacyConsent(true);
        expect(vm.canCreateAccount, isFalse, reason: '7 characters');

        vm.passwordController.text = '12345678';
        expect(vm.canCreateAccount, isTrue);
      });

      test('a completed profile only needs consent', () {
        vm.setMode(OnboardingMode.completeProfile);
        expect(vm.finishLabel, 'Finish setup');
        expect(vm.canCreateAccount, isFalse);
        vm.setPrivacyConsent(true);
        expect(vm.canCreateAccount, isTrue);
      });

      test('labels the final button by mode', () {
        expect(vm.mode.value, OnboardingMode.preSignup);
        expect(vm.finishLabel, 'Create account');
      });

      test(
        'complete-profile mode starts on the name step with no way back',
        () {
          vm.setMode(OnboardingMode.completeProfile);
          expect(vm.screen.value, OnboardingScreen.name);
          expect(vm.canGoBack, isFalse, reason: 'they are already signed in');
        },
      );
    });

    group('privacy consent', () {
      test('starts unticked — consent must be a positive act', () {
        // A pre-ticked box is not consent under POPIA s27. If this ever
        // defaults true, the lawful basis for processing health information
        // disappears.
        expect(vm.privacyConsentGiven.value, isFalse);
      });

      test('can be withdrawn again before sign-up', () {
        vm.emailController.text = 'thandi@example.com';
        vm.passwordController.text = '12345678';
        vm.setPrivacyConsent(true);
        vm.setPrivacyConsent(false);
        expect(vm.canCreateAccount, isFalse);
      });
    });

    test(
      'phone is optional, validates in both paths and clears with the draft',
      () {
        vm.nameController.text = 'Alex';
        expect(vm.canContinueFromName, isTrue);
        vm.phoneController.text = '123';
        expect(vm.phoneError, isNotNull);
        expect(vm.canContinueFromName, isFalse);
        vm.inviteCodeController.text = '012345';
        vm.chooseNeedsSos(true);
        expect(vm.canContinueFromInvite, isFalse);
        vm.phoneController.text = '082 123 4567';
        expect(vm.phoneError, isNull);
        expect(vm.canContinueFromName, isTrue);
        expect(vm.canContinueFromInvite, isTrue);
        vm.continueFromName();
        vm.back();
        expect(vm.phone, '082 123 4567');
        vm.resetDraft();
        expect(vm.phoneController.text, isEmpty);
        expect(vm.phone, isEmpty);
      },
    );

    test('resetDraft clears every answer, including the password', () {
      vm.startInvited();
      vm.nameController.text = 'Sam';
      vm.emailController.text = 'sam@example.com';
      vm.passwordController.text = 'secret-password';
      vm.inviteCodeController.text = '012345';
      vm.chooseNeedsSos(false);
      vm.setPrivacyConsent(true);

      vm.resetDraft();

      expect(vm.screen.value, OnboardingScreen.intro);
      expect(vm.nameController.text, isEmpty);
      expect(vm.passwordController.text, isEmpty);
      expect(vm.inviteCodeController.text, isEmpty);
      expect(vm.needsSos.value, isNull);
      expect(vm.privacyConsentGiven.value, isFalse);
    });

    // Not covered here: `submit` and `commitDraft`. They go through
    // `FirebaseAuth.instance` and `FirestoreService`, which throw without an
    // initialised Firebase app. Verifying "no Firestore write before the
    // account exists" needs the emulator — see test/README.md.
  });

  group('screens', () {
    late OnboardingViewModel vm;

    setUp(() {
      Get.testMode = true;
      vm = OnboardingViewModel();
    });
    tearDown(() {
      vm.onClose();
      Get.reset();
    });

    Future<void> pumpScreen(
      WidgetTester tester,
      Widget child, {
      double textScale = 1,
    }) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        GetMaterialApp(
          theme: AppTheme.lightFor(AppDesignStyle.neumorphic),
          home: MediaQuery(
            data: MediaQueryData(
              size: const Size(390, 844),
              textScaler: TextScaler.linear(textScale),
              disableAnimations: true,
            ),
            child: Scaffold(body: child),
          ),
        ),
      );
      await tester.pump();
    }

    NeuPressable button(WidgetTester tester, String label) =>
        tester.widget<NeuPressable>(
          find.ancestor(
            of: find.text(label),
            matching: find.byType(NeuPressable),
          ),
        );

    testWidgets('name step disables Continue until a name is entered', (
      WidgetTester tester,
    ) async {
      vm.startStandard();
      await pumpScreen(tester, OnboardingStepYourName(vm: vm));

      expect(find.text('1 / 2'), findsOneWidget);
      expect(button(tester, 'Continue').onTap, isNull);
      expect(
        find.textContaining('your name has sent an emergency SOS'),
        findsOneWidget,
      );

      await tester.enterText(find.byType(TextField).first, 'Thandi');
      await tester.pump();

      expect(button(tester, 'Continue').onTap, isNotNull);
      expect(
        find.textContaining('Thandi has sent an emergency SOS'),
        findsOneWidget,
        reason: 'the preview follows the name',
      );

      await tester.tap(find.text('Continue'));
      expect(vm.screen.value, OnboardingScreen.account);
    });

    testWidgets('account step requires consent and an 8+ character password', (
      WidgetTester tester,
    ) async {
      vm.startStandard();
      vm.nameController.text = 'Thandi';
      vm.continueFromName();
      await pumpScreen(tester, OnboardingStepAccount(vm: vm));

      expect(find.text('2 / 2'), findsOneWidget);
      expect(button(tester, 'Create account').onTap, isNull);
      expect(
        find.text(
          'To continue: agree to the privacy terms, add your email and '
          'use 8+ characters.',
        ),
        findsOneWidget,
      );
      expect(find.text('Confirm password'), findsNothing);

      await tester.enterText(
        find.byType(TextField).at(0),
        'thandi@example.com',
      );
      await tester.enterText(find.byType(TextField).at(1), '1234567');
      await tester.pump();
      expect(find.text('1 more character'), findsOneWidget);
      expect(button(tester, 'Create account').onTap, isNull);

      await tester.enterText(find.byType(TextField).at(1), '12345678');
      await tester.pump();
      expect(find.textContaining('Long enough'), findsOneWidget);
      expect(
        button(tester, 'Create account').onTap,
        isNull,
        reason: 'consent is still missing',
      );
      expect(
        find.text('To continue: agree to the privacy terms.'),
        findsOneWidget,
      );

      await tester.ensureVisible(find.byType(NeuConsentCheckbox));
      await tester.pump();
      await tester.tap(find.byType(NeuConsentCheckbox));
      await tester.pump();
      expect(vm.privacyConsentGiven.value, isTrue);
      expect(button(tester, 'Create account').onTap, isNotNull);
    });

    testWidgets('password field shows and hides the password', (
      WidgetTester tester,
    ) async {
      vm.screen.value = OnboardingScreen.account;
      await pumpScreen(tester, OnboardingStepAccount(vm: vm));

      TextField password() =>
          tester.widget<TextField>(find.byType(TextField).at(1));
      expect(password().obscureText, isTrue);
      await tester.ensureVisible(find.byTooltip('Show password'));
      await tester.pump();
      await tester.tap(find.byTooltip('Show password'));
      await tester.pump();
      expect(password().obscureText, isFalse);
      expect(find.byTooltip('Hide password'), findsOneWidget);
    });

    testWidgets('invite step requires an answer to the SOS question', (
      WidgetTester tester,
    ) async {
      vm.startInvited();
      await pumpScreen(tester, OnboardingStepInvite(vm: vm));

      expect(find.text('Do you need SOS yourself?'), findsOneWidget);
      final Iterable<NeuSosChoiceOption> options = tester
          .widgetList<NeuSosChoiceOption>(find.byType(NeuSosChoiceOption));
      expect(options, hasLength(2));
      expect(
        options.where((NeuSosChoiceOption o) => o.selected),
        isEmpty,
        reason: 'no default answer',
      );

      await tester.enterText(find.byType(TextField).at(0), '012345');
      await tester.enterText(find.byType(TextField).at(1), 'Sam');
      await tester.pump();
      expect(button(tester, 'Continue').onTap, isNull);
      expect(
        find.text('To continue: answer the SOS question.'),
        findsOneWidget,
      );

      await tester.ensureVisible(
        find.text("No, I'm here to look out for them"),
      );
      await tester.pump();
      await tester.tap(find.text("No, I'm here to look out for them"));
      await tester.pump();
      expect(vm.needsSos.value, isFalse);
      expect(button(tester, 'Continue').onTap, isNotNull);

      await tester.tap(find.text('Yes, I may need help too'));
      await tester.pump();
      expect(vm.needsSos.value, isTrue);
    });

    for (final Widget Function(OnboardingViewModel) screen
        in <Widget Function(OnboardingViewModel)>[
          (OnboardingViewModel vm) => OnboardingStepYourName(vm: vm),
          (OnboardingViewModel vm) => OnboardingStepInvite(vm: vm),
          (OnboardingViewModel vm) => OnboardingStepAccount(vm: vm),
        ]) {
      testWidgets('fits at 200% text without overflow', (
        WidgetTester tester,
      ) async {
        await pumpScreen(tester, screen(vm), textScale: 2);
        expect(tester.takeException(), isNull);
      });
    }
  });

  group('OnboardingProgress', () {
    testWidgets('fills one segment on step 1 and shows 1 / 2', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        wrap(const OnboardingProgress(step: 1, total: 2)),
      );

      expect(find.text('1 / 2'), findsOneWidget);
      expect(_filledSegments(tester), 1);
    });

    testWidgets('fills both by the account step', (WidgetTester tester) async {
      await tester.pumpWidget(
        wrap(const OnboardingProgress(step: 2, total: 2)),
      );

      expect(find.text('2 / 2'), findsOneWidget);
      expect(_filledSegments(tester), 2);
    });

    testWidgets('exposes the step position to a screen reader', (
      WidgetTester tester,
    ) async {
      // The bar is purely visual; without this the progress is invisible to
      // anyone using a screen reader.
      final SemanticsHandle handle = tester.ensureSemantics();

      await tester.pumpWidget(
        wrap(OnboardingProgress(step: 1, total: 2, onBack: () {})),
      );

      expect(find.bySemanticsLabel('Setup progress'), findsOneWidget);
      expect(find.byTooltip('Back'), findsOneWidget);
      handle.dispose();
    });
  });
}

/// Segments painted in full ink rather than the faint unfilled ink.
int _filledSegments(WidgetTester tester) {
  final Color ink = Theme.of(
    tester.element(find.byType(OnboardingProgress)),
  ).colorScheme.onSurface;
  return tester
      .widgetList<AnimatedContainer>(
        find.descendant(
          of: find.byType(OnboardingProgress),
          matching: find.byType(AnimatedContainer),
        ),
      )
      .where(
        (AnimatedContainer c) => (c.decoration as BoxDecoration?)?.color == ink,
      )
      .length;
}
