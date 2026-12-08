import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seizure_app/core/dtos/contact_dto.dart';
import 'package:seizure_app/core/services/screen_awake.dart';
import 'package:seizure_app/features/sos/widgets/sos_button_widget.dart';
import 'package:seizure_app/features/sos/widgets/sos_contacts_summary.dart';

import '../support/fixtures.dart';
import '../support/pump.dart';

void main() {
  group('SOSButton', () {
    testWidgets('fits narrow screens with large display text', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: const MediaQueryData(textScaler: TextScaler.linear(3)),
            child: Scaffold(
              body: Center(
                child: SizedBox(width: 232, child: SOSButton(onPressed: () {})),
              ),
            ),
          ),
        ),
      );
      expect(tester.takeException(), isNull);
      final target = tester.getSize(find.byType(AnimatedContainer));
      expect(target.width, greaterThanOrEqualTo(150));
      expect(target.width, lessThanOrEqualTo(232));
      expect(tester.getSize(find.byType(SOSButton)).height, 232);
    });

    testWidgets('fires only on release, not on press', (
      WidgetTester tester,
    ) async {
      // A press that slides off the control must not send an alert, so the
      // callback is wired to onTapUp rather than onTapDown.
      int fired = 0;
      await tester.pumpWidget(wrap(SOSButton(onPressed: () => fired++)));

      final TestGesture gesture = await tester.startGesture(
        tester.getCenter(find.text('SOS')),
      );
      await tester.pump();
      expect(fired, 0, reason: 'still held down');

      await gesture.up();
      await tester.pump();
      expect(fired, 1);
    });

    testWidgets('does not fire when the press is cancelled', (
      WidgetTester tester,
    ) async {
      int fired = 0;
      await tester.pumpWidget(wrap(SOSButton(onPressed: () => fired++)));

      final TestGesture gesture = await tester.startGesture(
        tester.getCenter(find.text('SOS')),
      );
      await tester.pump();
      await gesture.cancel();
      await tester.pump();

      expect(fired, 0);
    });

    testWidgets('is a large target', (WidgetTester tester) async {
      // Tapped by someone mid-aura with impaired coordination, so it is far
      // above the 48dp minimum on purpose.
      await tester.pumpWidget(wrap(SOSButton(onPressed: () {})));

      final Size size = tester.getSize(
        find.ancestor(
          of: find.text('SOS'),
          matching: find.byType(AnimatedContainer),
        ),
      );

      expect(size.width, greaterThanOrEqualTo(150));
      expect(size.height, greaterThanOrEqualTo(150));
    });

    testWidgets('survives repeated presses', (WidgetTester tester) async {
      int fired = 0;
      await tester.pumpWidget(wrap(SOSButton(onPressed: () => fired++)));

      for (int i = 0; i < 3; i++) {
        await tester.tap(find.text('SOS'));
        await tester.pump();
      }

      expect(fired, 3);
      expect(tester.takeException(), isNull);
    });
  });

  group('CountdownAlertDialog', () {
    testWidgets('counts down and confirms once it reaches zero', (
      WidgetTester tester,
    ) async {
      int confirmed = 0;
      await tester.pumpWidget(
        wrapBounded(
          CountdownAlertDialog(onConfirm: () => confirmed++, onCancel: () {}),
        ),
      );

      // Ten seconds, not five. Five was not enough for someone mid-aura with
      // impaired motor control to find and hit Cancel.
      expect(find.text('10'), findsOneWidget);

      await tester.pump(const Duration(seconds: 1));
      expect(find.text('9'), findsOneWidget);

      await tester.pump(const Duration(seconds: 8));
      expect(find.text('1'), findsOneWidget);
      expect(confirmed, 0, reason: 'not yet — one second still to run');

      await tester.pump(const Duration(seconds: 1));
      expect(confirmed, 1);
    });

    testWidgets('confirms exactly once, not on every subsequent tick', (
      WidgetTester tester,
    ) async {
      int confirmed = 0;
      await tester.pumpWidget(
        wrapBounded(
          CountdownAlertDialog(onConfirm: () => confirmed++, onCancel: () {}),
        ),
      );

      await tester.pump(const Duration(seconds: 15));

      expect(confirmed, 1);
    });

    testWidgets('a tap does not cancel; holding for a second does', (
      WidgetTester tester,
    ) async {
      int confirmed = 0;
      int cancelled = 0;
      await tester.pumpWidget(
        wrapBounded(
          CountdownAlertDialog(
            onConfirm: () => confirmed++,
            onCancel: () => cancelled++,
          ),
        ),
      );

      // A brush or a jerking hand: a quick tap only says to keep holding.
      await tester.tap(find.text('Hold to cancel'));
      await tester.pump();
      expect(cancelled, 0);
      expect(find.text('Keep holding to cancel'), findsOneWidget);

      final TestGesture hold = await tester.startGesture(
        tester.getCenter(find.text('Keep holding to cancel')),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(cancelled, 0, reason: 'half a second is not enough');
      await tester.pump(const Duration(milliseconds: 600));
      expect(cancelled, 1);
      await hold.up();

      await tester.pump(const Duration(seconds: 15));
      expect(confirmed, 0, reason: 'a cancelled countdown never sends');
    });

    testWidgets('a screen reader cancels with one activation', (
      WidgetTester tester,
    ) async {
      final SemanticsHandle handle = tester.ensureSemantics();
      int cancelled = 0;
      await tester.pumpWidget(
        wrapBounded(
          CountdownAlertDialog(onConfirm: () {}, onCancel: () => cancelled++),
        ),
      );
      final SemanticsNode node = tester.getSemantics(
        find.bySemanticsLabel('Cancel SOS'),
      );
      node.owner!.performAction(node.id, SemanticsAction.tap);
      await tester.pump();
      expect(cancelled, 1);
      handle.dispose();
    });

    testWidgets('Send now sends at once, and only once', (
      WidgetTester tester,
    ) async {
      int confirmed = 0;
      await tester.pumpWidget(
        wrapBounded(
          CountdownAlertDialog(onConfirm: () => confirmed++, onCancel: () {}),
        ),
      );
      await tester.tap(find.text('Send now'));
      await tester.pump();
      expect(confirmed, 1);
      await tester.pump(const Duration(seconds: 15));
      expect(confirmed, 1);
    });

    testWidgets('a shaking finger that drifts still sends', (
      WidgetTester tester,
    ) async {
      int confirmed = 0;
      await tester.pumpWidget(
        wrapBounded(
          CountdownAlertDialog(onConfirm: () => confirmed++, onCancel: () {}),
        ),
      );
      final TestGesture press = await tester.startGesture(
        tester.getCenter(find.text('Send now')),
      );
      await press.moveBy(const Offset(30, 12));
      await press.moveBy(const Offset(-40, -6));
      await press.up();
      await tester.pump();
      expect(confirmed, 1);
    });

    testWidgets('back does not cancel the countdown', (
      WidgetTester tester,
    ) async {
      int cancelled = 0;
      await tester.pumpWidget(
        wrapBounded(
          CountdownAlertDialog(onConfirm: () {}, onCancel: () => cancelled++),
        ),
      );
      await tester.binding.handlePopRoute();
      await tester.pump();
      expect(cancelled, 0);
      expect(find.text('SOS COUNTDOWN'), findsOneWidget);
      await tester.pump(const Duration(seconds: 15));
    });

    testWidgets('the phone locking mid-countdown sends straight away', (
      WidgetTester tester,
    ) async {
      int confirmed = 0;
      await tester.pumpWidget(
        wrapBounded(
          CountdownAlertDialog(onConfirm: () => confirmed++, onCancel: () {}),
        ),
      );
      await tester.pump(const Duration(seconds: 2));
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump();
      expect(confirmed, 1);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump(const Duration(seconds: 15));
      expect(confirmed, 1);
    });

    testWidgets('keeps the screen on while counting down', (
      WidgetTester tester,
    ) async {
      final List<bool> calls = <bool>[];
      final Future<void> Function(bool) original = ScreenAwake.toggle;
      ScreenAwake.reset();
      ScreenAwake.toggle = (bool on) async => calls.add(on);
      addTearDown(() => ScreenAwake.toggle = original);

      await tester.pumpWidget(
        wrapBounded(CountdownAlertDialog(onConfirm: () {}, onCancel: () {})),
      );
      expect(calls, <bool>[true]);
      await tester.pumpWidget(const SizedBox());
      expect(calls, <bool>[true, false]);
    });

    testWidgets('pluralises the countdown copy correctly', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        wrapBounded(CountdownAlertDialog(onConfirm: () {}, onCancel: () {})),
      );

      expect(
        find.text('Your circle will be notified in 10 seconds.'),
        findsOneWidget,
      );

      await tester.pump(const Duration(seconds: 9));
      expect(
        find.text('Your circle will be notified in 1 second.'),
        findsOneWidget,
        reason: 'singular at one second remaining',
      );

      // Let the timer finish so the test does not end with it pending.
      await tester.pump(const Duration(seconds: 1));
    });

    testWidgets('tells the user that inaction sends the alert', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        wrapBounded(CountdownAlertDialog(onConfirm: () {}, onCancel: () {})),
      );

      expect(
        find.text('Your circle will be alerted when the timer ends'),
        findsOneWidget,
      );

      await tester.pump(const Duration(seconds: 10));
    });
  });

  group('SosContactsSummary', () {
    testWidgets('shows an empty state with no contacts', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        wrap(const SosContactsSummary(contacts: <ContactDto>[])),
      );

      expect(find.text('No emergency contacts are set up.'), findsOneWidget);
    });

    testWidgets('uses the singular for one contact', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        wrap(
          SosContactsSummary(
            contacts: <ContactDto>[Fixtures.contact(linkedUid: 'user-2')],
          ),
        ),
      );

      expect(find.text('1 contact set to receive alerts'), findsOneWidget);
    });

    testWidgets('excludes contacts that are not ready for push', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        wrap(
          SosContactsSummary(
            contacts: <ContactDto>[
              Fixtures.contact(id: 'a', linkedUid: 'user-2'),
              Fixtures.contact(id: 'b', notifyViaPush: false),
            ],
          ),
        ),
      );

      expect(find.text('1 contact set to receive alerts'), findsOneWidget);
      expect(find.text('Push notifications only'), findsOneWidget);
    });

    testWidgets('summarizes all five contacts in the compact readiness card', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        wrap(
          SosContactsSummary(
            contacts: List<ContactDto>.generate(
              5,
              (int i) => Fixtures.contact(id: 'c$i', linkedUid: 'user-$i'),
            ),
          ),
        ),
      );

      expect(find.text('5 contacts set to receive alerts'), findsOneWidget);
      expect(find.text('Push notifications only'), findsOneWidget);
      expect(find.text('+2'), findsNothing);
    });

    testWidgets('shows no overflow badge at exactly three contacts', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        wrap(
          SosContactsSummary(
            contacts: List<ContactDto>.generate(
              3,
              (int i) => Fixtures.contact(id: 'c$i', linkedUid: 'user-$i'),
            ),
          ),
        ),
      );

      expect(find.textContaining('+'), findsNothing);
    });
  });
}
