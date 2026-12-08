import 'package:seizure_app/core/widgets/neu/neu.dart';
import 'package:seizure_app/features/sos/widgets/neu_sos.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:seizure_app/core/services/circle_invite_service.dart';
import 'package:seizure_app/core/themes/app_theme.dart';
import 'package:seizure_app/core/widgets/app_wordmark.dart';
import 'package:seizure_app/features/circle_invite/circle_invite_view.dart';
import 'package:seizure_app/features/circle_invite/view_models/circle_invite_view_model.dart';
import 'package:seizure_app/features/sos/view_models/sos_view_model.dart';
import 'package:seizure_app/features/sos/widgets/sos_status_board_header.dart';
import 'package:seizure_app/features/sos/widgets/sos_button_widget.dart';

class _Invites extends Fake implements CircleInviteService {}

double _contrast(Color a, Color b) {
  final x = a.computeLuminance();
  final y = b.computeLuminance();
  return x > y ? (x + 0.05) / (y + 0.05) : (y + 0.05) / (x + 0.05);
}

void main() {
  setUp(() {
    Get.testMode = true;
    SharedPreferences.setMockInitialValues({});
  });
  tearDown(Get.reset);

  for (final theme in [AppTheme.lightTheme, AppTheme.darkTheme]) {
    testWidgets('SOS countdown stays dark and legible in ${theme.brightness}', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: theme,
          home: Scaffold(
            body: CountdownAlertDialog(onConfirm: () {}, onCancel: () {}),
          ),
        ),
      );
      final dialog = tester.widget<Dialog>(find.byType(Dialog));
      final count = tester.widget<Text>(find.text('10'));
      expect(dialog.backgroundColor, theme.scaffoldBackgroundColor);
      expect(
        _contrast(count.style!.color!, dialog.backgroundColor!),
        greaterThanOrEqualTo(4.5),
      );
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });

    // The Mode page was removed (SOS on this phone lives in Profile); the
    // invite-code page is the full page checked here now.
    testWidgets('Invite page and sign-in wordmark follow ${theme.brightness}', (
      tester,
    ) async {
      Get.put(CircleInviteViewModel(_Invites()));
      await tester.pumpWidget(
        MaterialApp(theme: theme, home: const CircleInviteView()),
      );
      await tester.pump();
      final page = tester.widget<Material>(find.byType(Material).first);
      final double luminance = page.color!.computeLuminance();
      if (theme.brightness == Brightness.dark) {
        expect(luminance, lessThan(0.1));
      } else {
        expect(luminance, greaterThan(0.8));
      }
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(
        MaterialApp(
          theme: theme,
          home: const Scaffold(body: AppWordmark()),
        ),
      );
      final text = tester.widget<Text>(
        find.descendant(
          of: find.byType(AppWordmark),
          matching: find.byType(Text),
        ),
      );
      expect(
        _contrast(text.style!.color!, theme.scaffoldBackgroundColor),
        greaterThanOrEqualTo(4.5),
      );
      expect(tester.takeException(), isNull);
    });

    for (final delivery in [SosDelivery.failed, SosDelivery.queued]) {
      testWidgets(
        'SOS call action and cancellation dialog retain contrast ${theme.brightness} $delivery',
        (tester) async {
          var cancelled = false;
          await tester.pumpWidget(
            MaterialApp(
              theme: theme,
              home: Scaffold(
                body: SosStatusBoardHeader(
                  elapsedLabel: '00:30',
                  seenCount: 0,
                  totalCount: 1,
                  onCancel: () => cancelled = true,
                  delivery: delivery,
                  onCallForHelp: () {},
                ),
              ),
            ),
          );
          final call = tester.widget<NeuSosPill>(
            find.widgetWithText(NeuSosPill, 'Call a contact instead'),
          );
          expect(call.onPressed, isNotNull);
          final context = tester.element(find.text('Call a contact instead'));
          expect(
            _contrast(context.neuFg, context.neuBg),
            greaterThanOrEqualTo(4.5),
          );
          final confirmation = confirmCancelSos(
            tester.element(find.byType(SosStatusBoardHeader)),
            () => cancelled = true,
          );
          await tester.pumpAndSettle();
          final surface = tester.widget<Container>(
            find
                .descendant(
                  of: find.byType(Dialog),
                  matching: find.byWidgetPredicate(
                    (w) =>
                        w is Container &&
                        w.decoration is BoxDecoration &&
                        (w.decoration as BoxDecoration).color ==
                            theme.scaffoldBackgroundColor,
                  ),
                )
                .first,
          );
          final color = (surface.decoration as BoxDecoration).color!;
          expect(
            _contrast(theme.textTheme.titleMedium!.color!, color),
            greaterThanOrEqualTo(4.5),
          );
          await tester.tap(find.text('Keep alert active'));
          await tester.pumpAndSettle();
          await confirmation;
          expect(cancelled, isFalse);
          expect(tester.takeException(), isNull);
        },
      );
    }
  }
}
