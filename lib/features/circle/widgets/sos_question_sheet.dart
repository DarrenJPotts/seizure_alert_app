import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:seizure_app/core/constants/dimensions.dart';
import 'package:seizure_app/core/themes/app_palette.dart';
import 'package:seizure_app/core/widgets/bottom_sheet/app_bottom_sheet.dart';
import 'package:seizure_app/features/circle/widgets/circle_sheet_parts.dart';
import 'package:seizure_app/features/circle/widgets/neu_circle_parts.dart';
import 'package:seizure_app/core/widgets/neu/neu.dart';

/// Asked once, right after this person joins someone's Circle: "Do you need
/// SOS yourself?". Keeping SOS is the default (first and filled); closing
/// the sheet also keeps it. Pops true to keep SOS, false to hide it.
class SosQuestionSheet extends StatelessWidget {
  const SosQuestionSheet({super.key, required this.connectedName});

  /// Who sent the code, for "Connected. Lerato's alerts will come to you."
  final String connectedName;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    final String name = connectedName.trim();
    final String connected = name.isEmpty
        ? 'Connected. Their alerts will come to you.'
        : 'Connected. $name’s alerts will come to you.';
    if (context.design.neumorphic) {
      return AppBottomSheetContent(child: _neu(context, connected));
    }
    return AppBottomSheetContent(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          const CircleSheetTitle('Do you need SOS yourself?'),
          const SizedBox(height: Dimensions.twelve),
          Semantics(
            liveRegion: true,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                ExcludeSemantics(
                  child: Icon(Icons.check_circle, size: 20, color: context.ink),
                ),
                const SizedBox(width: Dimensions.eight),
                Expanded(
                  child: Text(
                    connected,
                    style: text.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: Dimensions.twelve),
          Text(
            "If you don't have seizures yourself, you can hide the SOS button "
            'on this phone. Their alerts reach you either way.',
            style: text.bodyMedium?.copyWith(height: 1.45),
          ),
          const SizedBox(height: Dimensions.twenty),
          ElevatedButton(
            autofocus: true,
            style: ElevatedButton.styleFrom(
              minimumSize: const Size.fromHeight(64),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(context.design.cardRadius),
              ),
            ),
            onPressed: () {
              HapticFeedback.selectionClick();
              Navigator.of(context).pop(true);
            },
            child: const _TwoLine(
              title: 'Yes, keep SOS',
              detail: 'For people who may need help themselves',
            ),
          ),
          const SizedBox(height: Dimensions.ten),
          OutlinedButton(
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(64),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(context.design.cardRadius),
              ),
            ),
            onPressed: () {
              HapticFeedback.selectionClick();
              Navigator.of(context).pop(false);
            },
            child: const _TwoLine(
              title: 'No, hide SOS on this phone',
              detail:
                  'Daily log is hidden too. The SOS tab shows how to turn SOS '
                  'back on',
            ),
          ),
          const SizedBox(height: Dimensions.sixteen),
          Text(
            'You can change this any time in Profile › Safety.',
            textAlign: TextAlign.center,
            style: text.bodySmall?.copyWith(color: context.secondaryInk),
          ),
        ],
      ),
    );
  }
}

/// Neumorphic (board "Do you need SOS yourself?"): an inset status panel
/// with an inverted tick, the explanation, two raised two-line pills and
/// where to change it later.
Widget _neu(BuildContext context, String connected) => Column(
  crossAxisAlignment: CrossAxisAlignment.stretch,
  spacing: Dimensions.sixteen,
  children: <Widget>[
    const NeuSheetTitle('Do you need SOS yourself?'),
    Semantics(
      liveRegion: true,
      child: NeuPanel(
        child: Row(
          children: <Widget>[
            ExcludeSemantics(
              child: Container(
                width: Dimensions.twentyEight,
                height: Dimensions.twentyEight,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: neuInv(context),
                ),
                child: Icon(Icons.check, size: 16, color: neuInvFg(context)),
              ),
            ),
            const SizedBox(width: Dimensions.twelve),
            Expanded(
              child: Text(
                connected,
                style: neuText(
                  context,
                  14,
                  weight: FontWeight.w600,
                  height: 1.45,
                ),
              ),
            ),
          ],
        ),
      ),
    ),
    Text(
      "If you don't have seizures yourself, you can hide the SOS button "
      'on this phone. Their alerts reach you either way.',
      style: neuText(context, 15, height: 1.5),
    ),
    NeuTwoLinePill(
      strong: true,
      title: 'Yes, keep SOS',
      detail: 'For people who may need help themselves',
      onPressed: () => Navigator.of(context).pop(true),
    ),
    NeuTwoLinePill(
      title: 'No, hide SOS on this phone',
      detail:
          'Daily log is hidden too. The SOS tab shows how to turn SOS '
          'back on',
      onPressed: () => Navigator.of(context).pop(false),
    ),
    Text(
      'You can change this any time in Profile › Safety.',
      textAlign: TextAlign.center,
      style: neuText(context, 13, color: context.neuMuted, height: 1.45),
    ),
  ],
);

class _TwoLine extends StatelessWidget {
  const _TwoLine({required this.title, required this.detail});

  final String title;
  final String detail;

  @override
  Widget build(BuildContext context) {
    final Color? color = DefaultTextStyle.of(context).style.color;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: Dimensions.ten),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(
            title,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
              color: color,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: Dimensions.two),
          Text(
            detail,
            textAlign: TextAlign.center,
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(color: color),
          ),
        ],
      ),
    );
  }
}
