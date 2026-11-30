import 'package:seizure_app/core/themes/app_palette.dart';
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:seizure_app/core/constants/dimensions.dart';
import 'package:seizure_app/features/sos/widgets/dot_ring.dart';

/// The SOS target: a disc inside a ring of LED dots. With a [prompt] the
/// prompt is part of the target too, so the whole hero area can be tapped.
class SOSButton extends StatefulWidget {
  const SOSButton({
    super.key,
    required this.onPressed,
    this.hasRecipients = true,
    this.prompt,
    this.shimmer = false,
  });

  final VoidCallback onPressed;
  final bool hasRecipients;

  /// Shown above the disc, inside the tap target.
  final String? prompt;

  /// A slow shimmer round the dot ring. Off under reduced motion.
  final bool shimmer;

  /// Disc diameter as a share of the ring, as in the design (224 of 300).
  static const double discShare = 224 / 300;
  static const double maxDiameter = 300;
  static const int dots = 40;

  @override
  State<SOSButton> createState() => _SOSButtonState();
}

class _SOSButtonState extends State<SOSButton> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final double diameter = math.min(
          SOSButton.maxDiameter,
          constraints.maxWidth,
        );
        final double innerDiameter = diameter * SOSButton.discShare;
        return Semantics(
          button: true,
          label: 'Send SOS alert',
          hint: widget.hasRecipients
              ? 'Starts a 10-second countdown before notifying your emergency contacts.'
              : 'No contacts are set to receive alerts. SOS will be recorded only.',
          onTap: () {
            HapticFeedback.heavyImpact();
            widget.onPressed();
          },
          child: ExcludeSemantics(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapDown: (_) {
                setState(() => _isPressed = true);
                HapticFeedback.heavyImpact();
              },
              onTapUp: (_) {
                setState(() => _isPressed = false);
                widget.onPressed();
              },
              onTapCancel: () => setState(() => _isPressed = false),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  if (widget.prompt != null) ...<Widget>[
                    Text(
                      widget.prompt!,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: Dimensions.sixteen),
                  ],
                  SizedBox.square(
                    dimension: diameter,
                    child: Stack(
                      alignment: Alignment.center,
                      children: <Widget>[
                        Positioned.fill(
                          child: DotRing(
                            count: SOSButton.dots,
                            dotSize: Dimensions.six,
                            shimmer: widget.shimmer,
                          ),
                        ),
                        _disc(context, innerDiameter),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _disc(BuildContext context, double size) => AnimatedContainer(
    duration: const Duration(milliseconds: 120),
    curve: Curves.easeInOut,
    width: size,
    height: size,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: _fill(context),
      border: context.design.accent != null
          ? null
          : Border.all(color: context.ink, width: 2.5),
      boxShadow: _isPressed || !context.design.raisedSurfaces
          ? const <BoxShadow>[]
          : context.designShadows,
    ),
    child: Center(
      child: Padding(
        padding: const EdgeInsets.all(Dimensions.sixteen),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            'SOS',
            // Fixed: the disc scales with the screen, not the text size.
            textScaler: TextScaler.noScaling,
            style: context.design.displayFace(
              TextStyle(
                fontSize: 72,
                fontWeight: FontWeight.w700,
                letterSpacing: context.design.accent != null ? 2 : 8,
                color: _label(context),
                height: 1,
              ),
            ),
          ),
        ),
      ),
    ),
  );

  /// Nothing style: a solid red disc (darker while pressed). Standard: a
  /// ring that fills with ink while pressed.
  Color _fill(BuildContext context) {
    final Color? accent = context.design.accent;
    if (accent != null) {
      return _isPressed ? Color.lerp(accent, Colors.black, 0.25)! : accent;
    }
    return _isPressed ? context.ink : context.paper;
  }

  Color _label(BuildContext context) {
    if (context.design.accent != null) return Colors.white;
    return _isPressed ? context.paper : context.ink;
  }
}

class CountdownAlertDialog extends StatefulWidget {
  const CountdownAlertDialog({
    required this.onConfirm,
    required this.onCancel,
    this.hasRecipients = true,
    super.key,
  });

  final VoidCallback onConfirm;
  final VoidCallback onCancel;
  final bool hasRecipients;

  @override
  State<CountdownAlertDialog> createState() => _CountdownAlertDialogState();
}

class _CountdownAlertDialogState extends State<CountdownAlertDialog> {
  static const int _seconds = 10;
  static const int _dots = 40;

  int _remaining = _seconds;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_remaining <= 1) {
        timer.cancel();
        HapticFeedback.heavyImpact();
        widget.onConfirm();
      } else {
        HapticFeedback.selectionClick();
        setState(() => _remaining--);
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  String get _ticking => widget.hasRecipients
      ? 'Your circle will be notified in $_remaining second${_remaining == 1 ? '' : 's'}.'
      : 'No one will be notified. SOS will be recorded only.';

  /// Announced once when the countdown opens. The ticking line above is
  /// hidden from screen readers so they are not interrupted every second.
  String get _announcement => widget.hasRecipients
      ? 'SOS countdown. Your circle will be notified in $_seconds seconds '
            'unless you cancel.'
      : 'SOS countdown. No one will be notified. SOS will be recorded only.';

  @override
  Widget build(BuildContext context) {
    final double progress = (_seconds - _remaining) / _seconds;
    final Color ink = context.heroInk;
    final Color muted = context.heroInk.withValues(alpha: 0.7);
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (bool didPop, Object? _) {
        if (!didPop) widget.onCancel();
      },
      child: Dialog(
        insetPadding: EdgeInsets.zero,
        backgroundColor: context.heroSurface,
        shape: const RoundedRectangleBorder(),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              Dimensions.twentyFour,
              Dimensions.twentyFour,
              Dimensions.twentyFour,
              Dimensions.twentyEight,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Semantics(
                  liveRegion: true,
                  label: _announcement,
                  child: ExcludeSemantics(
                    child: Text(
                      'SOS COUNTDOWN',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: muted,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 3,
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final double ring = math.min(
                        280,
                        math.min(
                          constraints.maxWidth,
                          constraints.maxHeight * 0.62,
                        ),
                      );
                      return SingleChildScrollView(
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            minHeight: constraints.maxHeight,
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Semantics(
                                label: 'Time left',
                                value:
                                    '$_remaining second${_remaining == 1 ? '' : 's'}',
                                child: SizedBox.square(
                                  dimension: ring,
                                  child: Stack(
                                    alignment: Alignment.center,
                                    children: [
                                      Positioned.fill(
                                        child: DotRing(
                                          count: _dots,
                                          dotSize: Dimensions.six,
                                          lit: (progress * _dots).round(),
                                          litColor: context.design.accent ?? ink,
                                          offColor: ink.withValues(alpha: 0.22),
                                        ),
                                      ),
                                      Padding(
                                        padding: EdgeInsets.all(ring * 0.16),
                                        child: FittedBox(
                                          fit: BoxFit.scaleDown,
                                          child: Text(
                                            '$_remaining',
                                            // Already 160 px; scaling it with
                                            // the system text size pushed it
                                            // off small phones.
                                            textScaler: TextScaler.noScaling,
                                            semanticsLabel: '',
                                            style: context.design.displayFace(
                                              TextStyle(
                                                fontSize: 160,
                                                fontWeight: FontWeight.w700,
                                                height: 1,
                                                color: ink,
                                                fontFeatures: const [
                                                  FontFeature.tabularFigures(),
                                                ],
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(height: Dimensions.twenty),
                              ExcludeSemantics(
                                child: Text(
                                  _ticking,
                                  style: Theme.of(context).textTheme.bodyLarge
                                      ?.copyWith(color: ink),
                                  textAlign: TextAlign.center,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: Dimensions.sixteen),
                _DialogButton(text: 'Cancel', onPressed: widget.onCancel),
                const SizedBox(height: Dimensions.twelve),
                Text(
                  widget.hasRecipients
                      ? 'Your circle will be alerted when the timer ends'
                      : 'Cancel and review My Circle',
                  style: Theme.of(
                    context,
                  ).textTheme.bodySmall?.copyWith(color: muted),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The countdown's one large Cancel: inverted, full width, 72 dp high.
class _DialogButton extends StatefulWidget {
  const _DialogButton({required this.text, required this.onPressed});

  final String text;
  final VoidCallback onPressed;

  @override
  State<_DialogButton> createState() => _DialogButtonState();
}

class _DialogButtonState extends State<_DialogButton> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    // A bare GestureDetector has no button role, so screen readers did not
    // announce the countdown's Cancel as something you can press.
    return Semantics(
      button: true,
      label: 'Cancel SOS',
      onTap: widget.onPressed,
      excludeSemantics: true,
      child: _buildTapTarget(context),
    );
  }

  Widget _buildTapTarget(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) {
        setState(() => _isPressed = true);
        HapticFeedback.heavyImpact();
      },
      onTapUp: (_) {
        setState(() => _isPressed = false);
        widget.onPressed();
      },
      onTapCancel: () => setState(() => _isPressed = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeInOut,
        constraints: const BoxConstraints(minHeight: 72),
        padding: const EdgeInsets.symmetric(
          vertical: Dimensions.sixteen,
          horizontal: Dimensions.sixteen,
        ),
        decoration: BoxDecoration(
          color: _isPressed ? context.heroSurface : context.heroInk,
          border: Border.all(
            color: _isPressed
                ? context.heroInk.withValues(alpha: 0.24)
                : Colors.transparent,
            width: 1.5,
          ),
          borderRadius: BorderRadius.circular(Dimensions.circular),
        ),
        child: Center(
          child: Text(
            widget.text,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w700,
              color: _isPressed ? context.heroInk : context.heroSurface,
              letterSpacing: 0.3,
            ),
          ),
        ),
      ),
    );
  }
}
