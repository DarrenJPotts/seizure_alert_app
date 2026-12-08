import 'package:flutter/material.dart';
import 'package:seizure_app/core/constants/dimensions.dart';
import 'package:seizure_app/core/themes/app_palette.dart';
import 'package:seizure_app/core/widgets/neu/neu.dart';
import 'package:seizure_app/features/sos/widgets/neu_sos.dart';

/// Shown for a few seconds after the countdown is cancelled. A cancel that
/// was not meant (a jerking hand) used to leave no trace, and the person
/// might believe the SOS had gone out.
class SosCancelledNotice extends StatelessWidget {
  const SosCancelledNotice({
    super.key,
    required this.onSendNow,
    required this.onDismiss,
  });

  final VoidCallback onSendNow;
  final VoidCallback onDismiss;

  /// Neumorphic (`NeuSOS.dc.html`, cancelled): a raised card with the
  /// message, a round dismiss and a raised "Send SOS now" pill.
  Widget _buildNeu(BuildContext context) => Semantics(
    liveRegion: true,
    container: true,
    child: NeuCard(
      padding: const EdgeInsets.fromLTRB(
        Dimensions.twenty,
        Dimensions.twelve,
        Dimensions.eight,
        Dimensions.twenty,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  'SOS cancelled. Nothing was sent.',
                  style: neuSosText(context, 16, weight: FontWeight.w700),
                ),
              ),
              const SizedBox(width: Dimensions.eight),
              IconButton(
                onPressed: onDismiss,
                tooltip: 'Dismiss',
                iconSize: Dimensions.twenty,
                color: context.neuFg,
                icon: const Icon(Icons.close),
              ),
            ],
          ),
          const SizedBox(height: Dimensions.twelve),
          Padding(
            padding: const EdgeInsets.only(right: Dimensions.twelve),
            child: NeuSosPill(
              label: 'Send SOS now',
              minHeight: 52,
              heavyHaptic: true,
              onPressed: onSendNow,
            ),
          ),
        ],
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    if (context.design.neumorphic) return _buildNeu(context);
    final TextTheme text = Theme.of(context).textTheme;
    return Semantics(
      liveRegion: true,
      container: true,
      child: Container(
        padding: const EdgeInsets.fromLTRB(
          Dimensions.sixteen,
          Dimensions.eight,
          Dimensions.eight,
          Dimensions.sixteen,
        ),
        decoration: BoxDecoration(
          color: context.cardSurface,
          border: Border.all(color: context.ink, width: 1.5),
          borderRadius: BorderRadius.circular(context.design.cardRadius),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    'SOS cancelled. Nothing was sent.',
                    style: text.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: onDismiss,
                  tooltip: 'Dismiss',
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
            const SizedBox(height: Dimensions.four),
            Padding(
              padding: const EdgeInsets.only(right: Dimensions.eight),
              child: ElevatedButton(
                onPressed: onSendNow,
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                ),
                child: const Text('Send SOS now'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
