// ignore_for_file: must_call_super
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:seizure_app/core/constants/shared_pref_keys.dart';
import 'package:seizure_app/core/dtos/contact_dto.dart';
import 'package:seizure_app/core/enums/generic_screen_states.dart';
import 'package:seizure_app/core/services/alert_drill_service.dart';
import 'package:seizure_app/core/services/app_mode_service.dart';
import 'package:seizure_app/core/services/caregiver_service.dart';
import 'package:seizure_app/core/services/circle_invite_service.dart';
import 'package:seizure_app/core/services/firebase_collections_service.dart';
import 'package:seizure_app/core/services/firebase_messaging_service.dart';
import 'package:seizure_app/core/themes/app_theme.dart';
import 'package:seizure_app/features/caregiver/view_models/caregiver_view_model.dart';
import 'package:seizure_app/features/contacts/view_models/contacts_view_model.dart';
import 'package:seizure_app/features/home/models/setup_item.dart';
import 'package:seizure_app/features/home/view_models/finish_setup_view_model.dart';
import 'package:seizure_app/features/home/widgets/finish_setup_card.dart';

import '../../support/fixtures.dart';

class _Firestore extends Fake implements FirestoreService {}

class _Invites extends Fake implements CircleInviteService {}

class _Drills extends Fake implements AlertDrillService {}

class _CaregiverService extends Fake implements CaregiverService {}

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

ContactDto _contact({String name = 'Naledi', String? linkedUid}) => ContactDto(
  id: name,
  userId: 'user',
  name: name,
  phone: '+27821234567',
  linkedUid: linkedUid,
  createdAt: DateTime(2026),
);

void main() {
  group('buildSetupItems', () {
    test('with SOS on: account plus six items, Circle flagged', () {
      final List<SetupItem> items = buildSetupItems(
        const SetupInputs(sosOff: false),
      );
      expect(items.map((SetupItem i) => i.id), <SetupItemId>[
        SetupItemId.account,
        SetupItemId.circle,
        SetupItemId.location,
        SetupItemId.notifications,
        SetupItemId.homeWidget,
        SetupItemId.watch,
        SetupItemId.card,
      ]);
      expect(
        items.where((SetupItem i) => i.optional).map((SetupItem i) => i.id),
        <SetupItemId>[SetupItemId.homeWidget, SetupItemId.watch],
      );
      expect(items.first.done, isTrue);
      expect(items.first.locked, isTrue);
      expect(items.where((SetupItem i) => i.done), hasLength(1));
      expect(
        items.singleWhere((SetupItem i) => i.mostImportant).id,
        SetupItemId.circle,
      );
    });

    test('Circle is done only once someone can get alerts', () {
      SetupItem circle(List<ContactDto> contacts) => buildSetupItems(
        SetupInputs(sosOff: false, contacts: contacts),
      ).singleWhere((SetupItem i) => i.id == SetupItemId.circle);

      expect(circle(const <ContactDto>[]).detail, contains('only recorded'));

      final SetupItem pending = circle(<ContactDto>[_contact()]);
      expect(pending.done, isFalse, reason: 'added, invite not accepted');
      expect(pending.detail, 'Waiting for Naledi to accept your invite.');

      final SetupItem ready = circle(<ContactDto>[_contact(linkedUid: 'n')]);
      expect(ready.done, isTrue);
      expect(ready.detail, 'Naledi will get your alerts');
    });

    test('with SOS off: account, connected and notifications', () {
      final List<SetupItem> items = buildSetupItems(
        const SetupInputs(sosOff: true, watchedNames: <String>['Thandi']),
      );
      expect(items.map((SetupItem i) => i.id), <SetupItemId>[
        SetupItemId.account,
        SetupItemId.connected,
        SetupItemId.notifications,
      ]);
      expect(items[1].title, 'Connected to Thandi');
      expect(items[1].done, isTrue);
      expect(items[2].mostImportant, isTrue);
      expect(items[2].detail, "Without this, Thandi's alerts can't reach you.");
    });

    test("the watch is optional for You're all set", () {
      final List<SetupItem> items = buildSetupItems(
        SetupInputs(
          sosOff: false,
          contacts: <ContactDto>[_contact(linkedUid: 'n')],
          locationOn: true,
          notificationsOn: true,
          medicalCardFilled: true,
        ),
      );
      final SetupItem watch = items.singleWhere(
        (SetupItem i) => i.id == SetupItemId.watch,
      );
      expect(watch.optional, isTrue);
      expect(watch.done, isFalse);
      expect(watch.counted, isFalse);
      expect(setupComplete(items), isTrue);
      expect(
        setupComplete(
          buildSetupItems(const SetupInputs(sosOff: false, watchPaired: true)),
        ),
        isFalse,
        reason: 'a paired watch does not replace the required items',
      );
    });

    test('with SOS off and nobody yet: asks for an invite code', () {
      final SetupItem connected = buildSetupItems(
        const SetupInputs(sosOff: true),
      )[1];
      expect(connected.title, "Join someone's Circle");
      expect(connected.done, isFalse);
      expect(connected.locked, isFalse, reason: 'opens the invite screen');
    });
  });

  group('FinishSetupCard', () {
    late FirebaseMessagingService messaging;

    setUp(() {
      Get.testMode = true;
    });
    tearDown(Get.reset);

    Future<void> setUpServices({required bool sosOff}) async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        SharedPrefKeys.caregiverMode: sosOff,
      });
      Get.put(AppModeService(await SharedPreferences.getInstance()));
      Get.put<ContactsViewModel>(_Contacts()).screenState.value =
          GenericScreenStates.loaded;
      Get.put<CaregiverViewModel>(
        _Caregiver(),
      ).people.assignAll([Fixtures.watchedPerson()]);
      messaging = Get.put(FirebaseMessagingService());
      messaging.notificationReadinessLoading.value = false;
      messaging.notificationAuthorization.value = AuthorizationStatus.denied;
      Get.put<FinishSetupViewModel>(_FinishSetup());
    }

    Future<void> pumpCard(WidgetTester tester, {double textScale = 1}) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: MediaQuery(
            data: MediaQueryData(
              size: const Size(390, 844),
              textScaler: TextScaler.linear(textScale),
            ),
            child: const Scaffold(
              body: SingleChildScrollView(child: FinishSetupCard()),
            ),
          ),
        ),
      );
      await tester.pump();
    }

    testWidgets('shows the caregiver checklist when SOS is off', (
      WidgetTester tester,
    ) async {
      await setUpServices(sosOff: true);
      await pumpCard(tester);

      expect(find.text('Finish setup'), findsOneWidget);
      expect(find.text('2/3'), findsOneWidget);
      await tester.tap(find.text('Show all setup steps'));
      await tester.pumpAndSettle();
      expect(find.text('Account created'), findsOneWidget);
      expect(find.text('Connected to Darren Potts'), findsOneWidget);
      expect(find.text('Turn on notifications'), findsOneWidget);
      expect(find.text('MOST IMPORTANT'), findsOneWidget);
      expect(find.text('Add someone to your Circle'), findsNothing);
      expect(find.text('Pair your watch'), findsNothing);

      messaging.notificationAuthorization.value =
          AuthorizationStatus.authorized;
      await tester.pump();
      expect(find.text("You're all set"), findsOneWidget);
      expect(
        find.text(
          'If Darren Potts sends an SOS, this phone will get the alert.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('shows the patient checklist when SOS is on', (
      WidgetTester tester,
    ) async {
      await setUpServices(sosOff: false);
      await pumpCard(tester);

      // The widget and the watch are optional: not counted until done.
      expect(find.text('1/5'), findsOneWidget);
      await tester.tap(find.text('Show all setup steps'));
      await tester.pumpAndSettle();
      expect(find.text('OPTIONAL'), findsNWidgets(2));
      expect(find.text('Add SOS to your home screen'), findsOneWidget);
      expect(find.text('Add someone to your Circle'), findsOneWidget);
      expect(find.text('Allow location for alerts'), findsOneWidget);
      expect(find.text('Pair your watch'), findsOneWidget);
      expect(find.text('Fill in your medical card'), findsOneWidget);
      expect(find.textContaining('Connected to'), findsNothing);
    });

    testWidgets('done items tick and stay tappable', (
      WidgetTester tester,
    ) async {
      await setUpServices(sosOff: false);
      Get.find<FinishSetupViewModel>().locationGranted.value = true;
      final SemanticsHandle handle = tester.ensureSemantics();
      await pumpCard(tester);
      await tester.tap(find.text('Show all setup steps'));
      await tester.pumpAndSettle();

      expect(find.text('2/5'), findsOneWidget);
      expect(find.text('On · only when alerting'), findsOneWidget);
      expect(
        tester.getSemantics(
          find.bySemanticsLabel(RegExp('^Allow location for alerts, done')),
        ),
        matchesSemantics(
          label: 'Allow location for alerts, done, On · only when alerting',
          isButton: true,
          hasTapAction: true,
        ),
      );
      handle.dispose();
    });

    testWidgets("You're all set without pairing a watch", (
      WidgetTester tester,
    ) async {
      await setUpServices(sosOff: false);
      final FinishSetupViewModel vm = Get.find<FinishSetupViewModel>();
      (Get.find<ContactsViewModel>()).contacts.assignAll(<ContactDto>[
        _contact(linkedUid: 'naledi-uid'),
      ]);
      vm.locationGranted.value = true;
      messaging.notificationAuthorization.value =
          AuthorizationStatus.authorized;
      await pumpCard(tester);
      expect(find.text('Fill in your medical card'), findsOneWidget);
      expect(find.text("You're all set"), findsNothing);

      (vm as _FinishSetup).cardFilled = true;
      vm.locationGranted.refresh();
      await tester.pump();
      expect(find.text("You're all set"), findsOneWidget);
      expect(find.text('5/5'), findsOneWidget);

      // Pairing later still counts.
      vm.watchPaired.value = true;
      await tester.pump();
      expect(find.text('6/6'), findsOneWidget);
    });

    testWidgets('fits at 200% text', (WidgetTester tester) async {
      await setUpServices(sosOff: false);
      await pumpCard(tester, textScale: 2);
      expect(tester.takeException(), isNull);
    });
  });
}
