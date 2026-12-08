import 'package:flutter/material.dart';
import 'package:seizure_app/core/widgets/neu/neu.dart';

/// Retains useful alert details without presenting them as current server state.
class AlertRefreshNotice extends StatelessWidget {
  const AlertRefreshNotice({
    super.key,
    required this.lastConfirmedAt,
    required this.onRetry,
  });
  final DateTime? lastConfirmedAt;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final time = lastConfirmedAt;
    final suffix = time == null
        ? ''
        : ' Last confirmed at ${MaterialLocalizations.of(context).formatTimeOfDay(TimeOfDay.fromDateTime(time))}.';
    return Semantics(
      liveRegion: true,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
        child: NeuInset(
          radius: 16,
          depth: 2,
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Status not confirmed',
                style: TextStyle(
                  color: context.neuFg,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                'Updates are unavailable. These details may have changed.$suffix',
                style: TextStyle(color: context.neuMuted),
              ),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton(
                  onPressed: onRetry,
                  child: const Text('Retry updates'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
