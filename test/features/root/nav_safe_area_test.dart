// ignore_for_file: must_call_super
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:seizure_app/core/services/app_mode_service.dart';
import 'package:seizure_app/core/themes/app_design.dart';
import 'package:seizure_app/core/themes/app_theme.dart';
import 'package:seizure_app/features/root/root_view.dart';
import 'package:seizure_app/features/root/widgets/floating_bottom_nav_widget.dart';

class _Root extends RootViewModel {
  @override
  void onInit() {}
}

void main() {
  setUp(() async {
    Get.testMode = true;
    SharedPreferences.setMockInitialValues({});
    Get.put(AppModeService(await SharedPreferences.getInstance()));
  });
  tearDown(Get.reset);
  for (final inset in [0.0, 24.0, 48.0]) {
    testWidgets('navigation leaves 20px beyond system inset $inset', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightFor(AppDesignStyle.neumorphic),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              padding: EdgeInsets.only(bottom: inset),
              viewPadding: EdgeInsets.only(bottom: inset),
            ),
            child: child!,
          ),
          home: Scaffold(
            bottomNavigationBar: FloatingBottomNavWidget(controller: _Root()),
          ),
        ),
      );
      final surface = find
          .descendant(
            of: find.byType(FloatingBottomNavWidget),
            matching: find.byType(Container),
          )
          .first;
      expect(tester.getRect(surface).bottom, closeTo(844 - inset - 20, 0.1));
      expect(tester.takeException(), isNull);
    });
  }
}
