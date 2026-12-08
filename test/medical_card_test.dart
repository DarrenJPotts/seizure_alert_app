import 'package:seizure_app/core/widgets/settings/neu_settings.dart';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:share_plus/share_plus.dart';
import 'package:seizure_app/core/dtos/user_dto.dart';
import 'package:seizure_app/core/themes/app_theme.dart';
import 'package:seizure_app/features/medical_card/medical_card_sheet.dart';
import 'package:seizure_app/features/medical_card/models/medical_card_data.dart';

UserDto sample() => UserDto(
  uid: 'private-uid',
  email: 'private@example.test',
  phone: 'private-phone',
  fcmToken: 'private-token',
  displayName: 'Alex Morgan',
  bloodType: 'O+',
  seizureType: 'Tonic-clonic',
  medications: ['Lamotrigine'],
  emergencyNote: 'Do not restrain. Time the seizure.',
);

Future<bool> _save({
  String? bloodType,
  String? seizureType,
  String? emergencyNote,
}) async => true;

/// The sheet's own scroll view (text fields have scrollables too).
Finder sheetScroll() => find.byType(Scrollable).first;

Finder shareButton() => find.ancestor(
  of: find.text('Share a copy'),
  matching: find.byType(NeuActionButton),
);

Widget app({
  bool dark = false,
  double scale = 1,
  Future<ShareResult> Function(ShareParams)? share,
  SaveMedicalCardCallback onSave = _save,
}) => MaterialApp(
  debugShowCheckedModeBanner: false,
  theme: dark ? AppTheme.darkTheme : AppTheme.lightTheme,
  builder: (context, child) => MediaQuery(
    data: MediaQuery.of(context).copyWith(
      textScaler: TextScaler.linear(scale),
      viewPadding: const EdgeInsets.only(bottom: 48),
      padding: const EdgeInsets.only(bottom: 48),
    ),
    child: child!,
  ),
  home: Scaffold(
    body: MedicalCardSheet(user: sample(), onSave: onSave, share: share),
  ),
);
void main() {
  test('only allowlisted selected fields reach the share payload', () {
    final data = MedicalCardData(sample());
    final text = data.shareText({
      MedicalCardField.name,
      MedicalCardField.bloodType,
    });
    expect(text, contains('Alex Morgan'));
    expect(text, contains('O+'));
    for (final hidden in [
      'private',
      'Lamotrigine',
      'Tonic-clonic',
      'Do not restrain',
    ]) {
      expect(text, isNot(contains(hidden)));
    }
    expect(data.selected({}), isEmpty);
  });
  testWidgets(
    'exclusions affect both preview and sharing; cancellation does not share',
    (tester) async {
      ShareParams? sent;
      await tester.pumpWidget(
        app(
          share: (params) async {
            sent = params;
            return const ShareResult('', ShareResultStatus.success);
          },
        ),
      );
      expect(find.textContaining('Lamotrigine'), findsOneWidget);
      for (final label in ['Medications', 'Emergency note']) {
        final box = find.widgetWithText(NeuToggleChip, label);
        await tester.scrollUntilVisible(box, 150, scrollable: sheetScroll());
        await tester.tap(box);
        await tester.pump();
      }
      expect(find.textContaining('Lamotrigine'), findsNothing);
      await tester.scrollUntilVisible(
        find.text('Share a copy'),
        150,
        scrollable: sheetScroll(),
      );
      await tester.tap(find.text('Share a copy'));
      await tester.pumpAndSettle();
      expect(sent, isNull);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(sent, isNull);
      await tester.tap(find.text('Share a copy'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Share').last);
      await tester.pumpAndSettle();
      expect(sent!.text, contains('Alex Morgan'));
      expect(sent!.text, isNot(contains('Lamotrigine')));
      expect(sent!.text, isNot(contains('Do not restrain')));
      expect(sent!.files, isNull);
      expect(sent!.uri, isNull);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets('edits update the preview and save only card fields', (
    tester,
  ) async {
    Map<String, String?>? saved;
    await tester.pumpWidget(
      app(
        onSave: ({bloodType, seizureType, emergencyNote}) async {
          saved = {
            'bloodType': bloodType,
            'seizureType': seizureType,
            'emergencyNote': emergencyNote,
          };
          return true;
        },
      ),
    );
    final type = find.descendant(
      of: find.widgetWithText(NeuTextField, 'Seizure type'),
      matching: find.byType(TextField),
    );
    await tester.scrollUntilVisible(type, 150, scrollable: sheetScroll());
    await tester.enterText(type, 'Focal aware');
    await tester.pump();
    expect(
      find.textContaining('Focal aware'),
      findsNWidgets(2),
      reason: 'live preview',
    );
    await tester.scrollUntilVisible(
      find.text('Save card'),
      150,
      scrollable: sheetScroll(),
    );
    await tester.tap(find.text('Save card'));
    await tester.pump();
    expect(saved, {
      'bloodType': 'O+',
      'seizureType': 'Focal aware',
      'emergencyNote': 'Do not restrain. Time the seizure.',
    });
    expect(tester.takeException(), isNull);
  });
  testWidgets('share failure stays generic and allows retry', (tester) async {
    await tester.pumpWidget(
      app(
        share: (_) async {
          throw Exception('private-token');
        },
      ),
    );
    await tester.scrollUntilVisible(
      find.text('Share a copy'),
      150,
      scrollable: sheetScroll(),
    );
    await tester.tap(find.text('Share a copy'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Share').last);
    await tester.pumpAndSettle();
    expect(
      find.text('The medical card could not be shared. Try again.'),
      findsOneWidget,
    );
    expect(find.textContaining('private-token'), findsNothing);
    expect(tester.widget<NeuActionButton>(shareButton()).onPressed, isNotNull);
  });
  testWidgets('sharing explanation scrolls at largest text on a narrow phone', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(app(scale: 3));
    await tester.scrollUntilVisible(
      find.text('Share a copy'),
      250,
      maxScrolls: 80,
      scrollable: sheetScroll(),
    );
    await tester.ensureVisible(find.text('Share a copy'));
    await tester.tap(find.text('Share a copy'));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
  });
  for (final dark in [false, true]) {
    for (final scale in [1.0, 3.0]) {
      testWidgets('card sheet width=280 scale=$scale dark=$dark', (
        tester,
      ) async {
        tester.view.physicalSize = const Size(280, 800);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        await tester.pumpWidget(app(dark: dark, scale: scale));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        for (final field in MedicalCardField.values) {
          final checkbox = find.byWidgetPredicate(
            (w) => w is NeuToggleChip && w.label.startsWith(field.label),
          );
          if (tester.widget<NeuToggleChip>(checkbox).onChanged == null) {
            continue;
          }
          await tester.scrollUntilVisible(
            checkbox,
            200,
            maxScrolls: 80,
            scrollable: sheetScroll(),
          );
          await tester.ensureVisible(checkbox);
          await tester.tap(checkbox);
          await tester.pump();
        }
        await tester.scrollUntilVisible(
          find.text('Share a copy'),
          200,
          maxScrolls: 80,
          scrollable: sheetScroll(),
        );
        final button = tester.widget<NeuActionButton>(shareButton());
        expect(button.onPressed, isNull);
        expect(tester.takeException(), isNull);
      });
    }
    testWidgets('render medical card preview dark=$dark', (tester) async {
      if (!const bool.fromEnvironment('MEDICAL_CARD_PREVIEW')) return;
      tester.view.physicalSize = const Size(430, 932);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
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
          'MaterialIcons',
        )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
      });
      final old = debugDisableShadows;
      debugDisableShadows = false;
      try {
        final key = GlobalKey();
        await tester.pumpWidget(
          RepaintBoundary(
            key: key,
            child: app(dark: dark),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await tester.runAsync(() async {
          final boundary =
              key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
          final image = await boundary.toImage(pixelRatio: 3);
          final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
          await Directory('docs/design').create(recursive: true);
          await File(
            'docs/design/medical-card-${dark ? 'dark' : 'light'}.png',
          ).writeAsBytes(bytes!.buffer.asUint8List());
          image.dispose();
        });
      } finally {
        debugDisableShadows = old;
      }
    });
  }
}
