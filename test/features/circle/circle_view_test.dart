// ignore_for_file: must_call_super
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:seizure_app/core/constants/shared_pref_keys.dart';
import 'package:seizure_app/core/dtos/contact_dto.dart';
import 'package:seizure_app/core/dtos/watched_person_dto.dart';
import 'package:seizure_app/core/enums/generic_screen_states.dart';
import 'package:seizure_app/core/services/alert_drill_service.dart';
import 'package:seizure_app/core/services/app_mode_service.dart';
import 'package:seizure_app/core/services/caregiver_service.dart';
import 'package:seizure_app/core/services/circle_invite_service.dart';
import 'package:seizure_app/core/services/firebase_collections_service.dart';
import 'package:seizure_app/core/themes/app_theme.dart';
import 'package:seizure_app/core/themes/app_design.dart';
import 'package:seizure_app/features/caregiver/view_models/caregiver_view_model.dart';
import 'package:seizure_app/features/circle/circle_view.dart';
import 'package:seizure_app/features/circle/models/circle_status.dart';
import 'package:seizure_app/features/contacts/view_models/contacts_view_model.dart';
import 'package:seizure_app/features/root/root_view.dart';

class _Firestore extends Fake implements FirestoreService {}

class _Invites extends Fake implements CircleInviteService {}

class _Drills extends Fake implements AlertDrillService {}

class _CaregiverService extends Fake implements CaregiverService {
  @override
  void invalidateWatchList() {}
}

class _Contacts extends ContactsViewModel {
  _Contacts() : super(_Firestore(), _Invites(), _Drills());
  @override
  void onInit() {}
}

class _Caregiver extends CaregiverViewModel {
  _Caregiver() : super(_CaregiverService());
  int reloads = 0;
  @override
  void onInit() {}
  @override
  Future<void> loadPeopleIWatch({bool forceRefresh = false}) async {
    reloads++;
  }
}

class _Root extends RootViewModel {
  @override
  void onInit() {}
}

ContactDto _contact(String name, {String? linkedUid, String? inviteStatus}) =>
    ContactDto(
      id: name,
      userId: 'user',
      name: name,
      phone: '+27821234567',
      linkedUid: linkedUid,
      inviteStatus: inviteStatus,
      createdAt: DateTime(2026),
    );

WatchedPersonDto _watched(String name) => WatchedPersonDto(
  ownerId: name,
  ownerName: name,
  contactId: 'c-$name',
  status: WatchedPersonStatus.monitoring,
);

void main() {
  setUp(() => Get.testMode = true);
  tearDown(Get.reset);

  Future<void> setUpCircle({
    required bool sosOff,
    bool asked = false,
    List<ContactDto> contacts = const <ContactDto>[],
    List<WatchedPersonDto> watched = const <WatchedPersonDto>[],
  }) async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      SharedPrefKeys.caregiverMode: sosOff,
      SharedPrefKeys.askedSosAfterInvite: asked,
    });
    Get.put(AppModeService(await SharedPreferences.getInstance()));
    final _Contacts c = Get.put<ContactsViewModel>(_Contacts()) as _Contacts;
    c.contacts.assignAll(contacts);
    c.screenState.value = GenericScreenStates.loaded;
    final _Caregiver g =
        Get.put<CaregiverViewModel>(_Caregiver()) as _Caregiver;
    g.people.assignAll(watched);
    g.screenState.value = watched.isEmpty
        ? GenericScreenStates.empty
        : GenericScreenStates.loaded;
    Get.put<RootViewModel>(_Root());
  }

  Future<void> pumpCircle(
    WidgetTester tester, {
    RedeemInviteCode? redeem,
    double textScale = 1,
    bool dark = false,
  }) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      GetMaterialApp(
        theme: dark
            ? AppTheme.darkFor(AppDesignStyle.nothing)
            : AppTheme.lightFor(AppDesignStyle.nothing),
        home: MediaQuery(
          data: MediaQueryData(
            size: const Size(390, 844),
            textScaler: TextScaler.linear(textScale),
          ),
          child: Scaffold(body: CircleView(redeemInviteCode: redeem)),
        ),
      ),
    );
    await tester.pump();
  }

  /// Lets GetX snackbars finish so no timers are left pending.
  Future<void> settleSnackbars(WidgetTester tester) async {
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
  }

  testWidgets('shows who gets your alerts and who you look out for', (
    WidgetTester tester,
  ) async {
    await setUpCircle(
      sosOff: false,
      contacts: <ContactDto>[
        _contact('Mom', linkedUid: 'mom-uid'),
        _contact('Priya Naidoo', inviteStatus: 'pending'),
      ],
      watched: <WatchedPersonDto>[_watched('Sam Botha')],
    );
    await pumpCircle(tester);

    expect(find.text('YOUR ALERTS GO TO'), findsOneWidget);
    expect(find.text('02'), findsOneWidget, reason: 'count in Doto');
    expect(find.text('Mom'), findsOneWidget);
    expect(find.text('✓ Ready'), findsNWidgets(2));
    expect(find.text('Priya Naidoo'), findsOneWidget);
    expect(find.text('… Invited'), findsOneWidget);
    expect(find.text('+ Add someone'), findsOneWidget);
    expect(find.text('Send a test alert'), findsOneWidget);

    await tester.scrollUntilVisible(find.text('Enter an invite code'), 200);
    expect(find.text('YOU LOOK OUT FOR'), findsOneWidget);
    expect(find.text('Sam Botha'), findsOneWidget);
    expect(find.text('Their alerts come to you'), findsOneWidget);
    // One way in for each direction; no key icon.
    expect(find.text('Enter an invite code'), findsOneWidget);
    expect(find.byIcon(Icons.key_outlined), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('empty Circle says what an SOS does without anyone', (
    WidgetTester tester,
  ) async {
    await setUpCircle(sosOff: false);
    await pumpCircle(tester);

    expect(find.text('00'), findsOneWidget);
    expect(
      find.text(
        'Until someone is here, an SOS is only recorded on this phone.',
      ),
      findsOneWidget,
    );
    expect(find.text('+ Add someone'), findsOneWidget);
    expect(find.text('Add your first contact'), findsNothing);
    expect(find.text('Send a test alert'), findsNothing);
  });

  testWidgets('person sheet confirms before removing someone', (
    WidgetTester tester,
  ) async {
    await setUpCircle(
      sosOff: false,
      contacts: <ContactDto>[_contact('Priya Naidoo', inviteStatus: 'pending')],
    );
    await pumpCircle(tester);

    await tester.tap(find.text('Priya Naidoo'));
    await tester.pumpAndSettle();
    expect(find.text('Share invite again'), findsOneWidget);
    expect(find.text('App alerts'), findsOneWidget);

    await tester.ensureVisible(find.text('Remove from Circle'));
    await tester.tap(find.text('Remove from Circle'));
    await tester.pumpAndSettle();
    expect(find.text('Remove Priya Naidoo from your Circle?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.text('Remove Priya Naidoo from your Circle?'), findsNothing);
    expect(find.text('Remove from Circle'), findsOneWidget);
  });

  testWidgets('after an invite code, asks once whether SOS is needed', (
    WidgetTester tester,
  ) async {
    await setUpCircle(sosOff: false);
    await pumpCircle(tester, redeem: () async => 'Lerato');

    await tester.scrollUntilVisible(find.text('Enter an invite code'), 200);
    await tester.tap(find.text('Enter an invite code'));
    await tester.pumpAndSettle();

    expect(find.text('Do you need SOS yourself?'), findsOneWidget);
    expect(
      find.text('Connected. Lerato’s alerts will come to you.'),
      findsOneWidget,
    );
    expect(find.text('Yes, keep SOS'), findsOneWidget);
    expect(find.text('No, hide SOS on this phone'), findsOneWidget);
    expect(Get.find<AppModeService>().askedSosAfterInvite.value, isTrue);
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool(SharedPrefKeys.askedSosAfterInvite), isTrue);

    await tester.tap(find.text('No, hide SOS on this phone'));
    await tester.pumpAndSettle();
    expect(find.text('Do you need SOS yourself?'), findsNothing);
    expect(
      find.text('Turn off SOS on this phone?'),
      findsNothing,
      reason: 'the answer is the confirmation',
    );
    expect(Get.find<RootViewModel>().sosOnThisPhone, isFalse);
    expect(
      (Get.find<CaregiverViewModel>() as _Caregiver).reloads,
      greaterThan(0),
    );
    await settleSnackbars(tester);
  });

  testWidgets('keeping SOS is the default and the question is not repeated', (
    WidgetTester tester,
  ) async {
    await setUpCircle(sosOff: false);
    await pumpCircle(tester, redeem: () async => 'Lerato');

    await tester.scrollUntilVisible(find.text('Enter an invite code'), 200);
    await tester.tap(find.text('Enter an invite code'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Yes, keep SOS'));
    await tester.pumpAndSettle();
    expect(Get.find<RootViewModel>().sosOnThisPhone, isTrue);
    await settleSnackbars(tester);

    await tester.tap(find.text('Enter an invite code'));
    await tester.pumpAndSettle();
    expect(find.text('Do you need SOS yourself?'), findsNothing);
  });

  testWidgets('not asked when SOS is already off or a code is not accepted', (
    WidgetTester tester,
  ) async {
    await setUpCircle(sosOff: true);
    await pumpCircle(tester, redeem: () async => 'Lerato');
    await tester.scrollUntilVisible(find.text('Enter an invite code'), 200);
    await tester.tap(find.text('Enter an invite code'));
    await tester.pumpAndSettle();
    expect(find.text('Do you need SOS yourself?'), findsNothing);

    Get.reset();
    Get.testMode = true;
    await setUpCircle(sosOff: false);
    await pumpCircle(tester, redeem: () async => null);
    await tester.scrollUntilVisible(find.text('Enter an invite code'), 200);
    await tester.tap(find.text('Enter an invite code'));
    await tester.pumpAndSettle();
    expect(find.text('Do you need SOS yourself?'), findsNothing);
    expect(Get.find<AppModeService>().askedSosAfterInvite.value, isFalse);
  });

  for (final bool dark in <bool>[false, true]) {
    testWidgets('fits at 200% text dark=$dark', (WidgetTester tester) async {
      await setUpCircle(
        sosOff: false,
        contacts: <ContactDto>[
          _contact('A caregiver with a long name', linkedUid: 'x'),
        ],
        watched: <WatchedPersonDto>[_watched('Someone with a long name')],
      );
      await pumpCircle(tester, textScale: 2, dark: dark);
      await tester.scrollUntilVisible(find.text('Enter an invite code'), 200);
      expect(tester.takeException(), isNull);
    });
  }

  test('contact states read the way alerts actually reach people', () {
    final DateTime now = DateTime(2026, 6, 1);
    expect(
      circleStateOf(_contact('A', linkedUid: 'u'), now: now),
      CircleContactState.ready,
    );
    expect(
      circleStateOf(_contact('A', inviteStatus: 'pending'), now: now),
      CircleContactState.invited,
    );
    expect(
      circleStateOf(_contact('A', inviteStatus: 'declined'), now: now),
      CircleContactState.declined,
    );
    expect(
      circleStateOf(_contact('A'), now: now),
      CircleContactState.notInvited,
    );
    expect(initialsOf('Jordan Smith'), 'JS');
    expect(initialsOf('Mom'), 'M');
    expect(initialsOf('  '), '?');
  });
}
