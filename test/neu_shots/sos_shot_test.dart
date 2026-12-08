// ignore_for_file: must_call_super
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:seizure_app/core/constants/shared_pref_keys.dart';
import 'package:seizure_app/core/dtos/alert_dto.dart';
import 'package:seizure_app/core/dtos/contact_dto.dart';
import 'package:seizure_app/core/dtos/heads_up_dto.dart';
import 'package:seizure_app/core/enums/generic_screen_states.dart';
import 'package:seizure_app/core/services/alert_drill_service.dart';
import 'package:seizure_app/core/services/app_mode_service.dart';
import 'package:seizure_app/core/services/circle_invite_service.dart';
import 'package:seizure_app/core/services/firebase_collections_service.dart';
import 'package:seizure_app/core/widgets/bottom_sheet/app_bottom_sheet.dart';
import 'package:seizure_app/features/contacts/view_models/contacts_view_model.dart';
import 'package:seizure_app/features/heads_up/heads_up/heads_up_bottom_sheet_widget.dart';
import 'package:seizure_app/features/heads_up/view_models/heads_up_view_model.dart';
import 'package:seizure_app/features/root/root_view.dart';
import 'package:seizure_app/features/root/widgets/floating_bottom_nav_widget.dart';
import 'package:seizure_app/features/sos/sos_view.dart';
import 'package:seizure_app/features/sos/view_models/sos_view_model.dart';
import 'package:seizure_app/features/sos/widgets/sos_button_widget.dart';

import '../support/neu_shot.dart';

class _Firestore extends Fake implements FirestoreService {}

class _Invites extends Fake implements CircleInviteService {}

class _Drills extends Fake implements AlertDrillService {}

class _Contacts extends ContactsViewModel {
  _Contacts() : super(_Firestore(), _Invites(), _Drills());
  @override
  void onInit() {}
}

class _HeadsUp extends HeadsUpViewModel {
  @override
  void onInit() {}
}

class _Root extends RootViewModel {
  @override
  void onInit() {}
}

ContactDto _contact(String id, String name) => ContactDto(
  id: id,
  userId: 'user',
  name: name,
  phone: '+44 7700 900${id.codeUnitAt(0)}',
  linkedUid: 'linked-$id',
  createdAt: DateTime(2026),
);

/// The SOS tab inside the app's shell: safe area, page and the neumorphic
/// bottom bar, with a 44 px status bar as on the boards.
Widget _shell(_Root root) => MediaQuery(
  data: const MediaQueryData(
    size: Size(390, 844),
    padding: EdgeInsets.only(top: 44),
    viewPadding: EdgeInsets.only(top: 44),
  ),
  child: Scaffold(
    body: SafeArea(bottom: false, child: SosView(viewModel: root)),
    bottomNavigationBar: FloatingBottomNavWidget(controller: root),
  ),
);

void main() {
  late SosViewModel sos;
  late _Contacts contacts;
  late _HeadsUp headsUp;
  late _Root root;

  Future<void> setUpShell({
    bool sosOff = false,
    bool withContacts = true,
  }) async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      SharedPrefKeys.caregiverMode: sosOff,
    });
    Get.put(AppModeService(await SharedPreferences.getInstance()));
    sos = Get.put(SosViewModel(currentUid: () => null));
    contacts = Get.put<ContactsViewModel>(_Contacts()) as _Contacts;
    contacts.screenState.value = GenericScreenStates.loaded;
    if (withContacts) {
      contacts.contacts.assignAll(<ContactDto>[
        _contact('a', 'Mom'),
        _contact('b', 'Jordan'),
        _contact('c', 'Dr. Reyes'),
      ]);
    }
    headsUp = Get.put<HeadsUpViewModel>(_HeadsUp()) as _HeadsUp;
    root = Get.put<RootViewModel>(_Root()) as _Root;
    root.currentIndex.value = AppTab.sos;
  }

  AlertDto activeAlert() => AlertDto(
    id: 'alert',
    userId: 'user',
    type: AlertType.sos,
    status: AlertStatus.sent,
    createdAt: DateTime.now(),
  );

  setUp(() => Get.testMode = true);
  tearDown(Get.reset);

  for (final bool dark in <bool>[false, true]) {
    testWidgets('SOS idle (dark=$dark)', (tester) async {
      await setUpShell();
      await neuShot(tester, 'sos-idle', _shell(root), dark: dark);
    });

    testWidgets('SOS idle, nobody to alert (dark=$dark)', (tester) async {
      await setUpShell(withContacts: false);
      await neuShot(tester, 'sos-idle-nobody', _shell(root), dark: dark);
    });

    testWidgets('SOS cancelled notice (dark=$dark)', (tester) async {
      await setUpShell();
      sos.countdownJustCancelled.value = true;
      await neuShot(tester, 'sos-cancelled', _shell(root), dark: dark);
    });

    testWidgets('SOS missed check-in (dark=$dark)', (tester) async {
      await setUpShell();
      headsUp.missedCheckIns.assignAll(<AlertDto>[
        AlertDto(
          id: 'missed',
          userId: 'user',
          type: AlertType.headsUpExpired,
          status: AlertStatus.sent,
          createdAt: DateTime(2026, 12, 1, 9, 40),
        ),
      ]);
      await neuShot(tester, 'sos-missed', _shell(root), dark: dark);
    });

    testWidgets('SOS with an active Heads Up (dark=$dark)', (tester) async {
      await setUpShell();
      headsUp.activeHeadsUp.value = HeadsUpDto(
        id: 'hu',
        userId: 'user',
        createdAt: DateTime.now(),
        expiresAt: DateTime.now().add(const Duration(minutes: 10)),
        status: HeadsUpStatus.active,
      );
      headsUp.remaining.value = const Duration(minutes: 9, seconds: 12);
      headsUp.delivery.value = HeadsUpDelivery.delivered;
      await neuShot(tester, 'sos-heads-up-active', _shell(root), dark: dark);
    });

    testWidgets('SOS off (dark=$dark)', (tester) async {
      await setUpShell(sosOff: true);
      await neuShot(tester, 'sos-off', _shell(root), dark: dark);
    });

    testWidgets('SOS countdown (dark=$dark)', (tester) async {
      await neuShot(
        tester,
        'sos-countdown',
        dark: dark,
        MediaQuery(
          data: const MediaQueryData(
            size: Size(390, 844),
            padding: EdgeInsets.only(top: 44),
          ),
          child: CountdownAlertDialog(onConfirm: () {}, onCancel: () {}),
        ),
        before: (WidgetTester tester) async {
          for (int i = 0; i < 4; i++) {
            await tester.pump(const Duration(seconds: 1));
          }
          await tester.pump(const Duration(milliseconds: 400));
        },
      );
      // Stop the countdown's timer before the test ends.
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('SOS sent (dark=$dark)', (tester) async {
      await setUpShell();
      sos.activeSos.value = activeAlert();
      sos.elapsed.value = const Duration(seconds: 42);
      await neuShot(tester, 'sos-sent', _shell(root), dark: dark);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('SOS sent, scrolled (dark=$dark)', (tester) async {
      await setUpShell();
      sos.activeSos.value = activeAlert();
      sos.elapsed.value = const Duration(seconds: 42);
      await neuShot(
        tester,
        'sos-sent-end',
        _shell(root),
        dark: dark,
        before: (WidgetTester tester) async {
          await tester.drag(
            find.byType(Scrollable).first,
            const Offset(0, -900),
          );
          await tester.pump(const Duration(milliseconds: 400));
        },
      );
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('SOS not delivered (dark=$dark)', (tester) async {
      await setUpShell();
      sos.activeSos.value = activeAlert();
      sos.elapsed.value = const Duration(seconds: 42);
      sos.delivery.value = SosDelivery.failed;
      await neuShot(tester, 'sos-failed', _shell(root), dark: dark);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('SOS confirm end (dark=$dark)', (tester) async {
      await setUpShell();
      sos.activeSos.value = activeAlert();
      sos.elapsed.value = const Duration(seconds: 42);
      await neuShot(
        tester,
        'sos-confirm-end',
        _shell(root),
        dark: dark,
        before: (WidgetTester tester) async {
          final Finder end = find.text('I’m OK — end alert');
          await tester.ensureVisible(end);
          await tester.pump();
          await tester.tap(end);
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 400));
        },
      );
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('Heads Up sheet (dark=$dark)', (tester) async {
      await setUpShell();
      headsUp.selectedMinutes.value = 10;
      await neuShot(
        tester,
        'sos-heads-up-sheet',
        _shell(root),
        dark: dark,
        before: (WidgetTester tester) async {
          AppBottomSheet.show<void>(
            context: tester.element(find.byType(SosView)),
            builder: (_) => HeadsUpBottomSheet(viewModel: headsUp),
          );
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 600));
        },
      );
    });
  }
}
