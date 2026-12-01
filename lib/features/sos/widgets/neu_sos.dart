import 'package:flutter/material.dart';
import 'package:seizure_app/core/constants/dimensions.dart';
import 'package:seizure_app/core/themes/app_palette.dart';
import 'package:seizure_app/core/widgets/neu/neu.dart';

/// Neumorphic pieces used across the SOS tab, the countdown, the active
/// SOS screen and the Heads Up sheet, taken from `NeuSOS.dc.html`. Only
/// used when `context.design.neumorphic` is true.
extension NeuSosTokens on BuildContext {
  bool get _neuDark => Theme.of(this).brightness == Brightness.dark;

  /// Board `scrim`, behind dialogs.
  Color get neuScrim =>
      _neuDark ? const Color(0x9E0A0C10) : const Color(0x61232A35);

  /// Board `field`: the outline of a text field.
  Color get neuField =>
      _neuDark ? const Color(0xFF8A93A3) : const Color(0xFF7B8494);
}

/// Board text: DM Sans from the theme at an exact size and weight.
TextStyle neuSosText(
  BuildContext context,
  double size, {
  FontWeight weight = FontWeight.w400,
  Color? color,
  double? height,
  double letterSpacing = 0,
}) => (Theme.of(context).textTheme.bodyMedium ?? const TextStyle()).copyWith(
  fontSize: size,
  fontWeight: weight,
  color: color ?? context.neuFg,
  height: height,
  letterSpacing: letterSpacing,
);

/// A raised pill button (board `raiseSm`, radius 999). [inverted] is the
/// board's dark-on-light primary emergency action (`t.inv`).
class NeuSosPill extends StatelessWidget {
  const NeuSosPill({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.minHeight = 56,
    this.fontSize = 16,
    this.weight = FontWeight.w700,
    this.inverted = false,
    this.textColor,
    this.heavyHaptic = false,
    this.semanticLabel,
    this.busy = false,
    this.horizontalPadding = Dimensions.sixteen,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final double minHeight;
  final double fontSize;
  final FontWeight weight;
  final bool inverted;
  final Color? textColor;
  final bool heavyHaptic;
  final String? semanticLabel;

  /// Shows a spinner in place of the label.
  final bool busy;
  final double horizontalPadding;

  @override
  Widget build(BuildContext context) {
    final bool enabled = onPressed != null;
    final Color ink = !enabled
        ? context.neuFaint
        : textColor ?? (inverted ? context.neuBg : context.neuFg);
    return NeuPressable(
      radius: Dimensions.circular,
      minHeight: minHeight,
      heavyHaptic: heavyHaptic,
      semanticLabel: semanticLabel,
      color: inverted && enabled ? context.neuFg : null,
      padding: EdgeInsets.symmetric(
        horizontal: horizontalPadding,
        vertical: Dimensions.eight,
      ),
      onTap: busy ? null : onPressed,
      // Fills the width when the parent stretches it; otherwise hugs the
      // label, like the board's inline pills ("Turn on SOS").
      child: Center(
        widthFactor: 1,
        child: busy
            ? SizedBox.square(
                dimension: Dimensions.twenty,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: context.neuFg,
                ),
              )
            : Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  if (icon != null) ...<Widget>[
                    Icon(icon, size: Dimensions.twenty, color: ink),
                    const SizedBox(width: Dimensions.ten),
                  ],
                  Flexible(
                    child: Text(
                      label,
                      textAlign: TextAlign.center,
                      style: neuSosText(
                        context,
                        fontSize,
                        weight: weight,
                        color: ink,
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

/// The round status mark: an inset tick when all is well, a red "!" when
/// something needs attention. The words beside it carry the meaning.
class NeuSosBadge extends StatelessWidget {
  const NeuSosBadge({super.key, required this.ok, this.size = 28});

  final bool ok;
  final double size;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: SizedBox.square(
      dimension: size,
      child: ok
          ? NeuInset(
              circle: true,
              depth: 4,
              child: Center(
                child: Icon(
                  Icons.check_rounded,
                  size: size * 0.55,
                  color: context.neuFg,
                ),
              ),
            )
          : DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: context.neuSos,
              ),
              child: Center(
                child: Text(
                  '!',
                  textScaler: TextScaler.noScaling,
                  style: neuSosText(
                    context,
                    15,
                    weight: FontWeight.w700,
                    color: context.design.onAccent,
                  ),
                ),
              ),
            ),
    ),
  );
}

/// A small uppercase caption at the top of a card (board: "HOW TO HELP").
class NeuSosCaption extends StatelessWidget {
  const NeuSosCaption(this.text, {super.key, this.weight = FontWeight.w700});

  final String text;
  final FontWeight weight;

  @override
  Widget build(BuildContext context) => Text(
    text.toUpperCase(),
    style: neuSosText(
      context,
      12,
      weight: weight,
      color: context.neuFaint,
      letterSpacing: 0.72,
    ),
  );
}

/// A numbered step: the number in a small inset circle (board `insetXs`).
class NeuSosStep extends StatelessWidget {
  const NeuSosStep({
    super.key,
    required this.number,
    required this.text,
    this.size = 28,
    this.fontSize = 15,
    this.color,
  });

  final int number;
  final String text;
  final double size;
  final double fontSize;
  final Color? color;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: <Widget>[
      ExcludeSemantics(
        child: SizedBox.square(
          dimension: size,
          child: NeuInset(
            circle: true,
            depth: 2,
            child: Center(
              child: Text(
                '$number',
                textScaler: TextScaler.noScaling,
                style: neuSosText(context, 13, weight: FontWeight.w700),
              ),
            ),
          ),
        ),
      ),
      const SizedBox(width: Dimensions.twelve),
      Expanded(
        child: Padding(
          padding: const EdgeInsets.only(top: Dimensions.three),
          child: Text(
            text,
            semanticsLabel: 'Step $number. $text',
            style: neuSosText(context, fontSize, height: 1.4, color: color),
          ),
        ),
      ),
    ],
  );
}

/// A small red light that blinks while an SOS is live (board `.led`).
/// Still under reduced motion; the label beside it carries the meaning.
class NeuSosLed extends StatefulWidget {
  const NeuSosLed({super.key, this.size = Dimensions.ten});

  final double size;

  @override
  State<NeuSosLed> createState() => _NeuSosLedState();
}

class _NeuSosLedState extends State<NeuSosLed>
    with SingleTickerProviderStateMixin {
  late final AnimationController _blink = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _blink
        ..stop()
        ..value = 0;
    } else if (!_blink.isAnimating) {
      _blink.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _blink.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(
    opacity: Tween<double>(begin: 1, end: 0.35).animate(_blink),
    child: Container(
      width: widget.size,
      height: widget.size,
      decoration: BoxDecoration(shape: BoxShape.circle, color: context.neuSos),
    ),
  );
}

/// The SOS tab's title row: "SOS" and a round alert history button.
class NeuSosHeader extends StatelessWidget {
  const NeuSosHeader({super.key, required this.onOpenHistory});

  final VoidCallback? onOpenHistory;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: const BoxConstraints(minHeight: Dimensions.fortyEight),
    child: NeuScreenHeader(
      title: 'SOS',
      actions: <Widget>[
        if (onOpenHistory != null)
          NeuIconButton(
            icon: Icons.history,
            tooltip: 'Alert history',
            onPressed: onOpenHistory,
          ),
      ],
    ),
  );
}
