import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seizure_app/core/dtos/seizure_log_dto.dart';
import 'package:seizure_app/core/themes/app_theme.dart';
import 'package:seizure_app/features/seizure_log/widgets/add_seizure_log_bottom_sheet.dart';

/// What the log sheet hands to the view model.
class Saved {
  String? id;
  DateTime? occurredAt;
  int? durationSeconds;
  String? trigger, notes, seizureType, aura, severity, awareness, location;
  int? recoveryMinutes;
  bool rescue = false;
  bool alertFired = false;
  int saves = 0;
}

void main() {
  late Saved saved;
  Future<bool> save({
    String? id,
    required DateTime occurredAt,
    int? durationSeconds,
    String? location,
    String? trigger,
    String? notes,
    String? seizureType,
    String? aura,
    String? severity,
    String? awareness,
    String? injuries,
    int? recoveryMinutes,
    bool rescueMedicationUsed = false,
    bool alertFired = false,
  }) async {
    saved
      ..id = id
      ..occurredAt = occurredAt
      ..durationSeconds = durationSeconds
      ..location = location
      ..trigger = trigger
      ..notes = notes
      ..seizureType = seizureType
      ..aura = aura
      ..severity = severity
      ..awareness = awareness
      ..recoveryMinutes = recoveryMinutes
      ..rescue = rescueMedicationUsed
      ..alertFired = alertFired
      ..saves += 1;
    return true;
  }

  setUp(() => saved = Saved());

  Future<void> open(
    WidgetTester tester, {
    SeizureLogDto? log,
    DateTime? start,
    int? sosDraftSeconds,
  }) async {
    tester.view.physicalSize = const Size(400, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: AddSeizureLogBottomSheet(
            onAdd: save,
            onUpdate: save,
            existingLog: log,
            initialOccurredAt: start,
            sosDraftSeconds: sosDraftSeconds,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> tapText(WidgetTester tester, String text) async {
    await tester.ensureVisible(find.text(text));
    await tester.tap(find.text(text));
    await tester.pumpAndSettle();
  }

  testWidgets('a new entry saves its start time, length, type and rescue '
      'medication; the rest waits behind the disclosure', (tester) async {
    final start = DateTime(2026, 10, 22, 21, 40);
    await open(tester, start: start);
    expect(find.text('Possible triggers'), findsNothing);
    expect(find.text('Severity'), findsNothing);
    await tester.tap(find.byTooltip('Increase minutes'));
    await tester.tap(find.byTooltip('Increase seconds'));
    await tester.pump();
    await tapText(tester, 'Focal aware');
    await tapText(tester, 'Rescue medication used');
    await tapText(tester, '+ Triggers and notes');
    await tapText(tester, 'Stress');
    await tapText(tester, 'Save seizure');
    expect(saved.saves, 1);
    expect(saved.occurredAt, start);
    expect(saved.durationSeconds, 61);
    expect(saved.seizureType, 'Focal aware');
    expect(saved.rescue, isTrue);
    expect(saved.trigger, 'Stress');
    expect(saved.severity, isNull);
  });

  testWidgets('editing keeps details the sheet no longer asks for', (
    tester,
  ) async {
    final log = SeizureLogDto(
      id: 'old',
      userId: 'user',
      occurredAt: DateTime(2026, 10, 19, 6, 5),
      durationSeconds: 140,
      seizureType: 'Tonic',
      severity: 'Moderate',
      awareness: 'Impaired',
      aura: 'Fictional aura',
      recoveryMinutes: 15,
      location: 'Kitchen',
      trigger: 'Poor sleep, Fictional trigger',
      notes: 'Fictional note',
    );
    await open(tester, log: log);
    // Kept details are shown so they stay editable.
    expect(find.text('Also recorded'), findsOneWidget);
    expect(find.text('Moderate'), findsOneWidget);
    expect(find.text('Tonic'), findsOneWidget);
    await tester.tap(find.byTooltip('Decrease seconds'));
    await tester.pump();
    await tapText(tester, 'Save changes');
    expect(saved.id, 'old');
    expect(saved.occurredAt, log.occurredAt);
    expect(saved.durationSeconds, 139);
    expect(saved.seizureType, 'Tonic');
    expect(saved.severity, 'Moderate');
    expect(saved.awareness, 'Impaired');
    expect(saved.aura, 'Fictional aura');
    expect(saved.recoveryMinutes, 15);
    expect(saved.location, 'Kitchen');
    expect(saved.trigger, 'Poor sleep, Fictional trigger');
    expect(saved.notes, 'Fictional note');
  });

  testWidgets('editing an entry with only a hidden detail keeps it', (
    tester,
  ) async {
    await open(
      tester,
      log: SeizureLogDto(
        id: 'old',
        userId: 'user',
        occurredAt: DateTime(2026, 10, 19, 6, 5),
        severity: 'Severe',
      ),
    );
    await tapText(tester, 'Save changes');
    expect(saved.severity, 'Severe');
    expect(saved.durationSeconds, isNull);
  });

  testWidgets('an SOS entry is pre-filled with the SOS timer length', (
    tester,
  ) async {
    await open(
      tester,
      log: SeizureLogDto(
        id: 'sos',
        userId: 'user',
        occurredAt: DateTime(2026, 10, 23, 8, 14),
        alertFired: true,
      ),
      sosDraftSeconds: 102,
    );
    expect(find.textContaining('Started from your SOS'), findsOneWidget);
    await tapText(tester, 'Save changes');
    expect(saved.durationSeconds, 102);
    expect(saved.alertFired, isTrue);
  });
}
