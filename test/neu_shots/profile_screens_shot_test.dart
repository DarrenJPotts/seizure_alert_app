// ignore_for_file: must_call_super
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:seizure_app/core/dtos/contact_dto.dart';
import 'package:seizure_app/core/dtos/medication_reminder_dto.dart';
import 'package:seizure_app/core/dtos/user_dto.dart';
import 'package:seizure_app/core/dtos/wearable_device_dto.dart';
import 'package:seizure_app/core/services/firebase_collections_service.dart';
import 'package:seizure_app/core/services/local_notifications_service.dart';
import 'package:seizure_app/core/services/network_status_service.dart';
import 'package:seizure_app/core/services/wearable_service.dart';
import 'package:seizure_app/features/reminders/reminders_view.dart';
import 'package:seizure_app/features/reminders/view_models/reminders_view_model.dart';
import 'package:seizure_app/features/safety_plan/safety_plan_view.dart';
import 'package:seizure_app/features/safety_plan/view_models/safety_plan_view_model.dart';
import 'package:seizure_app/features/safety_readiness/safety_readiness_view.dart';
import 'package:seizure_app/features/safety_readiness/view_models/safety_readiness_view_model.dart';
import 'package:seizure_app/features/safety_readiness/widgets/pairing_code_sheet.dart';

import '../support/fixtures.dart';
import '../support/neu_shot.dart';

class _Wearables extends Fake implements WearableService {}

class _Readiness extends SafetyReadinessViewModel {
  _Readiness()
    : super(
        FirestoreService(FakeFirebaseFirestore()),
        null,
        NetworkStatusService(),
        _Wearables(),
      );
  @override
  void onInit() {}
  @override
  void onClose() {}
}

class _Plan extends SafetyPlanViewModel {
  _Plan() : super(FirestoreService(FakeFirebaseFirestore()));
  @override
  bool get hasLoadedPlan => true;
  @override
  Future<void> load() async {
    loading.value = false;
    actionPlanController.text =
        'Stay with me and time it. Turn me on my side. Do not put anything '
        'in my mouth.';
    rescueMedicationController.text = 'Midazolam (buccal) 10 mg after 5 min';
    callEmergencyAfterMinutes.value = 5;
    nearbyAudibleAlert.value = true;
  }
}

class _Notifications extends LocalNotificationsService {
  @override
  Future<bool> exactRemindersAllowed() async => false;

  @override
  Future<void> replaceMedicationReminders({
    required List<MedicationReminderDto> previous,
    required List<MedicationReminderDto> current,
  }) async {}
}

Future<void> _reminders() async {
  final FakeFirebaseFirestore db = FakeFirebaseFirestore();
  await db
      .collection('users')
      .doc('sample')
      .set(
        UserDto(
          uid: 'sample',
          email: 'sample@example.com',
          medicationReminders: <MedicationReminderDto>[
            const MedicationReminderDto(
              id: 'a',
              name: 'Lamotrigine',
              dose: '100 mg',
              hour: 8,
              minute: 0,
            ),
            MedicationReminderDto(
              id: 'b',
              name: 'Take vitamins',
              kind: ReminderKind.supplement,
              repeat: ReminderRepeat.weekly,
              weekdays: const <int>[4],
              startDate: DateTime(2026, 10, 22),
              hour: 9,
              minute: 0,
              enabled: false,
            ),
          ],
        ).toMap(),
      );
  final RemindersViewModel vm = RemindersViewModel(
    FirestoreService(db),
    _Notifications(),
    currentUid: () => 'sample',
    clock: () => DateTime(2026, 10, 22, 10),
  );
  await vm.load();
  Get.put(vm);
}

void main() {
  setUp(() => Get.testMode = true);
  tearDown(Get.reset);

  for (final bool dark in <bool>[false, true]) {
    testWidgets('safety setup (dark=$dark)', (WidgetTester tester) async {
      final _Readiness vm =
          Get.put<SafetyReadinessViewModel>(_Readiness()) as _Readiness;
      vm.loading.value = false;
      vm.contacts.assignAll(<ContactDto>[Fixtures.contact(linkedUid: 'jane')]);
      vm.devices.assignAll(<WearableDeviceDto>[
        WearableDeviceDto(
          id: 'w1',
          userId: 'user-1',
          platform: 'garmin',
          name: 'Venu 3',
          pairedAt: DateTime(2026, 11, 1),
          lastSeenAt: DateTime.now(),
          batteryPercent: 72,
        ),
      ]);
      await neuShot(
        tester,
        'profile-safety-setup',
        dark: dark,
        size: const Size(390, 1200),
        const SafetyReadinessView(),
      );
    });

    testWidgets('safety plan (dark=$dark)', (WidgetTester tester) async {
      Get.put<SafetyPlanViewModel>(_Plan());
      await neuShot(
        tester,
        'profile-safety-plan',
        dark: dark,
        size: const Size(390, 1100),
        const SafetyPlanView(),
      );
    });

    testWidgets('reminders (dark=$dark)', (WidgetTester tester) async {
      await tester.runAsync(_reminders);
      await neuShot(
        tester,
        'profile-reminders',
        dark: dark,
        size: const Size(390, 1000),
        const RemindersView(),
      );
    });

    testWidgets('reminder editor (dark=$dark)', (WidgetTester tester) async {
      await tester.runAsync(_reminders);
      await neuShot(
        tester,
        'profile-reminder-editor',
        dark: dark,
        size: const Size(390, 1000),
        const RemindersView(),
        before: (WidgetTester tester) async {
          await tester.tap(find.byTooltip('Add reminder'));
          await tester.pumpAndSettle();
        },
      );
    });

    testWidgets('pairing code (dark=$dark)', (WidgetTester tester) async {
      await neuShot(
        tester,
        'profile-pairing-code',
        dark: dark,
        Scaffold(
          body: Builder(
            builder: (BuildContext context) => Center(
              child: TextButton(
                onPressed: () => showPairingCodeSheet(
                  context,
                  WearablePairingCode(
                    code: '482913',
                    expiresAt: DateTime(2026, 12, 1, 14, 30),
                  ),
                ),
                child: const Text('Open'),
              ),
            ),
          ),
        ),
        before: (WidgetTester tester) async {
          await tester.tap(find.text('Open'));
          await tester.pumpAndSettle();
        },
      );
    });
  }
}
