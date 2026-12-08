import 'package:seizure_app/core/widgets/neu/neu.dart';
import 'package:seizure_app/core/dtos/alert_dto.dart';
import 'package:seizure_app/core/dtos/result_dto.dart';
import 'package:seizure_app/features/daily_log/widgets/daily_check_in_card.dart';
import 'package:seizure_app/features/daily_log/widgets/daily_week_selector.dart';
// ignore_for_file: must_call_super
import 'dart:io';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:seizure_app/core/services/app_mode_service.dart';
import 'package:seizure_app/features/root/root_view.dart';
import 'dart:ui' as ui;
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:seizure_app/core/dtos/daily_log_dto.dart';
import 'package:seizure_app/core/dtos/seizure_log_dto.dart';
import 'package:seizure_app/core/enums/generic_screen_states.dart';
import 'package:seizure_app/core/services/firebase_collections_service.dart';
import 'package:seizure_app/core/themes/app_theme.dart';
import 'package:seizure_app/features/daily_log/daily_log_view.dart';
import 'package:seizure_app/features/daily_log/view_models/daily_log_view_model.dart';
import 'package:seizure_app/features/cycle/view_models/cycle_view_model.dart';
import 'package:seizure_app/features/cycle/widgets/cycle_entry_editor.dart';
import 'package:seizure_app/features/seizure_log/widgets/add_seizure_log_bottom_sheet.dart';
import 'package:seizure_app/features/seizure_log/view_models/seizure_log_view_model.dart';
import 'package:seizure_app/core/dtos/cycle_tracking_dto.dart';

class PreviewRoot extends RootViewModel {
  @override
  void onInit() {}
}

class Logs extends SeizureLogViewModel {
  Logs(super.store) : super(currentUid: () => 'owner');
  @override
  void onInit() {}
}

/// Saves fail while [failing] is true, as they do offline.
class FlakyStore extends FirestoreService {
  FlakyStore(super.db);
  bool failing = false;
  @override
  Future<ResultDto<DailyLogDto>> saveDailyLog(
    String uid,
    DailyLogDto entry, {
    DailyLogDto? expected,
  }) async => failing
      ? ResultDto.failure('Offline')
      : super.saveDailyLog(uid, entry, expected: expected);
}

late FlakyStore store;

Future<DailyLogViewModel> fixture({
  bool populated = false,
  bool cycle = false,
  List<SeizureLogDto> logs = const [],
}) async {
  final db = FakeFirebaseFirestore();
  await db.collection('users').doc('owner').set({
    'displayName': 'Fictional sample',
  });
  store = FlakyStore(db);
  SharedPreferences.setMockInitialValues({});
  Get.put(AppModeService(await SharedPreferences.getInstance()));
  Get.put<RootViewModel>(PreviewRoot());
  final today = DateTime(2026, 10, 23);
  if (populated) {
    await store.saveDailyLog(
      'owner',
      DailyLogDto(
        date: today,
        sleepMinutes: 450,
        sleepQuality: 'fair',
        mood: 'neutral',
        stress: 'moderate',
        notes: 'Fictional demonstration entry',
      ),
    );
  }
  final daily = DailyLogViewModel(
    store,
    currentUid: () => 'owner',
    clock: () => today,
  );
  Get.put(daily);
  await daily.load();
  final seizures = Get.put<SeizureLogViewModel>(Logs(store));
  seizures.screenState.value = GenericScreenStates.loaded;
  if (populated) {
    seizures.logs.add(
      SeizureLogDto(
        id: 'sample',
        userId: 'owner',
        occurredAt: DateTime(2026, 10, 23, 8, 15),
        durationSeconds: 45,
        seizureType: 'Tonic',
      ),
    );
  }
  seizures.logs.addAll(logs);
  if (cycle) {
    final vm = CycleViewModel(
      store,
      currentUid: () => 'owner',
      clock: () => today,
    );
    await vm.load();
    Get.put(vm);
    await vm.load();
    await vm.setEnabled(true);
    await vm.save(
      CycleEntryDto(
        id: 'period',
        start: DateTime(2026, 10, 20),
        flow: CycleFlow.light,
      ),
    );
  }
  return daily;
}

Widget app({bool dark = false, double scale = 1, Widget? child}) =>
    GetMaterialApp(
      debugShowCheckedModeBanner: false,
      theme: dark ? AppTheme.darkTheme : AppTheme.lightTheme,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(textScaler: TextScaler.linear(scale)),
        child: child!,
      ),
      home: Scaffold(body: SafeArea(child: child ?? const DailyLogView())),
    );
Future<void> reveal(WidgetTester tester, Finder finder) async {
  await tester.scrollUntilVisible(
    finder,
    250,
    maxScrolls: 90,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
}

Finder option(String scale, String label) => find.descendant(
  of: find.byKey(ValueKey('scale-$scale')),
  matching: find.text(label),
);

Finder cell(String label) => find.byWidgetPredicate(
  (widget) => widget is Semantics && widget.properties.label == label,
);

/// Lets the check-in's debounce run and the save land.
Future<void> settleSave(WidgetTester tester) async {
  await tester.pump(DailyCheckInCard.debounce + const Duration(seconds: 1));
  await tester.pumpAndSettle();
}

void main() {
  setUp(() {
    Get.testMode = true;
  });
  tearDown(Get.reset);

  testWidgets('check-in autosaves without a Save button and clearing an option '
      'stores null', (tester) async {
    final vm = await fixture();
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    expect(find.text('Save daily entry'), findsNothing);
    expect(find.text('Not recorded'), findsNothing);
    expect(find.text('Optional'), findsOneWidget);
    await reveal(tester, find.byTooltip('More sleep'));
    await tester.tap(find.byTooltip('More sleep'));
    await reveal(tester, option('Mood', 'Good'));
    await tester.tap(option('Mood', 'Good'));
    await tester.pump();
    expect(find.text('Saving…'), findsOneWidget);
    await settleSave(tester);
    expect(vm.entry.value!.sleepMinutes, 420);
    expect(vm.entry.value!.mood, 'good');
    expect(find.text('Saved'), findsOneWidget);

    // Tapping the chosen option clears it; nothing else is stored instead.
    await tester.tap(option('Mood', 'Good'));
    await settleSave(tester);
    expect(vm.entry.value!.mood, isNull);
    final stored = await store.getDailyLog('owner', vm.today);
    expect(stored.data!.mood, isNull);
    expect(stored.data!.sleepMinutes, 420);
    expect(tester.takeException(), isNull);
  });

  testWidgets('changing the day saves first; a failed save offers a retry and '
      'asks before it is dropped', (tester) async {
    final vm = await fixture();
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    await reveal(tester, option('Stress', 'High'));
    await tester.tap(option('Stress', 'High'));
    expect(await vm.selectDate(DateTime(2026, 10, 22)), true);
    await tester.pumpAndSettle();
    expect(find.text('Discard daily changes?'), findsNothing);
    expect(
      (await store.getDailyLog('owner', DateTime(2026, 10, 23))).data!.stress,
      'high',
    );

    store.failing = true;
    await reveal(tester, option('Stress', 'Low'));
    await tester.tap(option('Stress', 'Low'));
    await settleSave(tester);
    expect(find.text('Not saved'), findsOneWidget);
    expect(find.text('Retry'), findsOneWidget);
    final change = vm.selectDate(DateTime(2026, 10, 21));
    await tester.pumpAndSettle();
    expect(find.text('Discard daily changes?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(await change, false);
    expect(vm.selectedDate.value, DateTime(2026, 10, 22));

    store.failing = false;
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(
      (await store.getDailyLog('owner', DateTime(2026, 10, 22))).data!.stress,
      'low',
    );
    expect(find.text('Saved'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('"No seizures this day" shows only on days with no entries and '
      'clears itself when a seizure is logged', (tester) async {
    final vm = await fixture(populated: true);
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    expect(find.text('No seizures this day'), findsNothing);

    await vm.selectDate(DateTime(2026, 10, 22));
    await tester.pumpAndSettle();
    await reveal(tester, find.text('No seizures this day'));
    await tester.tap(find.text('No seizures this day'));
    await settleSave(tester);
    expect(vm.entry.value!.noSeizuresReported, true);

    Get.find<SeizureLogViewModel>().logs.add(
      SeizureLogDto(
        id: 'late',
        userId: 'owner',
        occurredAt: DateTime(2026, 10, 22, 21),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('No seizures this day'), findsNothing);
    // It was the check-in's only detail, so the check-in goes.
    expect(
      (await store.getDailyLog('owner', DateTime(2026, 10, 22))).data,
      isNull,
    );
    expect(vm.entry.value, isNull);
    expect(tester.takeException(), isNull);
  });

  testWidgets('removing the check-in is confirmed and keeps seizures', (
    tester,
  ) async {
    final vm = await fixture(populated: true);
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    await reveal(tester, find.text('Remove check-in'));
    await tester.tap(find.text('Remove check-in'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(vm.entry.value, isNotNull);
    await tester.tap(find.text('Remove check-in'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Remove'));
    await tester.pumpAndSettle();
    expect(vm.entry.value, isNull);
    expect(Get.find<SeizureLogViewModel>().logs, hasLength(1));
    expect(tester.takeException(), isNull);
  });

  testWidgets('week cells mark seizures and saved check-ins', (tester) async {
    await fixture(populated: true);
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    expect(
      cell('Friday, October 23, 2026, 1 seizure, check-in saved'),
      findsOneWidget,
    );
    expect(cell('Thursday, October 22, 2026'), findsOneWidget);
    expect(find.byKey(const ValueKey('marker-seizure')), findsOneWidget);
    expect(find.byKey(const ValueKey('marker-check-in')), findsOneWidget);
    expect(find.text('No seizure logged for this day.'), findsNothing);
    await tester.tap(cell('Thursday, October 22, 2026'));
    await tester.pumpAndSettle();
    expect(find.text('No seizure logged for this day.'), findsOneWidget);
    expect(find.text('Seizure-free'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('month view stats match the month on screen', (tester) async {
    tester.view.physicalSize = const Size(430, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final vm = await fixture(
      logs: [
        SeizureLogDto(
          id: 'a',
          userId: 'owner',
          occurredAt: DateTime(2026, 10, 3, 9),
          durationSeconds: 60,
          rescueMedicationUsed: true,
        ),
        SeizureLogDto(
          id: 'b',
          userId: 'owner',
          occurredAt: DateTime(2026, 10, 20, 9),
          durationSeconds: 120,
        ),
        SeizureLogDto(
          id: 'c',
          userId: 'owner',
          occurredAt: DateTime(2026, 9, 12, 9),
          durationSeconds: 600,
        ),
      ],
    );
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Month'));
    await tester.pumpAndSettle();
    Finder stat(String key, String value) => find.descendant(
      of: find.byKey(ValueKey('month-stat-$key')),
      matching: find.text(value),
    );
    expect(find.text('October 2026'), findsOneWidget);
    expect(stat('seizures', '2'), findsOneWidget);
    expect(stat('average', '1:30'), findsOneWidget);
    expect(stat('rescue', '1'), findsOneWidget);
    expect(find.byTooltip('Next month'), findsOneWidget);

    await tester.tap(find.byTooltip('Previous month'));
    await tester.pumpAndSettle();
    expect(find.text('September 2026'), findsOneWidget);
    expect(stat('seizures', '1'), findsOneWidget);
    expect(stat('average', '10:00'), findsOneWidget);
    expect(stat('rescue', '0'), findsOneWidget);

    // Choosing a day in the month opens that day below.
    await tester.tap(cell('Saturday, September 12, 2026, 1 seizure'));
    await tester.pumpAndSettle();
    expect(vm.selectedDate.value, DateTime(2026, 9, 12));
    expect(vm.showMonth.value, true);
    expect(
      tester.widget<Text>(find.byKey(const ValueKey('daily-day-title'))).data,
      'Sat, Sep 12',
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('Log a seizure opens the sheet on the selected day', (
    tester,
  ) async {
    final vm = await fixture();
    await vm.selectDate(DateTime(2026, 10, 22));
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    await reveal(tester, find.text('+ Log a seizure'));
    await tester.tap(find.text('+ Log a seizure'));
    await tester.pumpAndSettle();
    final sheet = tester.widget<AddSeizureLogBottomSheet>(
      find.byType(AddSeizureLogBottomSheet),
    );
    expect(sheet.initialOccurredAt!.day, 22);
    expect(sheet.existingLog, isNull);
    // Only the four essentials up front.
    expect(find.text('Possible triggers'), findsNothing);
    expect(find.text('+ Triggers and notes'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('an SOS entry opens as a FROM SOS draft with the timer length', (
    tester,
  ) async {
    await fixture(
      logs: [
        SeizureLogDto(
          id: 'sos-entry',
          userId: 'owner',
          occurredAt: DateTime(2026, 10, 23, 8, 14),
          alertFired: true,
        ),
      ],
    );
    final seizures = Get.find<SeizureLogViewModel>();
    await store.createAlert(
      AlertDto(
        id: 'sos',
        userId: 'owner',
        type: AlertType.sos,
        status: AlertStatus.resolved,
        createdAt: DateTime(2026, 10, 23, 8, 14, 1),
        resolvedAt: DateTime(2026, 10, 23, 8, 15, 43),
      ),
    );
    seizures.sosAlerts.assignAll(await store.watchRecentAlerts('owner').first);
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    expect(find.text('From SOS'), findsOneWidget);
    expect(find.text('Add details'), findsOneWidget);
    expect(find.textContaining('SOS timer 1:42'), findsOneWidget);
    await tester.tap(find.text('Add details'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Started from your SOS'), findsOneWidget);
    final sheet = tester.widget<AddSeizureLogBottomSheet>(
      find.byType(AddSeizureLogBottomSheet),
    );
    expect(sheet.sosDraftSeconds, 102);
    expect(find.text('Remove entry'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Report opens the sheet with 30 and 90 day periods', (
    tester,
  ) async {
    await fixture(populated: true, cycle: true);
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Share clinical report'));
    await tester.pumpAndSettle();
    expect(find.text('Share a report'), findsOneWidget);
    expect(find.text('Last 30 days'), findsOneWidget);
    expect(find.text('Last 90 days'), findsOneWidget);
    expect(
      find.text('Check-ins stay private and are left out'),
      findsOneWidget,
    );
    expect(find.textContaining('cannot be recalled'), findsOneWidget);
    expect(find.byIcon(Icons.more_vert), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('week swipes snap seven days and stay within the current week', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(430, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final vm = await fixture();
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    final pager = find.byKey(const ValueKey('daily-week-pages'));
    await tester.drag(pager, const Offset(350, 0));
    await tester.pumpAndSettle();
    expect(vm.selectedDate.value, DateTime(2026, 10, 16));
    final controller = tester.widget<PageView>(pager).controller!;
    expect(controller.page, closeTo(controller.page!.roundToDouble(), 0.001));
    await tester.drag(pager, const Offset(-350, 0));
    await tester.pumpAndSettle();
    expect(vm.selectedDate.value, DateTime(2026, 10, 23));
    await tester.drag(pager, const Offset(-350, 0));
    await tester.pumpAndSettle();
    expect(vm.selectedDate.value, DateTime(2026, 10, 23));
    expect(
      tester
          .widget<NeuIconButton>(
            find.byWidgetPredicate(
              (widget) =>
                  widget is NeuIconButton && widget.tooltip == 'Next week',
            ),
          )
          .onPressed,
      isNull,
    );
    await vm.selectDate(DateTime(2025, 12, 31));
    await tester.pumpAndSettle();
    await tester.drag(pager, const Offset(-350, 0));
    await tester.pumpAndSettle();
    expect(vm.selectedDate.value, DateTime(2026, 1, 7));
    expect(tester.takeException(), isNull);
  });

  testWidgets('a cancelled week swipe after a failed save snaps back and keeps '
      'the change', (tester) async {
    tester.view.physicalSize = const Size(430, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final vm = await fixture();
    store.failing = true;
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    await reveal(tester, find.byTooltip('More sleep'));
    await tester.tap(find.byTooltip('More sleep'));
    await tester.drag(find.byType(ListView).first, const Offset(0, 1500));
    await tester.pumpAndSettle();
    final pager = find.byKey(const ValueKey('daily-week-pages'));
    final originalPage = tester.widget<PageView>(pager).controller!.page!;
    await tester.drag(pager, const Offset(350, 0));
    await tester.pumpAndSettle();
    expect(find.text('Discard daily changes?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(vm.selectedDate.value, DateTime(2026, 10, 23));
    expect(
      tester.widget<PageView>(pager).controller!.page,
      closeTo(originalPage, 0.001),
    );
    expect(
      tester.widget<Text>(find.byKey(const ValueKey('sleep-hours'))).data,
      '7',
    );
    await tester.tap(find.byTooltip('Previous week'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Discard'));
    await tester.pumpAndSettle();
    expect(vm.selectedDate.value, DateTime(2026, 10, 16));
    expect(tester.takeException(), isNull);
  });

  testWidgets('the note stays reachable above the keyboard and inset', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(280, 800);
    tester.view.devicePixelRatio = 1;
    tester.view.viewPadding = const FakeViewPadding(bottom: 48);
    tester.view.padding = const FakeViewPadding(bottom: 48);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetViewPadding);
    addTearDown(tester.view.resetPadding);
    addTearDown(tester.view.resetViewInsets);
    final vm = await fixture();
    await tester.pumpWidget(app(scale: 3));
    await tester.pumpAndSettle();
    await reveal(tester, find.text('+ Add a note'));
    await tester.tap(find.text('+ Add a note'));
    await tester.pumpAndSettle();
    final note = find.byType(TextField).last;
    await tester.enterText(note, 'Fictional daily note');
    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
    await tester.pumpAndSettle();
    await reveal(tester, note);
    expect(note.hitTestable(), findsOneWidget);
    expect(tester.getTopLeft(note).dy, lessThan(500 - 48));
    await settleSave(tester);
    expect(vm.entry.value!.notes, 'Fictional daily note');
    expect(tester.takeException(), isNull);
  });

  test(
    'week boundaries use civil Mondays across year and leap-day boundaries',
    () {
      expect(dailyWeekStart(DateTime(2026, 1, 1)), DateTime(2025, 12, 29));
      expect(dailyWeekStart(DateTime(2024, 2, 29)), DateTime(2024, 2, 26));
      expect(dailyWeekStart(DateTime(1900, 1, 1)), DateTime(1900, 1, 1));
    },
  );

  testWidgets('optional cycle editor starts on the selected date', (
    tester,
  ) async {
    final vm = await fixture(cycle: true);
    await vm.selectDate(DateTime(2026, 10, 18));
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    await reveal(tester, find.text('Add period / spotting'));
    await tester.tap(find.text('Add period / spotting'));
    await tester.pumpAndSettle();
    final editor = tester.widget<CycleEntryEditor>(
      find.byType(CycleEntryEditor),
    );
    expect(editor.initialDate, DateTime(2026, 10, 18));
    expect(tester.takeException(), isNull);
  });

  for (final dark in [false, true]) {
    for (final scale in [1.0, 2.0, 3.0]) {
      testWidgets('week, month and day at width 280 scale=$scale dark=$dark', (
        tester,
      ) async {
        tester.view.physicalSize = const Size(280, 800);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        await fixture(populated: true, cycle: true);
        await tester.pumpWidget(app(dark: dark, scale: scale));
        await tester.pumpAndSettle();
        await reveal(tester, find.textContaining('Saves as you go'));
        expect(tester.takeException(), isNull);
        Get.find<DailyLogViewModel>().setMonthView(true);
        await tester.pumpAndSettle();
        await tester.drag(find.byType(ListView).first, const Offset(0, 8000));
        await tester.pumpAndSettle();
        await reveal(tester, find.text('Period'));
        expect(tester.takeException(), isNull);
        await reveal(tester, find.textContaining('Saves as you go'));
        expect(tester.takeException(), isNull);
      });
    }
  }

  for (final dark in [false, true]) {
    testWidgets('capture daily log dark=$dark', (tester) async {
      if (!const bool.fromEnvironment('DAILY_PREVIEW')) {
        return;
      }
      tester.view.physicalSize = const Size(430, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await fixture(populated: true, cycle: true);
      await tester.runAsync(() async {
        await (FontLoader('RedHatDisplay')
              ..addFont(
                rootBundle.load('assets/fonts/RedHatDisplay-Regular.ttf'),
              )
              ..addFont(
                rootBundle.load('assets/fonts/RedHatDisplay-SemiBold.ttf'),
              )
              ..addFont(rootBundle.load('assets/fonts/RedHatDisplay-Bold.ttf')))
            .load();
        await (FontLoader(
          'Doto',
        )..addFont(rootBundle.load('assets/fonts/Doto-Variable.ttf'))).load();
        await (FontLoader(
          'MaterialIcons',
        )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
      });
      final key = GlobalKey();
      Future<void> capture(String name) async => tester.runAsync(() async {
        final image =
            await (key.currentContext!.findRenderObject()!
                    as RenderRepaintBoundary)
                .toImage(pixelRatio: 3);
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        await File(
          'docs/design/$name-${dark ? 'dark' : 'light'}.png',
        ).writeAsBytes(bytes!.buffer.asUint8List());
        image.dispose();
      });
      await tester.pumpWidget(
        RepaintBoundary(
          key: key,
          child: app(dark: dark),
        ),
      );
      await tester.pumpAndSettle();
      await capture('daily-log-week');
      Get.find<DailyLogViewModel>().setMonthView(true);
      await tester.pumpAndSettle();
      await capture('daily-log-month');
      expect(tester.takeException(), isNull);
    });
  }
}
