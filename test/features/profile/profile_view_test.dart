// ignore_for_file: must_call_super
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:seizure_app/core/constants/shared_pref_keys.dart';
import 'package:seizure_app/core/controllers/theme_controller/theme_controller.dart';
import 'package:seizure_app/core/dtos/cycle_tracking_dto.dart';
import 'package:seizure_app/core/enums/generic_screen_states.dart';
import 'package:seizure_app/core/services/app_mode_service.dart';
import 'package:seizure_app/core/services/firebase_collections_service.dart';
import 'package:seizure_app/core/themes/app_theme.dart';
import 'package:seizure_app/core/themes/app_design.dart';
import 'package:seizure_app/features/cycle/view_models/cycle_view_model.dart';
import 'package:seizure_app/features/home/view_models/finish_setup_view_model.dart';
import 'package:seizure_app/features/profile/view_models/profile_view_model.dart';
import 'package:seizure_app/features/profile/views/profile_view.dart';
import 'package:seizure_app/features/root/root_view.dart';

import '../../support/fixtures.dart';

class _Firestore extends Fake implements FirestoreService {}

class _Profile extends ProfileViewModel {
  _Profile() : super(_Firestore());
  @override
  void onInit() {}
  @override
  bool get emailVerified => false;
}

class _FinishSetup extends FinishSetupViewModel {
  @override
  void onInit() {}
  @override
  void onClose() {}
}

class _Cycle extends CycleViewModel {
  _Cycle() : super(_Firestore());
  @override
  void onInit() {}
  @override
  void onClose() {}
}

class _Root extends RootViewModel {
  @override
  void onInit() {}
}

void main() {
  setUp(() {
    Get.testMode = true;
    PackageInfo.setMockInitialValues(
      appName: 'Seizure Alert',
      packageName: 'test',
      version: '1.0',
      buildNumber: '1',
      buildSignature: '',
    );
  });
  tearDown(Get.reset);

  Future<void> setUpProfile({required bool sosOff}) async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      SharedPrefKeys.caregiverMode: sosOff,
    });
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    Get.put(ThemeController(prefs));
    Get.put(AppModeService(prefs));
    Get.put<RootViewModel>(_Root());
    Get.put<FinishSetupViewModel>(_FinishSetup());
    final _Cycle cycle = Get.put<CycleViewModel>(_Cycle()) as _Cycle;
    cycle.loading.value = false;
    cycle.data.value = const CycleTrackingDto();
    final ProfileViewModel vm = Get.put<ProfileViewModel>(_Profile());
    vm.user.value = Fixtures.user();
    vm.screenState.value = GenericScreenStates.loaded;
  }

  Future<void> pumpProfile(
    WidgetTester tester, {
    Future<void> Function()? signOut,
    double textScale = 1,
    bool dark = false,
    double height = 844,
  }) async {
    tester.view.physicalSize = Size(390, height);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      GetMaterialApp(
        theme: dark
            ? AppTheme.darkFor(AppDesignStyle.neumorphic)
            : AppTheme.lightFor(AppDesignStyle.neumorphic),
        home: MediaQuery(
          data: MediaQueryData(
            size: Size(390, height),
            textScaler: TextScaler.linear(textScale),
          ),
          child: Scaffold(body: ProfileView(signOut: signOut)),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> scrollTo(WidgetTester tester, String text) async {
    await tester.scrollUntilVisible(find.text(text), 200, maxScrolls: 60);
    await tester.ensureVisible(find.text(text));
    await tester.pumpAndSettle();
  }

  testWidgets('one screen: Emergency info, Safety, App and Account', (
    WidgetTester tester,
  ) async {
    await setUpProfile(sosOff: false);
    await pumpProfile(tester);

    expect(find.text('Darren Potts'), findsOneWidget);
    expect(find.text('+27821234567'), findsOneWidget);
    expect(find.text('Edit'), findsOneWidget);
    for (final String row in <String>[
      'EMERGENCY INFO',
      'Medical card',
      'Medications',
      'Seizure plan',
      'SAFETY',
      'Switch to Caregiver mode',
      'Safety setup',
      'Watch',
      'APP',
      'Appearance',
      'System',
      'Cycle tracking',
      'ACCOUNT',
      'Email',
      'Password',
      'Privacy',
      'Help & diagnostics',
      'Sign out',
      'Delete account',
    ]) {
      await scrollTo(tester, row);
      expect(find.text(row), findsOneWidget, reason: row);
    }
    // Permissions live in Safety setup only.
    expect(find.text('Notifications'), findsNothing);
    expect(find.text('Location'), findsNothing);
    expect(find.text('Email verification'), findsNothing);
    expect(find.text('Style'), findsNothing);
    expect(find.text('Dot matrix'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('with SOS off, own-health rows are hidden', (
    WidgetTester tester,
  ) async {
    await setUpProfile(sosOff: true);
    // Tall enough that the whole list is built.
    await pumpProfile(tester, height: 3000);

    expect(find.text('Sign out'), findsOneWidget);
    for (final String hidden in <String>[
      'EMERGENCY INFO',
      'Medical card',
      'Medications',
      'Seizure plan',
      'Watch',
      'Cycle tracking',
    ]) {
      expect(find.text(hidden), findsNothing, reason: hidden);
    }
    // What receiving alerts needs is still here.
    expect(find.text('Safety setup'), findsOneWidget);
    expect(find.text('Switch to Caregiver mode'), findsOneWidget);
    expect(find.text('Appearance'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('sign out lives in Profile and says what stops', (
    WidgetTester tester,
  ) async {
    await setUpProfile(sosOff: false);
    int signOuts = 0;
    await pumpProfile(tester, signOut: () async => signOuts++);

    await scrollTo(tester, 'Sign out');
    await tester.tap(find.text('Sign out'));
    await tester.pumpAndSettle();
    expect(find.text('Sign out?'), findsOneWidget);
    expect(
      find.text(
        'SOS and alerts from your Circle stop on this phone until you sign '
        'in again.',
      ),
      findsOneWidget,
    );
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(signOuts, 0);

    await tester.tap(find.text('Sign out'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sign out').last);
    await tester.pumpAndSettle();
    expect(signOuts, 1);
  });

  testWidgets('edit sheet has name and phone only', (
    WidgetTester tester,
  ) async {
    await setUpProfile(sosOff: false);
    await pumpProfile(tester);

    await tester.tap(find.text('Edit'));
    await tester.pumpAndSettle();
    expect(find.text('Edit profile'), findsOneWidget);
    expect(find.text('Name'), findsOneWidget);
    expect(find.text('Mobile number'), findsOneWidget);
    expect(find.text('Blood type'), findsNothing);
    expect(find.text('Medications'), findsNWidgets(1), reason: 'row only');
  });

  testWidgets('turning on cycle tracking asks for consent first', (
    WidgetTester tester,
  ) async {
    await setUpProfile(sosOff: false);
    await pumpProfile(tester);

    await scrollTo(tester, 'Cycle tracking');
    await tester.tap(find.text('Cycle tracking'));
    await tester.pumpAndSettle();
    expect(find.text('Enable cycle tracking?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(Get.find<CycleViewModel>().data.value.enabled, isFalse);
  });

  for (final bool dark in <bool>[false, true]) {
    testWidgets('fits at 200% text dark=$dark', (WidgetTester tester) async {
      await setUpProfile(sosOff: false);
      await pumpProfile(tester, textScale: 2, dark: dark);
      await scrollTo(tester, 'Delete account');
      expect(tester.takeException(), isNull);
    });
  }
}
