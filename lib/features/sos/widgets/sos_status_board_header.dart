import 'package:seizure_app/core/widgets/settings/neu_settings.dart' as settings;
import 'package:seizure_app/core/widgets/app_loader.dart';
import 'package:seizure_app/core/themes/app_palette.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:seizure_app/core/constants/dimensions.dart';
import 'package:seizure_app/core/widgets/live_indicator.dart';
import 'package:seizure_app/core/widgets/neu/neu.dart';
import 'package:seizure_app/features/sos/view_models/sos_view_model.dart';
import 'package:seizure_app/features/sos/widgets/neu_sos.dart';

class SosStatusBoardHeader extends StatelessWidget {
  const SosStatusBoardHeader({
    super.key,
    required this.elapsedLabel,
    required this.seenCount,
    required this.totalCount,
    required this.onCancel,
    required this.delivery,
    required this.onCallForHelp,
    this.onRetry,
    this.elapsedSemanticsLabel,
  });

  /// The elapsed time as shown, e.g. "01:42".
  final String elapsedLabel;

  /// The elapsed time for screen readers, e.g. "1 minute 42 seconds". Not a
  /// live region: it changes every second.
  final String? elapsedSemanticsLabel;
  final int seenCount;
  final int totalCount;
  final VoidCallback onCancel;
  final SosDelivery delivery;

  final VoidCallback onCallForHelp;

  /// Shown when the server rejected the alert; sends it again.
  final VoidCallback? onRetry;

  bool get _undelivered =>
      delivery == SosDelivery.queued ||
      delivery == SosDelivery.failed ||
      delivery == SosDelivery.notNotified;

  @override
  Widget build(BuildContext context) {
    if (context.design.neumorphic) return _buildNeu(context);
    return Container(
      width: double.infinity,
      color: context.heroSurface,
      padding: const EdgeInsets.fromLTRB(
        Dimensions.twentyFour,
        Dimensions.sixteen,
        Dimensions.twentyFour,
        Dimensions.twenty,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Semantics(
                  liveRegion: true,
                  child: _StatusLabel(delivery: delivery),
                ),
              ),
              _CancelButton(onCancel: onCancel),
            ],
          ),
          const SizedBox(height: Dimensions.sixteen),
          Semantics(
            label: 'Time since SOS: ${elapsedSemanticsLabel ?? elapsedLabel}',
            excludeSemantics: true,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                elapsedLabel,
                // Solid face: a bystander timing the seizure reads this, and
                // dotted digits are hard to read in sunlight.
                style: TextStyle(
                  fontSize: 56,
                  fontWeight: FontWeight.w700,
                  height: 1,
                  color: context.heroInk,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
          ),
          const SizedBox(height: Dimensions.twenty),
          if (_undelivered)
            _UndeliveredNotice(
              delivery: delivery,
              onCallForHelp: onCallForHelp,
              onRetry: onRetry,
            )
          else ...<Widget>[
            Row(
              children: List.generate(totalCount == 0 ? 1 : totalCount, (i) {
                final filled = i < seenCount;
                return Expanded(
                  child: Container(
                    margin: EdgeInsets.only(
                      right: i == (totalCount == 0 ? 0 : totalCount - 1)
                          ? 0
                          : Dimensions.four,
                    ),
                    height: 4,
                    decoration: BoxDecoration(
                      color: filled
                          ? context.heroInk
                          : context.heroInk.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(Dimensions.circular),
                    ),
                  ),
                );
              }),
            ),
            const SizedBox(height: Dimensions.twelve),
            Text(
              totalCount == 0
                  ? 'No contacts are set to receive alerts'
                  : '$seenCount of $totalCount contacts have seen this',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: context.heroInk.withValues(alpha: 0.6),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

extension on SosStatusBoardHeader {
  /// Neumorphic (`NeuSOS.dc.html`, sent): a raised bar with a blinking red
  /// light and the status on the left, the seizure timer on the right. When
  /// the alert has not reached anyone, a card under it says so and offers a
  /// call. The seen count sits lower on the screen, under the help steps.
  Widget _buildNeu(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: <Widget>[
      NeuCard(
        padding: const EdgeInsets.symmetric(
          horizontal: Dimensions.twenty,
          vertical: Dimensions.sixteen,
        ),
        child: Row(
          children: <Widget>[
            Expanded(
              child: Semantics(
                liveRegion: true,
                child: _NeuStatusLabel(delivery: delivery),
              ),
            ),
            const SizedBox(width: Dimensions.twelve),
            Semantics(
              label: 'Time since SOS: ${elapsedSemanticsLabel ?? elapsedLabel}',
              excludeSemantics: true,
              child: Text(
                elapsedLabel,
                // A display figure: it grows a little with the text size but
                // must leave room for the status beside it.
                textScaler: MediaQuery.textScalerOf(
                  context,
                ).clamp(maxScaleFactor: 1.2),
                style:
                    neuSosText(
                      context,
                      44,
                      weight: FontWeight.w700,
                      height: 1,
                    ).copyWith(
                      fontFeatures: const <FontFeature>[
                        FontFeature.tabularFigures(),
                      ],
                    ),
              ),
            ),
          ],
        ),
      ),
      if (_undelivered) ...<Widget>[
        const SizedBox(height: Dimensions.eighteen),
        _NeuUndeliveredNotice(
          delivery: delivery,
          onCallForHelp: onCallForHelp,
          onRetry: onRetry,
        ),
      ],
    ],
  );
}

class _NeuStatusLabel extends StatelessWidget {
  const _NeuStatusLabel({required this.delivery});

  final SosDelivery delivery;

  @override
  Widget build(BuildContext context) {
    final (Widget mark, String text) = switch (delivery) {
      SosDelivery.delivered => (const NeuSosLed(), 'SOS SENT'),
      SosDelivery.sending => (
        SizedBox.square(
          dimension: Dimensions.twelve,
          child: AppLoader(strokeWidth: 2, color: context.neuFg),
        ),
        'SENDING…',
      ),
      SosDelivery.queued || SosDelivery.failed => (
        Icon(Icons.cloud_off, size: Dimensions.fourteen, color: context.neuFg),
        delivery == SosDelivery.queued ? 'NOT CONFIRMED' : 'NOT SENT',
      ),
      SosDelivery.notNotified => (
        Icon(
          Icons.notifications_off,
          size: Dimensions.fourteen,
          color: context.neuFg,
        ),
        'NOBODY NOTIFIED',
      ),
    };
    return Row(
      children: <Widget>[
        mark,
        const SizedBox(width: Dimensions.eight),
        Expanded(
          child: Text(
            text,
            style: neuSosText(
              context,
              13,
              weight: FontWeight.w700,
              letterSpacing: 1.82,
            ),
          ),
        ),
      ],
    );
  }
}

/// Neumorphic: the alert has not reached anyone, said plainly with a call
/// as the way forward.
class _NeuUndeliveredNotice extends StatelessWidget {
  const _NeuUndeliveredNotice({
    required this.delivery,
    required this.onCallForHelp,
    this.onRetry,
  });

  final SosDelivery delivery;
  final VoidCallback onCallForHelp;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) => NeuCard(
    padding: const EdgeInsets.fromLTRB(
      Dimensions.twenty,
      Dimensions.eighteen,
      Dimensions.twenty,
      Dimensions.twenty,
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            const NeuSosBadge(ok: false),
            const SizedBox(width: Dimensions.twelve),
            Expanded(
              child: Text(
                switch (delivery) {
                  SosDelivery.queued =>
                    'The server has not confirmed this alert yet. It will keep trying when a connection is available. Call a contact instead if you need help now.',
                  SosDelivery.notNotified =>
                    'Your alert was saved, but no contact has been notified. Call a contact now.',
                  _ =>
                    'This alert could not be sent. Nobody has been notified.',
                },
                style: neuSosText(
                  context,
                  15,
                  weight: FontWeight.w600,
                  height: 1.4,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: Dimensions.sixteen),
        NeuSosPill(
          label: 'Call a contact instead',
          icon: Icons.call,
          inverted: true,
          minHeight: 56,
          heavyHaptic: true,
          onPressed: onCallForHelp,
        ),
        if (delivery == SosDelivery.failed && onRetry != null) ...<Widget>[
          const SizedBox(height: Dimensions.fourteen),
          NeuSosPill(
            label: 'Try sending again',
            minHeight: 52,
            heavyHaptic: true,
            onPressed: onRetry,
          ),
        ],
      ],
    ),
  );
}

/// Neumorphic "Cancel this alert?" (board `confirmEnd`): a raised card over
/// a soft scrim; keeping the alert comes first.
class _NeuConfirmCancelDialog extends StatelessWidget {
  const _NeuConfirmCancelDialog();

  @override
  Widget build(BuildContext context) => Dialog(
    backgroundColor: Colors.transparent,
    surfaceTintColor: Colors.transparent,
    elevation: 0,
    insetPadding: const EdgeInsets.symmetric(
      horizontal: Dimensions.twenty,
      vertical: Dimensions.twentyFour,
    ),
    child: Container(
      decoration: BoxDecoration(
        color: context.neuBg,
        borderRadius: BorderRadius.circular(Dimensions.thirtyTwo),
        boxShadow: context.neuDialogShadows,
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          Dimensions.twenty,
          Dimensions.twentyFour,
          Dimensions.twenty,
          Dimensions.twenty,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Semantics(
              header: true,
              child: Text(
                'Cancel this alert?',
                style: neuSosText(context, 22, weight: FontWeight.w700),
              ),
            ),
            const SizedBox(height: Dimensions.fourteen),
            Text(
              'Your circle will be told you are OK and will stop responding. '
              'Only do this if you no longer need help.',
              style: neuSosText(
                context,
                15,
                height: 1.45,
                color: context.neuMuted,
              ),
            ),
            const SizedBox(height: Dimensions.eighteen),
            settings.NeuActionButton(
              label: 'Keep alert active',
              primary: true,
              onPressed: () => Navigator.of(context).pop(false),
            ),
            const SizedBox(height: Dimensions.fourteen),
            settings.NeuActionButton(
              label: 'Cancel alert',
              danger: true,
              onPressed: () => Navigator.of(context).pop(true),
            ),
          ],
        ),
      ),
    ),
  );
}

class _StatusLabel extends StatelessWidget {
  const _StatusLabel({required this.delivery});

  final SosDelivery delivery;

  @override
  Widget build(BuildContext context) {
    final TextStyle? style = Theme.of(context).textTheme.labelSmall?.copyWith(
      color: context.heroInk,
      fontWeight: FontWeight.w600,
      letterSpacing: 3,
    );

    return switch (delivery) {
      SosDelivery.delivered => Row(
        children: <Widget>[
          // The Nothing style's red LED; the pulse still carries "live".
          LiveIndicator(
            size: 12,
            color: context.design.accent ?? context.heroInk,
          ),
          const SizedBox(width: Dimensions.eight),
          Expanded(child: Text('SOS SENT', style: style)),
        ],
      ),
      SosDelivery.sending => Row(
        children: <Widget>[
          SizedBox(
            width: 12,
            height: 12,
            child: AppLoader(strokeWidth: 2, color: context.heroInk),
          ),
          const SizedBox(width: Dimensions.eight),
          Expanded(child: Text('SENDING…', style: style)),
        ],
      ),
      SosDelivery.queued || SosDelivery.failed => Row(
        children: <Widget>[
          Icon(Icons.cloud_off, size: 14, color: context.heroInk),
          const SizedBox(width: Dimensions.eight),
          Expanded(
            child: Text(
              delivery == SosDelivery.queued ? 'NOT CONFIRMED' : 'NOT SENT',
              style: style,
            ),
          ),
        ],
      ),
      SosDelivery.notNotified => Row(
        children: <Widget>[
          Icon(Icons.notifications_off, size: 14, color: context.heroInk),
          const SizedBox(width: Dimensions.eight),
          Expanded(child: Text('NOBODY NOTIFIED', style: style)),
        ],
      ),
    };
  }
}

class _CancelButton extends StatelessWidget {
  const _CancelButton({required this.onCancel});

  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: 'Cancel this alert',
    child: ExcludeSemantics(
      child: TextButton(
        onPressed: () => _confirm(context),
        style: TextButton.styleFrom(
          foregroundColor: context.heroInk,

          minimumSize: const Size(88, 48),
          padding: const EdgeInsets.symmetric(horizontal: Dimensions.sixteen),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(Dimensions.circular),
            side: BorderSide(color: context.heroInk.withValues(alpha: 0.35)),
          ),
        ),
        child: Text(
          'Cancel',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            color: context.heroInk,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    ),
  );

  Future<void> _confirm(BuildContext context) =>
      confirmCancelSos(context, onCancel);
}

/// Asks before ending an active SOS, then calls [onCancel]. Used by the
/// header's Cancel and the "I'm OK — end alert" button.
Future<void> confirmCancelSos(
  BuildContext context,
  VoidCallback onCancel,
) async {
  HapticFeedback.heavyImpact();

  if (context.design.neumorphic) {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      barrierColor: context.neuScrim,
      builder: (BuildContext _) => const _NeuConfirmCancelDialog(),
    );
    if (confirmed == true) onCancel();
    return;
  }

  final bool? confirmed = await showDialog<bool>(
    context: context,
    builder: (BuildContext ctx) => AlertDialog(
      title: const Text("Cancel this alert?"),
      content: const Text(
        'Your circle will be told you are OK and will stop responding. '
        'Only do this if you no longer need help.',
      ),
      // Stacked, full width and 52 dp: two small side-by-side text buttons
      // were easy to mix up with a shaking hand. Keeping the alert is the
      // first and filled one.
      actionsAlignment: MainAxisAlignment.center,
      actions: <Widget>[
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            ElevatedButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              style: ElevatedButton.styleFrom(
                minimumSize: const Size.fromHeight(52),
              ),
              child: const Text('Keep alert active'),
            ),
            const SizedBox(height: Dimensions.twelve),
            OutlinedButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(52),
                foregroundColor: Theme.of(ctx).colorScheme.error,
                side: BorderSide(color: Theme.of(ctx).colorScheme.error),
              ),
              child: const Text('Cancel alert'),
            ),
          ],
        ),
      ],
    ),
  );

  if (confirmed == true) onCancel();
}

class _UndeliveredNotice extends StatelessWidget {
  const _UndeliveredNotice({
    required this.delivery,
    required this.onCallForHelp,
    this.onRetry,
  });

  final SosDelivery delivery;
  final VoidCallback onCallForHelp;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(Dimensions.sixteen),
    decoration: BoxDecoration(
      color: context.heroInk.withValues(alpha: 0.1),
      border: Border.all(color: context.heroInk.withValues(alpha: 0.35)),
      borderRadius: BorderRadius.circular(context.design.cardRadius),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          switch (delivery) {
            SosDelivery.queued =>
              'The server has not confirmed this alert yet. It will keep trying when a connection is available. Call a contact instead if you need help now.',
            SosDelivery.notNotified =>
              'Your alert was saved, but no contact has been notified. Call a contact now.',
            _ => 'This alert could not be sent. Nobody has been notified.',
          },
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            color: context.heroInk,
            height: 1.5,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: Dimensions.fourteen),
        SizedBox(
          width: double.infinity,
          height: 52,
          child: ElevatedButton.icon(
            onPressed: onCallForHelp,
            icon: const Icon(Icons.call, size: 20),
            label: const Text('Call a contact instead'),
            style: ElevatedButton.styleFrom(
              backgroundColor: context.heroInk,
              foregroundColor: context.heroSurface,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(context.design.cardRadius),
              ),
            ),
          ),
        ),
        if (delivery == SosDelivery.failed && onRetry != null) ...<Widget>[
          const SizedBox(height: Dimensions.ten),
          SizedBox(
            width: double.infinity,
            height: 52,
            child: OutlinedButton(
              onPressed: () {
                HapticFeedback.heavyImpact();
                onRetry!();
              },
              style: OutlinedButton.styleFrom(
                foregroundColor: context.heroInk,
                side: BorderSide(color: context.heroInk.withValues(alpha: 0.5)),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(
                    context.design.cardRadius,
                  ),
                ),
              ),
              child: const Text('Try sending again'),
            ),
          ),
        ],
      ],
    ),
  );
}
