import 'package:seizure_app/core/widgets/neu/neu.dart';
// ignore_for_file: must_call_super
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:seizure_app/core/constants/shared_pref_keys.dart';
import 'package:seizure_app/core/dtos/alert_dto.dart';
import 'package:seizure_app/core/dtos/contact_dto.dart';
import 'package:seizure_app/core/enums/generic_screen_states.dart';
import 'package:seizure_app/core/services/alert_drill_service.dart';
import 'package:seizure_app/core/services/app_mode_service.dart';
import 'package:seizure_app/core/services/circle_invite_service.dart';
import 'package:seizure_app/core/services/firebase_collections_service.dart';
import 'package:seizure_app/core/services/screen_awake.dart';
import 'package:seizure_app/core/themes/app_design.dart';
import 'package:seizure_app/core/themes/app_theme.dart';
import 'package:seizure_app/features/contacts/view_models/contacts_view_model.dart';
import 'package:seizure_app/features/heads_up/view_models/heads_up_view_model.dart';
import 'package:seizure_app/features/root/root_view.dart';
import 'package:seizure_app/features/sos/sos_view.dart';
import 'package:seizure_app/features/sos/view_models/sos_view_model.dart';
import 'package:seizure_app/features/sos/widgets/sos_off_state.dart';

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
  phone: '',
  linkedUid: 'linked-$id',
  createdAt: DateTime(2026),
);

void main() {
  late AppModeService mode;
  late SosViewModel sos;
  late _Contacts contacts;
  late _Root root;

  Future<void> setUpShell({required bool sosOff}) async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      SharedPrefKeys.caregiverMode: sosOff,
    });
    mode = Get.put(AppModeService(await SharedPreferences.getInstance()));
    sos = Get.put(SosViewModel(currentUid: () => null));
    contacts = Get.put<ContactsViewModel>(_Contacts()) as _Contacts;
    contacts.screenState.value = GenericScreenStates.loaded;
    Get.put<HeadsUpViewModel>(_HeadsUp());
    root = Get.put<RootViewModel>(_Root()) as _Root;
  }

  Future<void> pumpSos(
    WidgetTester tester, {
    double textScale = 1,
    ThemeData? theme,
  }) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      GetMaterialApp(
        theme: theme ?? AppTheme.lightTheme,
        home: MediaQuery(
          data: MediaQueryData(
            size: const Size(390, 844),
            textScaler: TextScaler.linear(textScale),
          ),
          child: Scaffold(body: SosView(viewModel: root)),
        ),
      ),
    );
    await tester.pump();
  }

  setUp(() => Get.testMode = true);
  tearDown(Get.reset);

  testWidgets('SOS off shows the off state and one tap turns SOS on', (
    tester,
  ) async {
    await setUpShell(sosOff: true);
    await pumpSos(tester);

    expect(find.byType(SosOffState), findsOneWidget);
    expect(find.text('SOS is off on this phone'), findsOneWidget);
    expect(
      find.text('Alerts from people you look out for still reach you.'),
      findsOneWidget,
    );
    expect(
      find.text('You can also change this in Profile › Safety.'),
      findsOneWidget,
    );
    expect(find.bySemanticsLabel('Send SOS alert'), findsNothing);

    await tester.tap(find.text('Turn on SOS'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(mode.caregiverMode.value, isFalse);
    expect(root.sosOnThisPhone, isTrue);
    expect(find.text('SOS is on'), findsOneWidget, reason: 'feedback');
    expect(find.byType(SosOffState), findsNothing);
    expect(find.bySemanticsLabel('Send SOS alert'), findsOneWidget);
    expect(
      (await SharedPreferences.getInstance()).getBool(
        SharedPrefKeys.caregiverMode,
      ),
      isFalse,
    );

    // Let the snackbar finish so no timer is left pending.
    await tester.pump(const Duration(seconds: 5));
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('SOS off state fits at 200% text', (tester) async {
    await setUpShell(sosOff: true);
    await pumpSos(tester, textScale: 2);
    expect(tester.takeException(), isNull);
    expect(find.text('Turn on SOS'), findsOneWidget);
  });

  testWidgets('idle SOS is one labelled target and says who is alerted', (
    tester,
  ) async {
    final SemanticsHandle handle = tester.ensureSemantics();
    await setUpShell(sosOff: false);
    contacts.contacts.assignAll(<ContactDto>[
      _contact('a', 'Mom'),
      _contact('b', 'Jordan'),
    ]);
    await pumpSos(tester);

    expect(find.bySemanticsLabel('Send SOS alert'), findsOneWidget);
    expect(find.text('Tap for help'), findsOneWidget);
    expect(
      find.text('Alerts Mom and Jordan. 10 seconds to cancel.'),
      findsOneWidget,
    );
    expect(find.text('Heads Up — I feel off'), findsOneWidget);

    // The prompt is part of the target: tapping it starts the countdown.
    await tester.tap(find.text('Tap for help'));
    await tester.pump();
    expect(find.text('SOS COUNTDOWN'), findsOneWidget);
    final TestGesture hold = await tester.startGesture(
      tester.getCenter(find.text('Hold to cancel')),
    );
    await tester.pump();
    // Not pumpAndSettle: the ring's shimmer loops.
    await tester.pump(const Duration(milliseconds: 1100));
    await hold.up();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('SOS COUNTDOWN'), findsNothing);
    expect(sos.activeSos.value, isNull);

    // A cancel is said out loud, with a way to send after all.
    expect(find.text('SOS cancelled. Nothing was sent.'), findsOneWidget);
    expect(find.text('Send SOS now'), findsOneWidget);
    await tester.pump(SosViewModel.cancelledNoticeFor);
    await tester.pump();
    expect(find.text('SOS cancelled. Nothing was sent.'), findsNothing);
    handle.dispose();
  });

  testWidgets('a press that drifts with a tremor still starts the countdown', (
    tester,
  ) async {
    await setUpShell(sosOff: false);
    contacts.contacts.assignAll(<ContactDto>[_contact('a', 'Mom')]);
    await pumpSos(tester);

    final TestGesture press = await tester.startGesture(
      tester.getCenter(find.bySemanticsLabel('Send SOS alert')),
    );
    await press.moveBy(const Offset(40, 0));
    await press.moveBy(const Offset(-25, 20));
    await press.up();
    await tester.pump();
    expect(find.text('SOS COUNTDOWN'), findsOneWidget);
    final TestGesture hold = await tester.startGesture(
      tester.getCenter(find.text('Hold to cancel')),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1100));
    await hold.up();
    await tester.pump(SosViewModel.cancelledNoticeFor);
  });

  testWidgets('a long drag from the target does not start the countdown', (
    tester,
  ) async {
    await setUpShell(sosOff: false);
    await pumpSos(tester);

    final TestGesture press = await tester.startGesture(
      tester.getCenter(find.bySemanticsLabel('Send SOS alert')),
    );
    await press.moveBy(const Offset(150, 0));
    await press.up();
    await tester.pump();
    expect(find.text('SOS COUNTDOWN'), findsNothing);
  });

  testWidgets('idle SOS with nobody to alert keeps the warning', (
    tester,
  ) async {
    await setUpShell(sosOff: false);
    await pumpSos(tester);
    expect(
      find.text(
        'Add a contact and turn on their alerts so someone is told.',
      ),
      findsOneWidget,
    );
    expect(find.text('Tap to record'), findsOneWidget);
  });

  testWidgets('idle SOS fits at 200% text', (tester) async {
    await setUpShell(sosOff: false);
    contacts.contacts.assignAll(<ContactDto>[_contact('a', 'Mom')]);
    await pumpSos(tester, textScale: 2);
    expect(tester.takeException(), isNull);
  });

  for (final bool sosOff in <bool>[false, true]) {
    testWidgets(
      'active SOS shows bystander help and the emergency call (SOS off=$sosOff)',
      (tester) async {
        await setUpShell(sosOff: sosOff);
        contacts.contacts.assignAll(<ContactDto>[_contact('a', 'Mom')]);
        sos.activeSos.value = AlertDto(
          id: 'alert',
          userId: 'user',
          type: AlertType.sos,
          status: AlertStatus.sent,
          createdAt: DateTime.now(),
        );
        sos.elapsed.value = const Duration(seconds: 42);
        await pumpSos(tester);

        expect(find.text('00:42'), findsOneWidget);
        expect(find.text('I’m having a seizure'), findsOneWidget);
        final Finder call = find
            .ancestor(
              of: find.text('Call emergency services · 112'),
              matching: find.byType(NeuPressable),
            )
            .first;
        expect(call, findsOneWidget);
        expect(
          tester.getSize(call).height,
          greaterThanOrEqualTo(52),
          reason: 'primary emergency action',
        );
        await tester.scrollUntilVisible(
          find.text('I’m OK — end alert'),
          200,
          scrollable: find.byType(Scrollable).last,
        );
        expect(find.text('Show medical card'), findsOneWidget);
        expect(find.text('I’m OK — end alert'), findsOneWidget);
      },
    );
  }

  test('names who will be alerted', () {
    expect(whoWillBeAlerted(<String>['Mom']), 'Mom');
    expect(whoWillBeAlerted(<String>['Mom', 'Jordan']), 'Mom and Jordan');
    expect(
      whoWillBeAlerted(<String>['Mom', 'Jordan', 'Sam']),
      'Mom, Jordan and Sam',
    );
    expect(
      whoWillBeAlerted(<String>['Mom', 'Jordan', 'Sam', 'Lee']),
      'Mom, Jordan and 2 others',
    );
    expect(whoWillBeAlerted(<String>[' ']), 'your circle');
  });

  for (final bool sosOff in <bool>[false, true]) {
    testWidgets('reopens on SOS after two minutes away (SOS off=$sosOff)', (
      tester,
    ) async {
      await setUpShell(sosOff: sosOff);
      DateTime clock = DateTime(2026, 12, 1, 9);
      root.now = () => clock;
      root.currentIndex.value = AppTab.home;

      root.didChangeAppLifecycleState(AppLifecycleState.paused);
      clock = clock.add(const Duration(seconds: 30));
      root.didChangeAppLifecycleState(AppLifecycleState.resumed);
      expect(root.currentIndex.value, AppTab.home, reason: 'a quick switch');

      root.didChangeAppLifecycleState(AppLifecycleState.paused);
      clock = clock.add(RootViewModel.returnToSosAfter);
      root.didChangeAppLifecycleState(AppLifecycleState.resumed);
      expect(
        root.currentIndex.value,
        sosOff ? AppTab.home : AppTab.sos,
        reason: 'with SOS off there is no SOS button to reach for',
      );
    });
  }

  testWidgets('an active SOS keeps the screen on until it ends', (
    tester,
  ) async {
    final List<bool> calls = <bool>[];
    final Future<void> Function(bool) original = ScreenAwake.toggle;
    ScreenAwake.reset();
    ScreenAwake.toggle = (bool on) async => calls.add(on);
    addTearDown(() => ScreenAwake.toggle = original);

    await setUpShell(sosOff: false);
    sos.activeSos.value = AlertDto(
      id: 'sos-1',
      userId: 'user',
      type: AlertType.sos,
      status: AlertStatus.sent,
      createdAt: DateTime(2026, 12, 1, 9),
    );
    await tester.pump();
    expect(calls, <bool>[true]);
    sos.activeSos.value = null;
    await tester.pump();
    expect(calls, <bool>[true, false]);
  });

  testWidgets(
    'neumorphic SOS has a title row, a status pill and the disc caption',
    (tester) async {
      await setUpShell(sosOff: false);
      contacts.contacts.assignAll(<ContactDto>[_contact('a', 'Mom')]);
      await pumpSos(
        tester,
        theme: AppTheme.lightFor(AppDesignStyle.neumorphic),
      );
      expect(find.text('Connected · 1 in your Circle'), findsOneWidget);
      expect(find.text('Tap for help'), findsOneWidget);
      expect(find.byTooltip('Alert history'), findsOneWidget);
      expect(find.text('Tap to send SOS'), findsNothing);

      contacts.contacts.clear();
      await tester.pump();
      expect(find.text('Nobody to alert yet'), findsOneWidget);
      expect(find.text('Tap to record'), findsOneWidget);
    },
  );

  testWidgets('neumorphic SOS with nobody to alert warns once', (tester) async {
    await setUpShell(sosOff: false);
    await pumpSos(tester, theme: AppTheme.lightFor(AppDesignStyle.neumorphic));
    expect(
      find.text('No one will be notified. SOS will be recorded only.'),
      findsOneWidget,
    );
    expect(
      find.text('Add a contact and turn on their alerts so someone is told.'),
      findsOneWidget,
    );
    // The Safety setup card would say it again, so it is hidden.
    expect(find.text('No emergency contacts are set up.'), findsNothing);

    contacts.contacts.assignAll(<ContactDto>[_contact('a', 'Mom')]);
    await tester.pump();
    expect(find.text('SAFETY SETUP'), findsOneWidget);
  });

  testWidgets('neumorphic SOS fits at 200% text', (tester) async {
    await setUpShell(sosOff: false);
    contacts.contacts.assignAll(<ContactDto>[_contact('a', 'Mom')]);
    await pumpSos(
      tester,
      textScale: 2,
      theme: AppTheme.lightFor(AppDesignStyle.neumorphic),
    );
    expect(tester.takeException(), isNull);
  });
}
