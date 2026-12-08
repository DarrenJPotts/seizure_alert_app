import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seizure_app/core/themes/app_design.dart';
import 'package:seizure_app/core/themes/app_theme.dart';
import 'package:seizure_app/core/widgets/app_dropdown_field.dart';

void main() {
  for (final style in AppDesignStyle.values) {
    for (final direction in TextDirection.values) {
      testWidgets('opened dropdown retains side margins: $style $direction', (
        tester,
      ) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        String? selected;
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightFor(style),
            home: Directionality(
              textDirection: direction,
              child: Scaffold(
                body: Padding(
                  padding: const EdgeInsets.all(20),
                  child: AppDropdownField<String>(
                    items: const ['First', 'Second'],
                    value: 'First',
                    onChangeCallback: (value) => selected = value,
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.tap(find.byType(DropdownButtonFormField<String>));
        await tester.pumpAndSettle();
        final option = find.text('Second').last;
        final popup = find
            .ancestor(of: option, matching: find.byType(Material))
            .first;
        final bounds = tester.getRect(popup);
        expect(bounds.left, greaterThanOrEqualTo(20));
        expect(bounds.right, lessThanOrEqualTo(370));
        await tester.tap(option);
        await tester.pumpAndSettle();
        expect(selected, 'Second');
        expect(tester.takeException(), isNull);
      });
    }
  }
}
