// ignore_for_file: must_call_super
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:seizure_app/core/dtos/daily_log_dto.dart';
import 'package:seizure_app/core/dtos/seizure_log_dto.dart';
import 'package:seizure_app/core/enums/generic_screen_states.dart';
import 'package:seizure_app/core/services/app_mode_service.dart';
import 'package:seizure_app/core/services/firebase_collections_service.dart';
import 'package:seizure_app/features/cycle/view_models/cycle_view_model.dart';
import 'package:seizure_app/features/daily_log/daily_log_view.dart';
import 'package:seizure_app/features/daily_log/view_models/daily_log_view_model.dart';
import 'package:seizure_app/features/root/root_view.dart';
import 'package:seizure_app/features/seizure_log/view_models/seizure_log_view_model.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/neu_shot.dart';

class _Root extends RootViewModel {
  @override
  void onInit() {}
}

class _Logs extends SeizureLogViewModel {
  _Logs(super.store) : super(currentUid: () => 'owner');
  @override
  void onInit() {}
}

final DateTime _today = DateTime(2026, 11, 30);

/// The board's sample month: five seizures (one from SOS today) and
/// check-ins on most days before today.
Future<DailyLogViewModel> _fixture({bool sample = true}) async {
  final db = FakeFirebaseFirestore();
  await db.collection('users').doc('owner').set({'displayName': 'Sample'});
  final store = FirestoreService(db);
  SharedPreferences.setMockInitialValues({});
  Get.put(AppModeService(await SharedPreferences.getInstance()));
  Get.put<RootViewModel>(_Root());
  final List<SeizureLogDto> logs = sample
      ? <SeizureLogDto>[
          SeizureLogDto(
            id: 'e1',
            userId: 'owner',
            occurredAt: DateTime(2026, 11, 30, 8, 14),
            durationSeconds: 102,
            alertFired: true,
          ),
          SeizureLogDto(
            id: 'e2',
            userId: 'owner',
            occurredAt: DateTime(2026, 11, 27, 21, 40),
            durationSeconds: 75,
            seizureType: 'Focal aware',
            trigger: 'Stress',
          ),
          SeizureLogDto(
            id: 'e3',
            userId: 'owner',
            occurredAt: DateTime(2026, 11, 21, 6, 5),
            durationSeconds: 140,
            seizureType: 'Tonic-clonic',
            rescueMedicationUsed: true,
            trigger: 'Poor sleep',
          ),
          SeizureLogDto(
            id: 'e4',
            userId: 'owner',
            occurredAt: DateTime(2026, 11, 12, 14, 30),
            durationSeconds: 50,
            seizureType: 'Focal aware',
          ),
          SeizureLogDto(
            id: 'e5',
            userId: 'owner',
            occurredAt: DateTime(2026, 11, 3, 19, 10),
            durationSeconds: 90,
            seizureType: 'Focal impaired',
            trigger: 'Missed dose',
          ),
        ]
      : <SeizureLogDto>[];
  if (sample) {
    final Set<int> seizureDays = logs.map((e) => e.occurredAt.day).toSet();
    for (int d = 1; d <= 29; d++) {
      if ((d * 7) % 10 >= 7) continue;
      await store.saveDailyLog(
        'owner',
        DailyLogDto(
          date: DateTime(2026, 11, d),
          sleepMinutes: (6 + d % 3) * 60,
          sleepQuality: const ['poor', 'fair', 'good'][d % 3],
          mood: const ['low', 'neutral', 'good'][(d + 1) % 3],
          stress: d % 4 == 0 ? 'moderate' : 'low',
          noSeizuresReported: !seizureDays.contains(d),
        ),
      );
    }
  }
  final daily = DailyLogViewModel(
    store,
    currentUid: () => 'owner',
    clock: () => _today,
  );
  Get.put(daily);
  await daily.load();
  final seizures = Get.put<SeizureLogViewModel>(_Logs(store));
  seizures.screenState.value = GenericScreenStates.loaded;
  seizures.logs.addAll(logs);
  final cycle = CycleViewModel(
    store,
    currentUid: () => 'owner',
    clock: () => _today,
  );
  Get.put(cycle);
  await cycle.load();
  return daily;
}

/// The Daily log tab under a 44 dp status bar, as on the board.
Widget _screen({double scale = 1}) => Builder(
  builder: (BuildContext context) => MediaQuery(
    data: MediaQuery.of(context).copyWith(
      padding: const EdgeInsets.only(top: 44),
      textScaler: TextScaler.linear(scale),
    ),
    child: const Scaffold(body: SafeArea(child: DailyLogView())),
  ),
);

const Size _tall = Size(390, 1900);

void main() {
  setUp(() => Get.testMode = true);
  tearDown(Get.reset);

  for (final bool dark in <bool>[false, true]) {
    testWidgets('daily log week (dark=$dark)', (tester) async {
      if (!neuShotsEnabled) return;
      await _fixture();
      await neuShot(tester, 'dailylog-week', _screen(), dark: dark);
    });

    testWidgets('daily log week, full page (dark=$dark)', (tester) async {
      if (!neuShotsEnabled) return;
      await _fixture();
      await neuShot(
        tester,
        'dailylog-week-full',
        _screen(),
        dark: dark,
        size: _tall,
      );
    });

    testWidgets('daily log month (dark=$dark)', (tester) async {
      if (!neuShotsEnabled) return;
      final daily = await _fixture();
      daily.setMonthView(true);
      await neuShot(
        tester,
        'dailylog-month',
        _screen(),
        dark: dark,
        size: _tall,
      );
    });

    testWidgets('daily log day with a check-in (dark=$dark)', (tester) async {
      if (!neuShotsEnabled) return;
      final daily = await _fixture();
      await daily.selectDate(DateTime(2026, 11, 28));
      await neuShot(
        tester,
        'dailylog-checkin',
        _screen(),
        dark: dark,
        size: _tall,
        before: (tester) async {
          await tester.tap(find.text('+ Add a note'));
          await tester.pumpAndSettle();
        },
      );
    });

    testWidgets('daily log empty (dark=$dark)', (tester) async {
      if (!neuShotsEnabled) return;
      await _fixture(sample: false);
      await neuShot(
        tester,
        'dailylog-empty',
        _screen(),
        dark: dark,
        size: _tall,
      );
    });

    testWidgets('log sheet (dark=$dark)', (tester) async {
      if (!neuShotsEnabled) return;
      await _fixture();
      await neuShot(
        tester,
        'dailylog-log-sheet',
        _screen(),
        dark: dark,
        before: (tester) async {
          await tester.tap(find.text('+ Log a seizure'));
          await tester.pumpAndSettle();
        },
      );
    });

    testWidgets('edit SOS entry sheet (dark=$dark)', (tester) async {
      if (!neuShotsEnabled) return;
      await _fixture();
      await neuShot(
        tester,
        'dailylog-edit-sheet',
        _screen(),
        dark: dark,
        size: const Size(390, 1300),
        before: (tester) async {
          await tester.tap(find.text('Add details'));
          await tester.pumpAndSettle();
          await tester.tap(find.text('+ Triggers and notes'));
          await tester.pumpAndSettle();
          Finder inSheet(String text) => find.descendant(
            of: find.byType(BottomSheet),
            matching: find.text(text),
          );
          await tester.tap(inSheet('Stress'));
          await tester.tap(inSheet('Tonic-clonic'));
          await tester.pumpAndSettle();
        },
      );
    });

    testWidgets('delete confirmation (dark=$dark)', (tester) async {
      if (!neuShotsEnabled) return;
      await _fixture();
      await neuShot(
        tester,
        'dailylog-delete-confirm',
        _screen(),
        dark: dark,
        before: (tester) async {
          await tester.tap(find.text('Add details'));
          await tester.pumpAndSettle();
          await tester.ensureVisible(find.text('Remove entry'));
          await tester.tap(find.text('Remove entry'));
          await tester.pumpAndSettle();
        },
      );
    });

    testWidgets('report sheet (dark=$dark)', (tester) async {
      if (!neuShotsEnabled) return;
      await _fixture();
      await neuShot(
        tester,
        'dailylog-report-sheet',
        _screen(),
        dark: dark,
        before: (tester) async {
          await tester.tap(find.byKey(const ValueKey('daily-report')));
          await tester.pumpAndSettle();
        },
      );
    });
  }

  testWidgets('daily log at 200% text', (tester) async {
    if (!neuShotsEnabled) return;
    await _fixture();
    await neuShot(
      tester,
      'dailylog-week-200',
      _screen(scale: 2),
      size: const Size(390, 2600),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('month at 200% text', (tester) async {
    if (!neuShotsEnabled) return;
    final daily = await _fixture();
    daily.setMonthView(true);
    await neuShot(
      tester,
      'dailylog-month-200',
      _screen(scale: 2),
      size: const Size(390, 1600),
    );
    expect(tester.takeException(), isNull);
  });
}
