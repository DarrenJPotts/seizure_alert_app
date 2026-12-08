// ignore_for_file: must_call_super
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:seizure_app/core/constants/shared_pref_keys.dart';
import 'package:seizure_app/core/dtos/contact_dto.dart';
import 'package:seizure_app/core/dtos/medication_reminder_dto.dart';
import 'package:seizure_app/core/dtos/seizure_log_dto.dart';
import 'package:seizure_app/core/dtos/watched_person_dto.dart';
import 'package:seizure_app/core/enums/generic_screen_states.dart';
import 'package:seizure_app/core/services/alert_drill_service.dart';
import 'package:seizure_app/core/services/app_mode_service.dart';
import 'package:seizure_app/core/services/caregiver_service.dart';
import 'package:seizure_app/core/services/circle_invite_service.dart';
import 'package:seizure_app/core/services/firebase_collections_service.dart';
import 'package:seizure_app/core/services/firebase_messaging_service.dart';
import 'package:seizure_app/core/themes/app_design.dart';
import 'package:seizure_app/core/themes/app_theme.dart';
import 'package:seizure_app/features/caregiver/view_models/caregiver_view_model.dart';
import 'package:seizure_app/features/contacts/view_models/contacts_view_model.dart';
import 'package:seizure_app/features/home/home_view.dart';
import 'package:seizure_app/features/home/models/setup_item.dart';
import 'package:seizure_app/features/home/view_models/finish_setup_view_model.dart';
import 'package:seizure_app/features/home/view_models/home_view_model.dart';
import 'package:seizure_app/features/home/widgets/finish_setup_sheets.dart';
import 'package:seizure_app/features/reminders/view_models/reminders_view_model.dart';

import '../support/fixtures.dart';
import '../support/neu_shot.dart';

class _Firestore extends Fake implements FirestoreService {}

class _Invites extends Fake implements CircleInviteService {}

class _Drills extends Fake implements AlertDrillService {}

class _CaregiverService extends Fake implements CaregiverService {}

class _Home extends HomeViewModel {
  _Home() : super(_Firestore());
  @override
  void onInit() {}
  @override
  void onClose() {}
}

class _Contacts extends ContactsViewModel {
  _Contacts() : super(_Firestore(), _Invites(), _Drills());
  @override
  void onInit() {}
}

class _Caregiver extends CaregiverViewModel {
  _Caregiver() : super(_CaregiverService());
  @override
  void onInit() {}
}

class _FinishSetup extends FinishSetupViewModel {
  bool cardFilled = false;
  @override
  bool get medicalCardFilled => cardFilled;
  @override
  void onInit() {}
  @override
  void onClose() {}
}

class _Reminders extends RemindersViewModel {
  _Reminders() : super(_Firestore(), null);
  @override
  void onInit() {}
}

ContactDto _contact({String name = 'Naledi', String? linkedUid}) => ContactDto(
  id: name,
  userId: 'user',
  name: name,
  phone: '+27821234567',
  linkedUid: linkedUid,
  createdAt: DateTime(2026),
);

WatchedPersonDto _person({WatchedPersonStatus status = WatchedPersonStatus.monitoring}) =>
    WatchedPersonDto(
      ownerId: 'thandi',
      ownerName: 'Thandi Mokoena',
      ownerPhone: '+27821234567',
      contactId: 'c1',
      status: status,
      activeAlertId: status == WatchedPersonStatus.sos ? 'alert-1' : null,
      lastAlertAt: status == WatchedPersonStatus.sos
          ? DateTime.now().subtract(const Duration(minutes: 2))
          : null,
    );

/// Registers the fakes Home reads. Returns the setup view model.
Future<_FinishSetup> _setUp({
  required bool sosOff,
  bool allSet = false,
  List<ContactDto> contacts = const <ContactDto>[],
  WatchedPersonStatus personStatus = WatchedPersonStatus.monitoring,
}) async {
  SharedPreferences.setMockInitialValues(<String, Object>{
    SharedPrefKeys.caregiverMode: sosOff,
  });
  Get.put(AppModeService(await SharedPreferences.getInstance()));

  final _Home home = Get.put<HomeViewModel>(_Home()) as _Home;
  home.user.value = Fixtures.user().copyWith(displayName: 'Alex Morgan');
  final DateTime now = DateTime.now();
  home.seizureLogs.assignAll(<SeizureLogDto>[
    Fixtures.seizureLog(
      id: 'a',
      occurredAt: DateTime(now.year, now.month, now.day - 12, 9),
    ),
    Fixtures.seizureLog(
      id: 'b',
      occurredAt: DateTime(now.year, now.month, now.day - 19, 15),
    ),
  ]);
  home.screenState.value = GenericScreenStates.loaded;

  final _Contacts c = Get.put<ContactsViewModel>(_Contacts()) as _Contacts;
  c.screenState.value = GenericScreenStates.loaded;
  c.contacts.assignAll(
    allSet ? <ContactDto>[_contact(linkedUid: 'n')] : contacts,
  );

  final _Caregiver caregiver =
      Get.put<CaregiverViewModel>(_Caregiver()) as _Caregiver;
  caregiver.people.assignAll(<WatchedPersonDto>[
    _person(status: personStatus),
  ]);
  caregiver.screenState.value = GenericScreenStates.loaded;

  final FirebaseMessagingService messaging = Get.put(
    FirebaseMessagingService(),
  );
  messaging.notificationReadinessLoading.value = false;
  messaging.notificationAuthorization.value = allSet
      ? AuthorizationStatus.authorized
      : AuthorizationStatus.denied;

  final RemindersViewModel reminders = Get.put<RemindersViewModel>(
    _Reminders(),
  );
  reminders.now.value = DateTime(now.year, now.month, now.day, 9, 30);
  reminders.loading.value = false;
  reminders.reminders.assignAll(<MedicationReminderDto>[
    MedicationReminderDto(
      id: 'm',
      name: 'Lamotrigine 100 mg',
      hour: 20,
      minute: 0,
      startDate: DateTime(now.year, now.month, now.day),
    ),
  ]);

  final _FinishSetup setup =
      Get.put<FinishSetupViewModel>(_FinishSetup()) as _FinishSetup;
  if (allSet) {
    setup.locationGranted.value = true;
    setup.cardFilled = true;
  }
  return setup;
}

/// Home inside a phone frame: 44 of status bar, as the boards' 60px top
/// padding assumes.
Widget _phone({double textScale = 1}) => MediaQuery(
  data: MediaQueryData(
    size: const Size(390, 844),
    padding: const EdgeInsets.only(top: 44),
    viewPadding: const EdgeInsets.only(top: 44),
    textScaler: TextScaler.linear(textScale),
  ),
  child: Scaffold(
    body: SafeArea(bottom: false, child: HomeView(onOpenContacts: () {})),
  ),
);

Future<void> Function(WidgetTester) _openItem(SetupItemId id) =>
    (WidgetTester tester) async {
      final FinishSetupViewModel vm = Get.find<FinishSetupViewModel>();
      final SetupItem item = vm.items.singleWhere((SetupItem i) => i.id == id);
      openSetupItem(tester.element(find.byType(HomeView)), vm, item);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
    };

void main() {
  setUp(() => Get.testMode = true);
  tearDown(Get.reset);

  for (final bool dark in <bool>[false, true]) {
    testWidgets('patient Home (dark=$dark)', (WidgetTester tester) async {
      await _setUp(sosOff: false);
      await neuShot(tester, 'home-patient', _phone(), dark: dark);
    });

    testWidgets('patient Home, whole page (dark=$dark)', (tester) async {
      await _setUp(sosOff: false);
      await neuShot(
        tester,
        'home-patient-full',
        _phone(),
        dark: dark,
        size: const Size(390, 1900),
      );
    });

    testWidgets('patient Home, all set (dark=$dark)', (tester) async {
      await _setUp(sosOff: false, allSet: true);
      await neuShot(tester, 'home-patient-allset', _phone(), dark: dark);
    });

    testWidgets('caregiver Home (dark=$dark)', (tester) async {
      await _setUp(sosOff: true);
      await neuShot(tester, 'home-caregiver', _phone(), dark: dark);
    });

    testWidgets('caregiver Home during an SOS (dark=$dark)', (tester) async {
      await _setUp(sosOff: true, personStatus: WatchedPersonStatus.sos);
      await neuShot(tester, 'home-caregiver-sos', _phone(), dark: dark);
    });

    testWidgets('location sheet (dark=$dark)', (tester) async {
      await _setUp(sosOff: false);
      await neuShot(
        tester,
        'home-sheet-location',
        _phone(),
        dark: dark,
        before: _openItem(SetupItemId.location),
      );
    });

    testWidgets('notifications sheet, SOS off (dark=$dark)', (tester) async {
      await _setUp(sosOff: true);
      await neuShot(
        tester,
        'home-sheet-notifications',
        _phone(),
        dark: dark,
        before: _openItem(SetupItemId.notifications),
      );
    });

    testWidgets('watch sheet (dark=$dark)', (tester) async {
      await _setUp(sosOff: false);
      await neuShot(
        tester,
        'home-sheet-watch',
        _phone(),
        dark: dark,
        before: _openItem(SetupItemId.watch),
      );
    });

    testWidgets('Circle sheet (dark=$dark)', (tester) async {
      await _setUp(sosOff: false, contacts: <ContactDto>[_contact()]);
      await neuShot(
        tester,
        'home-sheet-circle',
        _phone(),
        dark: dark,
        before: _openItem(SetupItemId.circle),
      );
    });
  }

  // Not a screenshot: the Neumorphic Home must fit at 200% text.
  for (final bool sosOff in <bool>[false, true]) {
    testWidgets('Neumorphic Home fits at 200% text (sosOff=$sosOff)', (
      WidgetTester tester,
    ) async {
      await _setUp(sosOff: sosOff);
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        GetMaterialApp(
          theme: AppTheme.lightFor(AppDesignStyle.neumorphic),
          home: _phone(textScale: 2),
        ),
      );
      await tester.pump();
      expect(tester.takeException(), isNull);
      expect(find.text('Finish setup'), findsOneWidget);
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -3000));
      await tester.pump();
      expect(tester.takeException(), isNull);
    });
  }
}
