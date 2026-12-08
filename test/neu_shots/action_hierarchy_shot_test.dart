import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seizure_app/core/widgets/settings/neu_settings.dart';
import '../support/neu_shot.dart';

void main() {
  for (final dark in [false, true]) {
    testWidgets('drawer hierarchy dark=$dark', (tester) async {
      await neuShot(
        tester,
        'drawer-hierarchy',
        Scaffold(
          body: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  NeuSwitchRow(
                    label: 'Switch to Caregiver mode',
                    sub: 'Turns off your SOS and shows only caregiver screens.',
                    value: false,
                    onChanged: (_) {},
                  ),
                  const SizedBox(height: 20),
                  NeuSwitchRow(
                    label: 'Notifications',
                    value: true,
                    onChanged: (_) {},
                  ),
                  const Spacer(),
                  Builder(
                    builder: (context) => NeuActionButton(
                      label: 'Switch to Caregiver mode',
                      primary: true,
                      onPressed: () => showNeuChoiceSheet<bool>(
                        context,
                        title: 'Switch to Caregiver mode?',
                        bullets: const [
                          'SOS will be off on this phone. You cannot send your own SOS alerts.',
                          'Only caregiver screens will be shown. Daily log and your medical details are hidden. Nothing is deleted.',
                          'Alerts from people you look out for still reach you.',
                        ],
                        actions: const [
                          NeuSheetAction(
                            'Switch to Caregiver mode',
                            true,
                            primary: true,
                          ),
                          NeuSheetAction('Keep SOS on', false),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        dark: dark,
        before: (tester) async {
          await tester.tap(find.text('Switch to Caregiver mode').last);
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        },
      );
    });
  }
}
