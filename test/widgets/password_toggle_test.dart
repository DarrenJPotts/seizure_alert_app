import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seizure_app/core/widgets/app_text_form_field.dart';

void main() {
  Future<TextEditingController> pumpField(WidgetTester tester) async {
    final TextEditingController controller = TextEditingController(
      text: 'secret',
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AppTextFormField(
            controller: controller,
            labelText: 'Password',
            obscureText: true,
            enableObscureToggle: true,
          ),
        ),
      ),
    );
    return controller;
  }

  bool obscured(WidgetTester tester) =>
      tester.widget<EditableText>(find.byType(EditableText)).obscureText;

  testWidgets('the password starts hidden and can be shown and hidden', (
    WidgetTester tester,
  ) async {
    await pumpField(tester);
    expect(obscured(tester), isTrue);

    await tester.tap(find.byTooltip('Show password'));
    await tester.pump();
    expect(obscured(tester), isFalse);

    await tester.tap(find.byTooltip('Hide password'));
    await tester.pump();
    expect(obscured(tester), isTrue);
  });

  testWidgets('showing the password survives a rebuild', (
    WidgetTester tester,
  ) async {
    final TextEditingController controller = await pumpField(tester);
    await tester.tap(find.byTooltip('Show password'));
    await tester.pump();

    controller.text = 'secret2';
    await tester.pump();
    expect(obscured(tester), isFalse);
  });
}
