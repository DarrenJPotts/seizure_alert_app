// ignore_for_file: must_call_super
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:seizure_app/core/dtos/alert_dto.dart';
import 'package:seizure_app/core/dtos/alert_response_dto.dart';
import 'package:seizure_app/core/dtos/contact_dto.dart';
import 'package:seizure_app/core/dtos/result_dto.dart';
import 'package:seizure_app/core/dtos/watched_person_dto.dart';
import 'package:seizure_app/core/enums/generic_screen_states.dart';
import 'package:seizure_app/core/services/alert_drill_service.dart';
import 'package:seizure_app/core/services/caregiver_service.dart';
import 'package:seizure_app/core/services/circle_invite_service.dart';
import 'package:seizure_app/core/services/firebase_collections_service.dart';
import 'package:seizure_app/core/widgets/bottom_sheet/app_bottom_sheet.dart';
import 'package:seizure_app/features/alert_history/alert_history_view.dart';
import 'package:seizure_app/features/alert_history/view_models/alert_history_view_model.dart';
import 'package:seizure_app/features/alert_history/widgets/alert_detail_sheet.dart';
import 'package:seizure_app/features/caregiver/view_models/caregiver_view_model.dart';
import 'package:seizure_app/features/circle/circle_view.dart';
import 'package:seizure_app/features/circle/widgets/sos_question_sheet.dart';
import 'package:seizure_app/features/circle_invite/circle_invite_view.dart';
import 'package:seizure_app/features/circle_invite/view_models/circle_invite_view_model.dart';
import 'package:seizure_app/features/contacts/view_models/contacts_view_model.dart';
import 'package:seizure_app/features/contacts/widgets/invite_picker_sheet.dart';

import 'package:seizure_app/features/circle/widgets/neu_circle_view.dart';
import 'package:seizure_app/core/themes/app_design.dart';
import 'package:seizure_app/core/themes/app_theme.dart';
import '../support/neu_shot.dart';

class _Firestore extends Fake implements FirestoreService {
  @override
  Stream<List<AlertResponseDto>> watchAlertResponses(String alertId) =>
      Stream<List<AlertResponseDto>>.value(<AlertResponseDto>[]);
}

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
  @override
  void onInit() {}
  @override
  Future<void> loadPeopleIWatch({bool forceRefresh = false}) async {}
}

class _InviteVm extends CircleInviteViewModel {
  _InviteVm() : super(_Invites());
  @override
  void onInit() {}
}

class _History extends AlertHistoryViewModel {
  _History() : super(_Firestore(), _CaregiverService(), null);
  @override
  void onInit() {}
}

ContactDto _contact(
  String name, {
  String? linkedUid,
  String? inviteStatus,
  String phone = '+27 82 555 0142',
}) => ContactDto(
  id: name,
  userId: 'user',
  name: name,
  phone: phone,
  linkedUid: linkedUid,
  inviteStatus: inviteStatus,
  createdAt: DateTime(2026),
);

WatchedPersonDto _watched(
  String name, {
  WatchedPersonStatus status = WatchedPersonStatus.monitoring,
}) => WatchedPersonDto(
  ownerId: name,
  ownerName: name,
  ownerPhone: '+27 71 555 0188',
  contactId: 'c-$name',
  status: status,
  daysSinceLastSeizure: 12,
  lastAlertAt: DateTime.now().subtract(const Duration(days: 3)),
);

final List<ContactDto> _sample = <ContactDto>[
  _contact('Mom', linkedUid: 'mom'),
  _contact('Jordan Smith', linkedUid: 'jordan', phone: '+27 71 555 0188'),
  _contact('Priya Naidoo', inviteStatus: 'pending', phone: '+27 83 555 0107'),
];

void _setUp({
  List<ContactDto> contacts = const <ContactDto>[],
  List<WatchedPersonDto> watched = const <WatchedPersonDto>[],
}) {
  Get.testMode = true;
  Get.put<FirestoreService>(_Firestore());
  final ContactsViewModel c = Get.put<ContactsViewModel>(_Contacts());
  c.contacts.assignAll(contacts);
  c.screenState.value = GenericScreenStates.loaded;
  final CaregiverViewModel g = Get.put<CaregiverViewModel>(_Caregiver());
  g.people.assignAll(watched);
  g.screenState.value = watched.isEmpty
      ? GenericScreenStates.empty
      : GenericScreenStates.loaded;
}

Widget _circle({double textScale = 1}) => Builder(
  builder: (BuildContext context) => MediaQuery(
    data: MediaQuery.of(
      context,
    ).copyWith(textScaler: TextScaler.linear(textScale)),
    child: const Scaffold(body: SafeArea(child: CircleView())),
  ),
);

/// Lets sheets and dialogs open; pulsing indicators never settle.
Future<void> _settle(WidgetTester tester) async {
  for (int i = 0; i < 8; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<void> Function(WidgetTester) _tap(List<String> texts) =>
    (WidgetTester tester) async {
      for (final String t in texts) {
        final Finder f = find.text(t).last;
        await tester.ensureVisible(f);
        await tester.pump();
        await tester.tap(f);
        await _settle(tester);
      }
    };

Future<void> Function(WidgetTester) _sheet(WidgetBuilder builder) =>
    (WidgetTester tester) async {
      unawaited(
        AppBottomSheet.show<void>(
          context: tester.element(find.byType(Scaffold).first),
          builder: builder,
        ),
      );
      await _settle(tester);
    };

void main() {
  tearDown(Get.reset);

  for (final scale in [1.0, 2.0]) {
    testWidgets('Circle hierarchy actions at text scale $scale', (
      tester,
    ) async {
      _setUp();
      Get.find<CaregiverViewModel>().screenState.value =
          GenericScreenStates.error;
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      var joins = 0;
      var adds = 0;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightFor(AppDesignStyle.neumorphic),
          home: MediaQuery(
            data: MediaQueryData(
              size: const Size(390, 844),
              textScaler: TextScaler.linear(scale),
            ),
            child: Scaffold(
              body: NeuCircleView(
                onRefresh: () async {},
                onAdd: () => adds++,
                onEnterCode: () => joins++,
              ),
            ),
          ),
        ),
      );
      expect(find.text('Enter an invite code'), findsNothing);
      await tester.tap(find.text('Join'));
      expect(joins, 1);
      await tester.ensureVisible(find.text('Add someone'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Add someone'));
      expect(adds, 1);
      await tester.ensureVisible(find.text('Retry'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Retry'));
      expect(tester.takeException(), isNull);
    });
  }

  for (final bool dark in <bool>[false, true]) {
    final String d = 'dark=$dark';

    testWidgets('circle tab $d', (WidgetTester tester) async {
      _setUp(
        contacts: _sample,
        watched: <WatchedPersonDto>[_watched('Sam Botha')],
      );
      await neuShot(tester, 'circle-tab', _circle(), dark: dark);
    });

    testWidgets('circle empty $d', (WidgetTester tester) async {
      _setUp();
      await neuShot(tester, 'circle-empty', _circle(), dark: dark);
    });

    testWidgets('circle connection error $d', (tester) async {
      _setUp();
      Get.find<CaregiverViewModel>().screenState.value =
          GenericScreenStates.error;
      await neuShot(tester, 'circle-connection-error', _circle(), dark: dark);
    });

    testWidgets('circle many $d', (WidgetTester tester) async {
      _setUp(
        contacts: <ContactDto>[
          ..._sample,
          _contact('Lerato Dube', linkedUid: 'l'),
          _contact('Thandi Mokoena', inviteStatus: 'declined'),
        ],
        watched: <WatchedPersonDto>[
          _watched('Sam Botha', status: WatchedPersonStatus.sos),
          _watched('Lerato Dube', status: WatchedPersonStatus.headsUp),
        ],
      );
      await neuShot(tester, 'circle-many', _circle(), dark: dark);
    });

    testWidgets('circle 200% text $d', (WidgetTester tester) async {
      _setUp(
        contacts: _sample,
        watched: <WatchedPersonDto>[_watched('Sam Botha')],
      );
      await neuShot(
        tester,
        'circle-text200',
        _circle(textScale: 2),
        dark: dark,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('person sheet, invited $d', (WidgetTester tester) async {
      _setUp(contacts: _sample);
      await neuShot(
        tester,
        'circle-person-invited',
        _circle(),
        dark: dark,
        before: _tap(<String>['Priya Naidoo']),
      );
    });

    testWidgets('person sheet, ready $d', (WidgetTester tester) async {
      _setUp(contacts: _sample);
      await neuShot(
        tester,
        'circle-person-ready',
        _circle(),
        dark: dark,
        before: _tap(<String>['Mom']),
      );
    });

    testWidgets('remove confirm $d', (WidgetTester tester) async {
      _setUp(contacts: _sample);
      await neuShot(
        tester,
        'circle-remove-confirm',
        _circle(),
        dark: dark,
        before: _tap(<String>['Mom', 'Remove from Circle']),
      );
    });

    testWidgets('add sheet $d', (WidgetTester tester) async {
      _setUp(contacts: _sample);
      await neuShot(
        tester,
        'circle-add',
        _circle(),
        dark: dark,
        before: _tap(<String>['+ Add someone']),
      );
    });

    testWidgets('add sheet errors $d', (WidgetTester tester) async {
      _setUp(contacts: _sample);
      await neuShot(
        tester,
        'circle-add-errors',
        _circle(),
        dark: dark,
        before: _tap(<String>['+ Add someone', 'Add to Circle']),
      );
    });

    testWidgets('watched sheet $d', (WidgetTester tester) async {
      _setUp(watched: <WatchedPersonDto>[_watched('Sam Botha')]);
      await neuShot(
        tester,
        'circle-watched',
        _circle(),
        dark: dark,
        before: _tap(<String>['Sam Botha']),
      );
    });

    testWidgets('sos question sheet $d', (WidgetTester tester) async {
      _setUp();
      await neuShot(
        tester,
        'circle-sos-question',
        _circle(),
        dark: dark,
        before: _sheet(
          (_) => const SosQuestionSheet(connectedName: 'Lerato Dube'),
        ),
      );
    });

    testWidgets('invite picker $d', (WidgetTester tester) async {
      _setUp();
      await neuShot(
        tester,
        'circle-invite-picker',
        _circle(),
        dark: dark,
        before: _sheet(
          (_) => InvitePickerSheet(
            phone: '+27831234567',
            contactName: 'Priya',
            code: 'K7Q4MP2A',
            onRegenerate: () async => ResultDto<String>.success('X'),
          ),
        ),
      );
    });

    testWidgets('invite code entry $d', (WidgetTester tester) async {
      _setUp();
      Get.put<CircleInviteViewModel>(_InviteVm());
      await neuShot(
        tester,
        'circle-code',
        const CircleInviteView(),
        dark: dark,
      );
    });

    testWidgets('invite code error $d', (WidgetTester tester) async {
      _setUp();
      final CircleInviteViewModel vm = Get.put<CircleInviteViewModel>(
        _InviteVm(),
      );
      vm.codeController.text = '012345';
      vm.errorMessage.value = 'Code is invalid, expired, or already used.';
      await neuShot(
        tester,
        'circle-code-error',
        const CircleInviteView(),
        dark: dark,
      );
    });

    testWidgets('invite preview $d', (WidgetTester tester) async {
      _setUp();
      final CircleInviteViewModel vm = Get.put<CircleInviteViewModel>(
        _InviteVm(),
      );
      vm.codeController.text = '012345';
      vm.preview.value = const CircleInvitePreview(
        senderName: 'Thandi Mokoena',
        contactName: 'Sam',
      );
      await neuShot(
        tester,
        'circle-code-preview',
        const CircleInviteView(),
        dark: dark,
      );
    });

    testWidgets('alert history $d', (WidgetTester tester) async {
      _setUp();
      final AlertHistoryViewModel vm = Get.put<AlertHistoryViewModel>(
        _History(),
      );
      final DateTime now = DateTime.now();
      vm.entries.assignAll(<AlertHistoryEntry>[
        AlertHistoryEntry(
          AlertDto(
            id: 'a1',
            userId: 'me',
            type: AlertType.sos,
            status: AlertStatus.resolved,
            createdAt: now.subtract(const Duration(hours: 2)),
          ),
          received: false,
        ),
        AlertHistoryEntry(
          AlertDto(
            id: 'a2',
            userId: 'sam',
            ownerName: 'Sam Botha',
            type: AlertType.headsUp,
            status: AlertStatus.cancelled,
            createdAt: now.subtract(const Duration(days: 1)),
          ),
          received: true,
        ),
        AlertHistoryEntry(
          AlertDto(
            id: 'a3',
            userId: 'me',
            type: AlertType.headsUpExpired,
            status: AlertStatus.resolved,
            createdAt: now.subtract(const Duration(days: 9)),
          ),
          received: false,
        ),
      ]);
      vm.screenState.value = GenericScreenStates.loaded;
      await neuShot(
        tester,
        'alert-history',
        const AlertHistoryView(),
        dark: dark,
      );
    });

    testWidgets('alert history empty $d', (WidgetTester tester) async {
      _setUp();
      final AlertHistoryViewModel vm = Get.put<AlertHistoryViewModel>(
        _History(),
      );
      vm.screenState.value = GenericScreenStates.empty;
      await neuShot(
        tester,
        'alert-history-empty',
        const AlertHistoryView(),
        dark: dark,
      );
    });

    testWidgets('alert history error $d', (WidgetTester tester) async {
      _setUp();
      final AlertHistoryViewModel vm = Get.put<AlertHistoryViewModel>(
        _History(),
      );
      vm.screenState.value = GenericScreenStates.error;
      await neuShot(
        tester,
        'alert-history-error',
        const AlertHistoryView(),
        dark: dark,
      );
    });

    testWidgets('alert detail sheet $d', (WidgetTester tester) async {
      _setUp();
      await neuShot(
        tester,
        'alert-detail',
        _circle(),
        dark: dark,
        before: _sheet(
          (_) => AlertDetailSheet(
            alert: AlertDto(
              id: 'a1',
              userId: 'me',
              type: AlertType.sos,
              status: AlertStatus.resolved,
              message: 'Feeling an aura, heading home',
              createdAt: DateTime.now().subtract(const Duration(hours: 2)),
              resolvedAt: DateTime.now().subtract(
                const Duration(hours: 1, minutes: 40),
              ),
            ),
          ),
        ),
      );
    });
  }
}
