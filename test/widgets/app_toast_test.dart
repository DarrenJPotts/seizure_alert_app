import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:seizure_app/core/helpers/app_snackbar.dart';
import 'package:seizure_app/core/themes/app_theme.dart';
import 'package:seizure_app/core/themes/app_design.dart';

void main() {
  tearDown(Get.reset);

  for (final dark in [false, true]) {
    testWidgets(
      'toast clears the status bar and ignores the keyboard dark=$dark',
      (tester) async {
        tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetDevicePixelRatio);
      tester.view.padding = const FakeViewPadding(top: 32, bottom: 24);
        tester.view.viewPadding = const FakeViewPadding(top: 32, bottom: 24);
        tester.view.viewInsets = const FakeViewPadding(bottom: 300);
        addTearDown(tester.view.resetPadding);
        addTearDown(tester.view.resetViewPadding);
        addTearDown(tester.view.resetViewInsets);
        await tester.pumpWidget(
          GetMaterialApp(
            theme: dark
                ? AppTheme.darkFor(AppDesignStyle.neumorphic)
                : AppTheme.lightFor(AppDesignStyle.neumorphic),
            home: const Scaffold(),
          ),
        );
        showAppSnackbar('Saved', 'Your changes are saved.');
        await tester.pumpAndSettle();
        expect(tester.getTopLeft(find.text('Saved')).dy, closeTo(60, 0.1));
        expect(
          tester.getBottomLeft(find.text('Your changes are saved.')).dy,
          lessThan(200),
        );
        await tester.pump(const Duration(seconds: 5));
        expect(find.text('Saved'), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('toast passes taps through and allows navigation', (
    tester,
  ) async {
    var taps = 0;
    await tester.pumpWidget(
      GetMaterialApp(
        home: Scaffold(
          body: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => taps++,
            child: const SizedBox.expand(),
          ),
        ),
      ),
    );
    showAppSnackbar('Saved', 'Your changes are saved.');
    await tester.pump();
    await tester.tapAt(tester.getCenter(find.text('Your changes are saved.')));
    expect(taps, 1);
    Get.to<void>(() => const Scaffold(body: Text('Next screen')));
    await tester.pumpAndSettle();
    expect(find.text('Next screen'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    expect(find.text('Saved'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('new toast replaces old feedback instead of queuing', (
    tester,
  ) async {
    await tester.pumpWidget(GetMaterialApp(home: const Scaffold()));
    showAppSnackbar('First', 'Old message');
    await tester.pump();
    showAppSnackbar('Second', 'Current message');
    await tester.pump();
    expect(find.text('First'), findsNothing);
    expect(find.text('Second'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    expect(find.text('Second'), findsNothing);
  });
}
