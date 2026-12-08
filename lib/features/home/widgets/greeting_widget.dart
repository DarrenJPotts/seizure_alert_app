import 'package:seizure_app/core/themes/app_palette.dart';
import 'package:flutter/material.dart';
import 'package:seizure_app/core/constants/dimensions.dart';
import 'package:seizure_app/core/widgets/neu/neu.dart';
import 'package:seizure_app/features/home/widgets/neu_finish_setup_card.dart';
import 'package:seizure_app/features/home/widgets/neu_home_style.dart';

class GreetingWidget extends StatelessWidget {
  const GreetingWidget({super.key, required this.greeting, required this.name});

  final String greeting;
  final String name;

  @override
  Widget build(BuildContext context) {
    if (context.design.neumorphic) {
      return _NeuGreeting(greeting: greeting, name: name);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: Dimensions.four,
      children: [
        Text(
          name.isEmpty ? greeting : '$greeting,',
          style: Theme.of(
            context,
          ).textTheme.bodyMedium?.copyWith(color: context.secondaryInk),
        ),
        if (name.isNotEmpty)
          Text(
            name,
            style: context.design.greetingStyle(Theme.of(context).textTheme),
          ),
      ],
    );
  }
}

/// Board greeting (`NeuHome.dc.html`): a 14px semibold muted line over a
/// 28px bold name, then the setup status pill 18 below.
class _NeuGreeting extends StatelessWidget {
  const _NeuGreeting({required this.greeting, required this.name});

  final String greeting;
  final String name;

  @override
  Widget build(BuildContext context) {
    final TextStyle big = context.neuText(
      28,
      weight: FontWeight.w700,
      letterSpacing: -0.28,
      height: 1.2,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (name.isEmpty)
          Semantics(header: true, child: Text(greeting, style: big))
        else ...<Widget>[
          Text(
            '$greeting,',
            style: context.neuText(
              14,
              weight: FontWeight.w600,
              color: context.neuMuted,
            ),
          ),
          const SizedBox(height: Dimensions.four),
          Semantics(header: true, child: Text(name, style: big)),
        ],
        const NeuSetupStatusPill(spacingBefore: Dimensions.eighteen),
      ],
    );
  }
}
