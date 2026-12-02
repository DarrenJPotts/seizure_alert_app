// ignore_for_file: must_call_super
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:seizure_app/core/constants/shared_pref_keys.dart';
import 'package:seizure_app/core/controllers/theme_controller/theme_controller.dart';
import 'package:seizure_app/core/dtos/cycle_tracking_dto.dart';
import 'package:seizure_app/core/dtos/medication_reminder_dto.dart';
import 'package:seizure_app/core/dtos/user_dto.dart';
import 'package:seizure_app/core/enums/generic_screen_states.dart';
import 'package:seizure_app/core/services/app_mode_service.dart';
import 'package:seizure_app/core/services/firebase_collections_service.dart';
import 'package:seizure_app/core/themes/app_design.dart';
import 'package:seizure_app/features/cycle/view_models/cycle_view_model.dart';
import 'package:seizure_app/features/home/view_models/finish_setup_view_model.dart';
import 'package:seizure_app/features/profile/view_models/profile_view_model.dart';
import 'package:seizure_app/features/profile/views/profile_view.dart';
import 'package:seizure_app/features/root/root_view.dart';

import '../support/fixtures.dart';
import '../support/neu_shot.dart';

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

UserDto _user() {
  final UserDto base = Fixtures.user();
  return UserDto.fromMap(<String, dynamic>{
    ...base.toMap(),
    'callEmergencyAfterMinutes': 5,
    'rescueMedication': 'Midazolam (buccal) 10 mg',
    'seizureActionPlan':
        'Stay with me and time it. Turn me on my side. Do not put anything '
        'in my mouth.',
    'medicationReminders': <Map<String, dynamic>>[
      MedicationReminderDto(
        id: 'a',
        name: 'Lamotrigine',
        dose: '100 mg',
        hour: 8,
        minute: 0,
      ).toMap(),
      MedicationReminderDto(
        id: 'b',
        name: 'Levetiracetam',
        dose: '500 mg',
        hour: 20,
        minute: 0,
      ).toMap(),
    ],
  });
}

Future<void> _setUp({required bool sosOff}) async {
  SharedPreferences.setMockInitialValues(<String, Object>{
    SharedPrefKeys.caregiverMode: sosOff,
    SharedPrefKeys.designStyle: AppDesignStyle.neumorphic.name,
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
  vm.user.value = _user();
  vm.screenState.value = GenericScreenStates.loaded;
}

Widget _scaled(double scale, Widget child) => Builder(
  builder: (BuildContext context) => MediaQuery(
    data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
    child: child,
  ),
);

Future<void> _tapText(WidgetTester tester, String text) async {
  await tester.scrollUntilVisible(
    find.text(text),
    200,
    scrollable: find.byType(Scrollable).first,
    maxScrolls: 60,
  );
  await tester.ensureVisible(find.text(text));
  await tester.pumpAndSettle();
  await tester.tap(find.text(text));
  await tester.pumpAndSettle();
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

  for (final bool dark in <bool>[false, true]) {
    testWidgets('profile top (dark=$dark)', (WidgetTester tester) async {
      await _setUp(sosOff: false);
      await neuShot(
        tester,
        'profile-top',
        dark: dark,
        const Scaffold(body: SafeArea(child: ProfileView())),
      );
    });

    testWidgets('profile full (dark=$dark)', (WidgetTester tester) async {
      await _setUp(sosOff: false);
      await neuShot(
        tester,
        'profile-full',
        dark: dark,
        size: const Size(390, 1900),
        const Scaffold(body: SafeArea(child: ProfileView())),
      );
    });

    testWidgets('profile with SOS off (dark=$dark)', (tester) async {
      await _setUp(sosOff: true);
      await neuShot(
        tester,
        'profile-sos-off',
        dark: dark,
        size: const Size(390, 1500),
        const Scaffold(body: SafeArea(child: ProfileView())),
      );
    });

    for (final (String name, String row) in <(String, String)>[
      ('edit', 'Edit'),
      ('medical-card', 'Medical card'),
      ('medications', 'Medications'),
      ('sos-off', 'Switch to Caregiver mode'),
      ('email', 'Email'),
      ('password', 'Password'),
      ('sign-out', 'Sign out'),
      ('delete', 'Delete account'),
    ]) {
      testWidgets('profile sheet $name (dark=$dark)', (tester) async {
        await _setUp(sosOff: false);
        await neuShot(
          tester,
          'profile-sheet-$name',
          dark: dark,
          const Scaffold(body: SafeArea(child: ProfileView())),
          before: (WidgetTester tester) => _tapText(tester, row),
        );
      });
    }
  }

  testWidgets('profile at 200% text fits', (WidgetTester tester) async {
    await _setUp(sosOff: false);
    await neuShot(
      tester,
      'profile-200',
      size: const Size(390, 4000),
      _scaled(2, const Scaffold(body: SafeArea(child: ProfileView()))),
    );
    expect(tester.takeException(), isNull);
  });
}
