// ignore_for_file: must_call_super
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:seizure_app/core/constants/shared_pref_keys.dart';
import 'package:seizure_app/core/services/app_mode_service.dart';
import 'package:seizure_app/core/themes/app_theme.dart';
import 'package:seizure_app/core/themes/app_design.dart';
import 'package:seizure_app/features/root/root_view.dart';
import 'package:seizure_app/features/root/widgets/floating_bottom_nav_widget.dart';

class _Root extends RootViewModel {
  @override
  void onInit() {}
}

/// One tab shell for everyone. With SOS on there are five tabs; with SOS off
/// Daily log is hidden and there are four. Tab indexes never change, so
/// "open Circle" is the same index either way.
void main() {
  setUp(() => Get.testMode = true);
  tearDown(Get.reset);

  Future<_Root> pumpNav(
    WidgetTester tester, {
    required bool sosOff,
    AppDesignStyle style = AppDesignStyle.neumorphic,
  }) async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      SharedPrefKeys.caregiverMode: sosOff,
    });
    Get.put(AppModeService(await SharedPreferences.getInstance()));
    final _Root root = _Root()..currentIndex.value = AppTab.home;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightFor(style),
        home: Scaffold(
          bottomNavigationBar: FloatingBottomNavWidget(controller: root),
        ),
      ),
    );
    await tester.pump();
    return root;
  }

  Finder tab(String label) => find.bySemanticsLabel(label);

  testWidgets('SOS on: Home, Daily log, SOS, Circle and Profile', (
    WidgetTester tester,
  ) async {
    final SemanticsHandle handle = tester.ensureSemantics();
    final _Root root = await pumpNav(tester, sosOff: false);

    for (final String label in <String>[
      'Home',
      'Daily log',
      'SOS',
      'Circle',
      'Profile',
    ]) {
      expect(tab(label), findsOneWidget, reason: label);
    }
    expect(find.text('Daily log'), findsOneWidget);

    await tester.tap(find.text('Daily log'));
    await tester.pump();
    expect(root.currentIndex.value, AppTab.dailyLog);
    await tester.tap(find.text('Circle'));
    await tester.pump();
    expect(root.currentIndex.value, AppTab.circle);
    expect(tester.takeException(), isNull);
    handle.dispose();
  });

  testWidgets('caregiver mode: Home, Circle and Profile only', (
    WidgetTester tester,
  ) async {
    final SemanticsHandle handle = tester.ensureSemantics();
    final _Root root = await pumpNav(tester, sosOff: true);

    for (final String label in <String>['Home', 'Circle', 'Profile']) {
      expect(tab(label), findsOneWidget, reason: label);
    }
    expect(find.text('Daily log'), findsNothing);
    expect(tab('Daily log'), findsNothing);

    await tester.tap(find.text('Circle'));
    await tester.pump();
    expect(root.currentIndex.value, AppTab.circle);
    expect(tab('SOS'), findsNothing);
    root.changePage(AppTab.sos);
    expect(root.currentIndex.value, AppTab.home);

    // A link to Daily log lands on Home while it is hidden.
    root.changePage(AppTab.dailyLog);
    expect(root.currentIndex.value, AppTab.home);
    expect(tester.takeException(), isNull);
    handle.dispose();
  });

  testWidgets('turning SOS off hides Daily log straight away', (
    WidgetTester tester,
  ) async {
    await pumpNav(tester, sosOff: false);
    expect(find.text('Daily log'), findsOneWidget);

    await Get.find<AppModeService>().setCaregiverMode(true);
    await tester.pump();
    expect(find.text('Daily log'), findsNothing);
    expect(find.text('Circle'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'neumorphic caregiver navigation hides personal tabs and restores them',
    (tester) async {
      final handle = tester.ensureSemantics();
      await pumpNav(tester, sosOff: true, style: AppDesignStyle.neumorphic);
      expect(tab('SOS'), findsNothing);
      expect(tab('Daily log'), findsNothing);
      for (final label in ['Home', 'Circle', 'Profile']) {
        expect(tab(label), findsOneWidget);
      }
      await Get.find<AppModeService>().setCaregiverMode(false);
      await tester.pump();
      expect(tab('SOS'), findsOneWidget);
      expect(tab('Daily log'), findsOneWidget);
      handle.dispose();
    },
  );

  testWidgets('the navigation has no sign-out action', (
    WidgetTester tester,
  ) async {
    await pumpNav(tester, sosOff: false);
    expect(find.byIcon(Icons.logout), findsNothing);
  });
}
