import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seizure_app/core/widgets/neu/neu.dart';

import '../support/neu_shot.dart';

void main() {
  for (final bool dark in <bool>[false, true]) {
    testWidgets('neumorphic components render (dark=$dark)', (tester) async {
      await neuShot(
        tester,
        'components',
        dark: dark,
        Scaffold(
          body: Padding(
            padding: const EdgeInsets.fromLTRB(24, 60, 24, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                NeuScreenHeader(
                  title: 'SOS',
                  actions: <Widget>[
                    NeuIconButton(
                      icon: Icons.history,
                      tooltip: 'Alert history',
                      onPressed: () {},
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Builder(
                  builder: (context) => Align(
                    alignment: Alignment.centerLeft,
                    child: NeuStatusPill(
                      text: 'Ready · 3 in your Circle',
                      dot: context.neuOk,
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                NeuCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      const Text('Emergency contacts'),
                      const SizedBox(height: 12),
                      NeuSegmented<int>(
                        semanticsLabel: 'View',
                        options: const <(int, String)>[(0, 'Week'), (1, 'Month')],
                        selected: 0,
                        onChanged: (_) {},
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: <Widget>[
                          const Expanded(child: Text('Notifications')),
                          NeuSwitch(
                            value: true,
                            onChanged: (_) {},
                            semanticLabel: 'Notifications',
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                NeuPillButton(label: 'Heads Up — I feel off', onPressed: () {}),
                const SizedBox(height: 16),
                ElevatedButton(onPressed: () {}, child: const Text('Save')),
                const SizedBox(height: 16),
                const NeuTag(label: 'Optional'),
              ],
            ),
          ),
        ),
      );
    });
  }
}
