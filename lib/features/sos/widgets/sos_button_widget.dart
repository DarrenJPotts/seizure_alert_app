import 'package:seizure_app/core/themes/app_palette.dart';
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:seizure_app/core/constants/dimensions.dart';

class SOSButton extends StatefulWidget {
  const SOSButton({
    super.key,
    required this.onPressed,
    this.hasRecipients = true,
  });

  final VoidCallback onPressed;
  final bool hasRecipients;

  @override
  State<SOSButton> createState() => _SOSButtonState();
}

class _SOSButtonState extends State<SOSButton> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final diameter = math.min(264.0, constraints.maxWidth);
        final innerDiameter = diameter * 208 / 264;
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
              onTapDown: (_) {
                setState(() => _isPressed = true);
                HapticFeedback.heavyImpact();
              },
              onTapUp: (_) {
                setState(() => _isPressed = false);
                widget.onPressed();
              },
              onTapCancel: () => setState(() => _isPressed = false),

              child: Container(
                width: diameter,
                height: diameter,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: context.ink.withValues(alpha: 0.1),
                    width: 1,
                  ),
                ),
                child: Center(
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 120),
                    curve: Curves.easeInOut,
                    width: innerDiameter,
                    height: innerDiameter,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: _fill(context),
                      border: context.design.accent != null
                          ? null
                          : Border.all(color: context.ink, width: 2.5),
                      boxShadow: _isPressed
                          ? []
                          : [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.08),
                                blurRadius: 16,
                                offset: const Offset(0, 4),
                              ),
                            ],
                    ),
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.all(Dimensions.sixteen),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            'SOS',
                            style: context.design.displayFace(
                              TextStyle(
                                fontSize: 48,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 8,
                                color: _label(context),
                                height: 1,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  /// Nothing style: a solid red button (darker while pressed). Standard: a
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

  @override
  Widget build(BuildContext context) {
    final progress = (_seconds - _remaining) / _seconds;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (bool didPop, Object? _) {
        if (!didPop) widget.onCancel();
      },
      child: Dialog(
        insetPadding: EdgeInsets.zero,
        backgroundColor: context.heroSurface,
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              Dimensions.twentyFour,
              Dimensions.twentyFour,
              Dimensions.twentyFour,
              Dimensions.twentyEight,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'SOS IN',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: context.heroInk.withValues(alpha: 0.7),
                    fontWeight: FontWeight.w600,
                    letterSpacing: 3,
                  ),
                ),
                Expanded(
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '$_remaining',
                          // Already 160 px; scaling it with the system text
                          // size pushed it off small phones.
                          textScaler: TextScaler.noScaling,
                          semanticsLabel: '',
                          style: context.design.displayFace(
                            TextStyle(
                              fontSize: 160,
                              fontWeight: FontWeight.w700,
                              height: 1,
                              color: context.heroInk,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: Dimensions.twentyFour),
                        Semantics(
                          liveRegion: true,
                          child: Text(
                            widget.hasRecipients
                                ? 'Your circle will be notified in $_remaining second${_remaining == 1 ? '' : 's'}.'
                                : 'No one will be notified. SOS will be recorded only.',
                            style: Theme.of(context).textTheme.bodyLarge
                                ?.copyWith(
                                  color: context.heroInk.withValues(alpha: 0.7),
                                ),
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Column(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(Dimensions.circular),
                      child: LinearProgressIndicator(
                        value: progress,
                        minHeight: 4,
                        backgroundColor: context.heroInk.withValues(
                          alpha: 0.18,
                        ),
                        valueColor: AlwaysStoppedAnimation(context.heroInk),
                      ),
                    ),
                    const SizedBox(height: Dimensions.twenty),
                    SizedBox(
                      width: double.infinity,
                      child: _DialogButton(
                        text: 'Cancel',
                        onPressed: widget.onCancel,
                      ),
                    ),
                    const SizedBox(height: Dimensions.twelve),
                    Text(
                      widget.hasRecipients
                          ? 'Your circle will be alerted when the timer ends'
                          : 'Cancel and review My Circle',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: context.heroInk.withValues(alpha: 0.7),
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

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
      label: widget.text,
      onTap: widget.onPressed,
      excludeSemantics: true,
      child: _buildTapTarget(context),
    );
  }

  Widget _buildTapTarget(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) {
        setState(() => _isPressed = true);
        HapticFeedback.selectionClick();
      },
      onTapUp: (_) {
        setState(() => _isPressed = false);
        widget.onPressed();
      },
      onTapCancel: () => setState(() => _isPressed = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 120),
        padding: const EdgeInsets.symmetric(vertical: Dimensions.sixteen),
        decoration: BoxDecoration(
          color: _isPressed ? context.heroSurface : context.heroInk,
          border: Border.all(
            color: _isPressed
                ? context.heroInk.withValues(alpha: 0.24)
                : Colors.transparent,
            width: 1.5,
          ),
          borderRadius: BorderRadius.circular(context.design.cardRadius),
        ),
        child: Center(
          child: Text(
            widget.text,
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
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
