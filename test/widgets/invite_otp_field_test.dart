import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seizure_app/core/themes/app_design.dart';
import 'package:seizure_app/core/themes/app_theme.dart';
import 'package:seizure_app/core/widgets/invite_otp_field.dart';

void main() {
  for (final style in AppDesignStyle.values) {
    testWidgets(
      'OTP paste, leading zeros, deletion and six-digit limit: $style',
      (tester) async {
        final controller = TextEditingController();
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightFor(style),
            home: Scaffold(
              body: Padding(
                padding: const EdgeInsets.all(24),
                child: InviteOtpField(controller: controller),
              ),
            ),
          ),
        );
        await tester.enterText(find.byType(TextField), '01 23-45');
        await tester.pump();
        expect(controller.text, '012345');
        await tester.enterText(find.byType(TextField), '012345678');
        expect(controller.text, '012345');
        await tester.enterText(find.byType(TextField), '01234');
        await tester.pump();
        expect(controller.text, '01234');
        expect(find.text('0'), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
        controller.dispose();
      },
    );
  }
}
