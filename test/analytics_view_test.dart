import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seizure_app/core/dtos/seizure_log_dto.dart';
import 'package:seizure_app/core/themes/app_theme.dart';
import 'package:seizure_app/features/analytics/models/month_summary.dart';
import 'package:seizure_app/features/daily_log/widgets/daily_month_calendar.dart';

/// The Month view replaced the separate Insights screen. Its numbers are for
/// the month on screen, never a rolling 30 or 90 days.
void main() {
  SeizureLogDto log(
    String id,
    DateTime at, {
    int? seconds,
    bool rescue = false,
  }) => SeizureLogDto(
    id: id,
    userId: 'user',
    occurredAt: at,
    durationSeconds: seconds,
    rescueMedicationUsed: rescue,
  );

  group('MonthSummary', () {
    test('counts only the month on screen, in local time', () {
      final summary = MonthSummary([
        log('a', DateTime(2026, 10, 1, 0, 5), seconds: 60, rescue: true),
        log('b', DateTime(2026, 10, 31, 23, 50), seconds: 90),
        log('c', DateTime(2026, 10, 31, 23, 55)),
        log('d', DateTime(2026, 11, 1, 0, 1), seconds: 600, rescue: true),
        log('e', DateTime(2026, 9, 30, 23, 59), seconds: 600),
      ], DateTime(2026, 10));
      expect(summary.count, 3);
      expect(summary.durationCount, 2);
      expect(summary.averageSeconds, 75);
      expect(summary.rescueCount, 1);
      expect(summary.countsByDay, {1: 1, 31: 2});
      expect(summary.end, DateTime(2026, 10, 31));
    });

    test('has no average when no entry has a length', () {
      final summary = MonthSummary([
        log('a', DateTime(2026, 2, 3), seconds: 0),
      ], DateTime(2026, 2));
      expect(summary.count, 1);
      expect(summary.averageSeconds, isNull);
      expect(MonthSummary.clock(102), '1:42');
      expect(MonthSummary.clock(600), '10:00');
    });
  });

  for (final dark in [false, true]) {
    for (final scale in [1.0, 2.0, 3.0]) {
      testWidgets('month calendar width 280 dark=$dark scale=$scale', (
        tester,
      ) async {
        tester.view.physicalSize = const Size(280, 900);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        DateTime? picked;
        final today = DateTime(2026, 10, 21);
        await tester.pumpWidget(
          MaterialApp(
            theme: dark ? AppTheme.darkTheme : AppTheme.lightTheme,
            home: MediaQuery(
              data: MediaQueryData(
                size: const Size(280, 900),
                textScaler: TextScaler.linear(scale),
              ),
              child: Scaffold(
                body: SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: DailyMonthCalendar(
                    month: DateTime(2026, 10),
                    selectedDate: today,
                    today: today,
                    logs: [log('one', DateTime(2026, 10, 2, 8), seconds: 102)],
                    checkInDates: {DateTime(2026, 10, 2)},
                    onSelect: (date) => picked = date,
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        final cell = find.byWidgetPredicate(
          (w) =>
              w is Semantics &&
              w.properties.label ==
                  'Friday, October 2, 2026, 1 seizure, check-in saved',
        );
        expect(cell, findsOneWidget);
        await tester.ensureVisible(cell);
        await tester.tap(cell);
        expect(picked, DateTime(2026, 10, 2));
        // Days after today cannot be chosen.
        final future = find.byWidgetPredicate(
          (w) =>
              w is Semantics &&
              w.properties.label == 'Thursday, October 22, 2026',
        );
        expect(tester.widget<Semantics>(future).properties.enabled, isFalse);
        expect(find.byTooltip('Next month'), findsOneWidget);
      });
    }
  }
}
