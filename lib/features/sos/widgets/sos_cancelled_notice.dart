import 'package:flutter/material.dart';
import 'package:seizure_app/core/constants/dimensions.dart';
import 'package:seizure_app/core/themes/app_palette.dart';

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

  @override
  Widget build(BuildContext context) {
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
