import 'package:seizure_app/core/themes/app_palette.dart';
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:seizure_app/core/constants/dimensions.dart';
import 'package:seizure_app/core/services/screen_awake.dart';
import 'package:seizure_app/core/widgets/neu/neu.dart';
import 'package:seizure_app/core/widgets/neu_well.dart';
import 'package:seizure_app/features/sos/widgets/dot_ring.dart';
import 'package:seizure_app/features/sos/widgets/neu_sos.dart';

/// The SOS target: a disc inside a ring of LED dots. With a [prompt] the
/// prompt is part of the target too, so the whole hero area can be tapped.
class SOSButton extends StatefulWidget {
  const SOSButton({
    super.key,
    required this.onPressed,
    this.hasRecipients = true,
    this.prompt,
    this.discCaption,
    this.shimmer = false,
  });

  final VoidCallback onPressed;
  final bool hasRecipients;

  /// Shown above the disc, inside the tap target.
  final String? prompt;

  /// Small text under "SOS" on the disc (neumorphic: "Tap for help").
  final String? discCaption;

  /// A slow shimmer round the dot ring. Off under reduced motion.
  final bool shimmer;

  /// Disc diameter as a share of the ring, as in the design (224 of 300).
  static const double discShare = 224 / 300;

  /// Neumorphic: a 216 disc in a 300 well (`NeuSOS.dc.html`).
  static const double neuDiscShare = 216 / 300;
  static const double maxDiameter = 300;
  static const int dots = 40;

  /// How far a finger may wander and still count as a press. Large enough
  /// for a tremor; a deliberate scroll that starts on the target goes
  /// further and does not send.
  static const double tremorSlop = 96;

  @override
  State<SOSButton> createState() => _SOSButtonState();
}

class _SOSButtonState extends State<SOSButton>
    with SingleTickerProviderStateMixin {
  bool _isPressed = false;
  int? _pointer;
  Offset _downAt = Offset.zero;
  bool _drifted = false;

  /// Neumorphic: the red glow under the disc breathes slowly (board
  /// `.glow`, 2.8 s). Still under reduced motion.
  AnimationController? _glow;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final bool breathe =
        context.design.neumorphic && !MediaQuery.disableAnimationsOf(context);
    if (breathe) {
      _glow ??= AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 1400),
      );
      if (!_glow!.isAnimating) _glow!.repeat(reverse: true);
    } else {
      _glow?.stop();
      _glow?.value = 0;
    }
  }

  @override
  void dispose() {
    _glow?.dispose();
    super.dispose();
  }

  void _down(PointerDownEvent e) {
    // The first finger counts; a palm or second finger does not restart it.
    if (_pointer != null) return;
    _pointer = e.pointer;
    _downAt = e.position;
    _drifted = false;
    setState(() => _isPressed = true);
    HapticFeedback.heavyImpact();
  }

  void _move(PointerMoveEvent e) {
    if (e.pointer != _pointer) return;
    if ((e.position - _downAt).distance > SOSButton.tremorSlop) {
      _drifted = true;
    }
  }

  void _up(PointerUpEvent e) {
    if (e.pointer != _pointer) return;
    final bool send = !_drifted;
    _reset();
    if (send) widget.onPressed();
  }

  void _reset() {
    _pointer = null;
    _drifted = false;
    if (mounted) setState(() => _isPressed = false);
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final double diameter = math.min(
          SOSButton.maxDiameter,
          constraints.maxWidth,
        );
        final bool neu = context.design.neumorphic;
        final double innerDiameter =
            diameter * (neu ? SOSButton.neuDiscShare : SOSButton.discShare);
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
            // Raw pointer events, not a tap recogniser: a tap is dropped once
            // the finger drifts about 18 px or the scroll view claims it, and
            // a shaking hand did exactly that while the phone still buzzed as
            // if the press had worked.
            child: Listener(
              behavior: HitTestBehavior.opaque,
              onPointerDown: _down,
              onPointerMove: _move,
              onPointerUp: _up,
              onPointerCancel: (PointerCancelEvent e) {
                if (e.pointer == _pointer) _reset();
              },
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
                          // Neumorphic: the disc sits raised in an inset
                          // well. Dot matrix: a ring of LED dots.
                          child: neu
                              ? const NeuWell(
                                  circle: true,
                                  depth: 12,
                                  child: SizedBox.expand(),
                                )
                              : DotRing(
                                  count: SOSButton.dots,
                                  dotSize: Dimensions.six,
                                  shimmer: widget.shimmer,
                                ),
                        ),
                        // A soft red glow under the raised disc.
                        if (neu) _neuGlow(context, diameter * 220 / 300),
                        neu
                            ? _neuDisc(context, innerDiameter)
                            : _disc(context, innerDiameter),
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

  /// Board `.glow`: a 220 red circle blurred by 22, breathing between
  /// 25% and 55% opacity.
  Widget _neuGlow(BuildContext context, double size) {
    // A shadow-only circle: the same soft red blob as CSS `blur(22px)`.
    final Widget blob = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: context.neuSos,
            blurRadius: 44,
            blurStyle: BlurStyle.normal,
          ),
        ],
      ),
    );
    final AnimationController? glow = _glow;
    if (glow == null) return Opacity(opacity: 0.3, child: blob);
    return AnimatedBuilder(
      animation: glow,
      child: blob,
      builder: (BuildContext context, Widget? child) {
        final double t = Curves.easeInOut.transform(glow.value);
        return Opacity(
          opacity: 0.25 + 0.3 * t,
          child: Transform.scale(scale: 1 + 0.06 * t, child: child),
        );
      },
    );
  }

  /// Neumorphic: a raised red disc with a soft gloss; pressed, it shrinks a
  /// little and sinks.
  Widget _neuDisc(BuildContext context, double size) => AnimatedScale(
    duration: const Duration(milliseconds: 150),
    curve: Curves.easeInOut,
    scale: _isPressed ? 0.98 : 1,
    child: AnimatedContainer(
      duration: const Duration(milliseconds: 150),
      curve: Curves.easeInOut,
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: context.neuSos,
        boxShadow: _isPressed ? const <BoxShadow>[] : context.neuRaise(10, 22),
      ),
      child: CustomPaint(
        foregroundPainter: _DiscGlossPainter(pressed: _isPressed),
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(Dimensions.sixteen),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Text(
                    'SOS',
                    // Fixed: the disc scales with the screen, not the text.
                    textScaler: TextScaler.noScaling,
                    style: neuSosText(
                      context,
                      58,
                      weight: FontWeight.w700,
                      letterSpacing: 1.74,
                      height: 1,
                      color: context.design.onAccent,
                    ),
                  ),
                  if (widget.discCaption != null) ...<Widget>[
                    const SizedBox(height: Dimensions.six),
                    Text(
                      widget.discCaption!,
                      textScaler: TextScaler.noScaling,
                      style: neuSosText(
                        context,
                        14,
                        weight: FontWeight.w600,
                        color: context.design.onAccent,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );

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
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                'SOS',
                // Fixed: the disc scales with the screen, not the text size.
                // A solid face, not the dot-matrix one: dotted letters break
                // up with the blurred or doubled vision of an aura, and in
                // sunlight.
                textScaler: TextScaler.noScaling,
                style: TextStyle(
                  fontSize: 72,
                  fontWeight: FontWeight.w700,
                  letterSpacing: context.design.accent != null ? 2 : 8,
                  color: _label(context),
                  height: 1,
                ),
              ),
              if (widget.discCaption != null) ...<Widget>[
                const SizedBox(height: Dimensions.six),
                Text(
                  widget.discCaption!,
                  textScaler: TextScaler.noScaling,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: _label(context),
                  ),
                ),
              ],
            ],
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

  /// Sends the SOS. Called when the timer ends, on "Send now", or when the
  /// app leaves the screen (the phone locks or is dropped) mid-countdown.
  final VoidCallback onConfirm;
  final VoidCallback onCancel;
  final bool hasRecipients;

  /// How long "Hold to cancel" must be held.
  static const Duration holdToCancel = Duration(seconds: 1);

  @override
  State<CountdownAlertDialog> createState() => _CountdownAlertDialogState();
}

class _CountdownAlertDialogState extends State<CountdownAlertDialog>
    with WidgetsBindingObserver {
  static const int _seconds = 10;
  static const int _dots = 40;
  static const String _awakeReason = 'sos-countdown';

  int _remaining = _seconds;
  Timer? _timer;
  bool _done = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    ScreenAwake.hold(_awakeReason);
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_remaining <= 1) {
        _send();
      } else {
        HapticFeedback.selectionClick();
        setState(() => _remaining--);
      }
    });
  }

  /// A phone that locks or leaves the app mid-countdown was most likely
  /// dropped. Timers stop once the app is in the background, so the SOS
  /// would otherwise wait until someone opened the app again.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) _send();
  }

  void _send() {
    if (_done) return;
    _done = true;
    _timer?.cancel();
    HapticFeedback.heavyImpact();
    widget.onConfirm();
  }

  void _cancel() {
    if (_done) return;
    _done = true;
    _timer?.cancel();
    widget.onCancel();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    ScreenAwake.release(_awakeReason);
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

  /// Neumorphic (`NeuSOS.dc.html`, countdown): the page colour, a red arc
  /// running round an inset well, the seconds on a raised disc, then the
  /// dark "Send now" pill and a raised "Hold to cancel".
  Widget _buildNeu(BuildContext context) {
    // The arc runs on through each second, as on the board, rather than
    // jumping once a second. Reduced motion: it steps.
    final double target = (_seconds - _remaining + 1) / _seconds;
    final bool still = MediaQuery.disableAnimationsOf(context);
    return PopScope(
      canPop: false,
      child: Dialog(
        insetPadding: EdgeInsets.zero,
        backgroundColor: context.neuBg,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              Dimensions.twenty,
              Dimensions.twelve,
              Dimensions.twenty,
              Dimensions.twentyFour,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Semantics(
                  liveRegion: true,
                  label: _announcement,
                  child: ExcludeSemantics(
                    child: Text(
                      'SOS COUNTDOWN',
                      style: neuSosText(
                        context,
                        13,
                        weight: FontWeight.w700,
                        color: context.neuMuted,
                        letterSpacing: 2.08,
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final double ring = math.min(
                        300,
                        math.min(
                          constraints.maxWidth,
                          constraints.maxHeight * 0.66,
                        ),
                      );
                      return SingleChildScrollView(
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            minHeight: constraints.maxHeight,
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: <Widget>[
                              const SizedBox(height: Dimensions.sixteen),
                              Semantics(
                                label: 'Time left',
                                value:
                                    '$_remaining second${_remaining == 1 ? '' : 's'}',
                                child: SizedBox.square(
                                  dimension: ring,
                                  child: Stack(
                                    alignment: Alignment.center,
                                    children: <Widget>[
                                      const Positioned.fill(
                                        child: NeuWell(
                                          circle: true,
                                          depth: 12,
                                          child: SizedBox.expand(),
                                        ),
                                      ),
                                      Positioned.fill(
                                        child: still
                                            ? CustomPaint(
                                                painter: _NeuRingPainter(
                                                  progress:
                                                      (_seconds - _remaining) /
                                                      _seconds,
                                                  color: context.neuSos,
                                                ),
                                              )
                                            : TweenAnimationBuilder<double>(
                                                tween: Tween<double>(
                                                  begin: 0,
                                                  end: target,
                                                ),
                                                duration: const Duration(
                                                  seconds: 1,
                                                ),
                                                builder:
                                                    (
                                                      BuildContext context,
                                                      double value,
                                                      Widget? _,
                                                    ) => CustomPaint(
                                                      painter: _NeuRingPainter(
                                                        progress: value,
                                                        color: context.neuSos,
                                                      ),
                                                    ),
                                              ),
                                      ),
                                      Container(
                                        width: ring * 216 / 300,
                                        height: ring * 216 / 300,
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          color: context.neuBg,
                                          boxShadow: context.neuRaise(10, 22),
                                        ),
                                        padding: EdgeInsets.all(ring * 0.08),
                                        child: FittedBox(
                                          fit: BoxFit.scaleDown,
                                          child: Column(
                                            mainAxisSize: MainAxisSize.min,
                                            children: <Widget>[
                                              Text(
                                                '$_remaining',
                                                textScaler:
                                                    TextScaler.noScaling,
                                                semanticsLabel: '',
                                                style:
                                                    neuSosText(
                                                      context,
                                                      104,
                                                      weight: FontWeight.w700,
                                                      height: 1,
                                                    ).copyWith(
                                                      fontFeatures:
                                                          const <FontFeature>[
                                                            FontFeature.tabularFigures(),
                                                          ],
                                                    ),
                                              ),
                                              const SizedBox(
                                                height: Dimensions.six,
                                              ),
                                              ExcludeSemantics(
                                                child: Text(
                                                  'Counting down',
                                                  textScaler:
                                                      TextScaler.noScaling,
                                                  style: neuSosText(
                                                    context,
                                                    14,
                                                    weight: FontWeight.w600,
                                                    color: context.neuMuted,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(height: Dimensions.twentyTwo),
                              ConstrainedBox(
                                constraints: const BoxConstraints(
                                  maxWidth: 320,
                                ),
                                child: ExcludeSemantics(
                                  child: Text(
                                    _ticking,
                                    textAlign: TextAlign.center,
                                    style: neuSosText(
                                      context,
                                      17,
                                      weight: FontWeight.w500,
                                      height: 1.45,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: Dimensions.sixteen),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: Dimensions.sixteen),
                _SendNowButton(
                  text: widget.hasRecipients ? 'Send now' : 'Record now',
                  onPressed: _send,
                ),
                const SizedBox(height: Dimensions.sixteen),
                _HoldToCancelButton(onCancel: _cancel),
                const SizedBox(height: Dimensions.sixteen),
                Text(
                  widget.hasRecipients
                      ? 'Your circle will be alerted when the timer ends'
                      : 'Cancel and review My Circle',
                  textAlign: TextAlign.center,
                  style: neuSosText(context, 13, color: context.neuMuted),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (context.design.neumorphic) return _buildNeu(context);
    final double progress = (_seconds - _remaining) / _seconds;
    final Color ink = context.heroInk;
    final Color muted = context.heroInk.withValues(alpha: 0.7);
    // Back does nothing here. A stray back gesture used to cancel the SOS.
    return PopScope(
      canPop: false,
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
                                          litColor:
                                              context.design.accent ?? ink,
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
                                            // off small phones. Solid face:
                                            // dotted digits break up with
                                            // blurred vision.
                                            textScaler: TextScaler.noScaling,
                                            semanticsLabel: '',
                                            style: TextStyle(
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
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(height: Dimensions.twenty),
                              ExcludeSemantics(
                                child: Text(
                                  _ticking,
                                  style: Theme.of(
                                    context,
                                  ).textTheme.bodyLarge?.copyWith(color: ink),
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
                _SendNowButton(
                  text: widget.hasRecipients ? 'Send now' : 'Record now',
                  onPressed: _send,
                ),
                const SizedBox(height: Dimensions.twelve),
                _HoldToCancelButton(onCancel: _cancel),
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

/// The countdown's main action: inverted, full width, 72 dp high. Sending
/// early is the safe direction, so this is the large target.
class _SendNowButton extends StatefulWidget {
  const _SendNowButton({required this.text, required this.onPressed});

  final String text;
  final VoidCallback onPressed;

  @override
  State<_SendNowButton> createState() => _SendNowButtonState();
}

class _SendNowButtonState extends State<_SendNowButton> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: widget.text == 'Send now' ? 'Send SOS now' : 'Record SOS now',
      onTap: widget.onPressed,
      excludeSemantics: true,
      // Pointer events, so a shaking finger that drifts still sends.
      child: Listener(
        behavior: HitTestBehavior.opaque,
        onPointerDown: (_) {
          setState(() => _isPressed = true);
          HapticFeedback.heavyImpact();
        },
        onPointerUp: (_) {
          setState(() => _isPressed = false);
          widget.onPressed();
        },
        onPointerCancel: (_) => setState(() => _isPressed = false),
        child: context.design.neumorphic
            ? _neu(context)
            : AnimatedContainer(
                duration: const Duration(milliseconds: 120),
                curve: Curves.easeInOut,
                constraints: const BoxConstraints(minHeight: 72),
                padding: const EdgeInsets.all(Dimensions.sixteen),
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
      ),
    );
  }

  /// Neumorphic: a dark pill (board `t.inv`), raised; pressed, it sinks.
  Widget _neu(BuildContext context) {
    final Widget label = Center(
      child: Text(
        widget.text,
        textAlign: TextAlign.center,
        style: neuSosText(
          context,
          20,
          weight: FontWeight.w700,
          color: context.neuBg,
        ),
      ),
    );
    const EdgeInsets padding = EdgeInsets.symmetric(
      horizontal: Dimensions.sixteen,
      vertical: Dimensions.eight,
    );
    if (_isPressed) {
      return NeuWell(
        radius: Dimensions.circular,
        depth: 4,
        color: context.neuFg,
        child: Container(
          constraints: const BoxConstraints(minHeight: 72),
          padding: padding,
          child: label,
        ),
      );
    }
    return Container(
      constraints: const BoxConstraints(minHeight: 72),
      padding: padding,
      decoration: BoxDecoration(
        color: context.neuFg,
        borderRadius: BorderRadius.circular(Dimensions.circular),
        boxShadow: context.neuRaise(5, 10),
      ),
      child: label,
    );
  }
}

/// Cancel needs a one-second hold, so a brush or a jerking hand cannot end
/// the SOS. A screen reader's double tap is already deliberate, so it
/// cancels straight away.
class _HoldToCancelButton extends StatefulWidget {
  const _HoldToCancelButton({required this.onCancel});

  final VoidCallback onCancel;

  @override
  State<_HoldToCancelButton> createState() => _HoldToCancelButtonState();
}

class _HoldToCancelButtonState extends State<_HoldToCancelButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _hold = AnimationController(
    vsync: this,
    duration: CountdownAlertDialog.holdToCancel,
  )..addStatusListener(_onStatus);
  int? _pointer;
  bool _letGoEarly = false;

  void _onStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed) {
      HapticFeedback.heavyImpact();
      widget.onCancel();
    }
  }

  void _down(PointerDownEvent e) {
    if (_pointer != null) return;
    _pointer = e.pointer;
    HapticFeedback.selectionClick();
    setState(() => _letGoEarly = false);
    _hold.forward(from: 0);
  }

  void _up(PointerEvent e) {
    if (e.pointer != _pointer) return;
    _pointer = null;
    if (_hold.isCompleted) return;
    _hold.reset();
    setState(() => _letGoEarly = true);
  }

  @override
  void dispose() {
    _hold.dispose();
    super.dispose();
  }

  /// Neumorphic: a raised pill that sinks while held, with the ink bar
  /// filling along its bottom edge (board "Hold to cancel").
  Widget _neu(BuildContext context) {
    final bool held = _pointer != null;
    final Widget content = ClipRRect(
      borderRadius: BorderRadius.circular(Dimensions.circular),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 60),
        child: Stack(
          alignment: Alignment.center,
          children: <Widget>[
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              height: Dimensions.eight,
              child: AnimatedBuilder(
                animation: _hold,
                builder: (BuildContext context, Widget? _) => Align(
                  alignment: Alignment.centerLeft,
                  child: FractionallySizedBox(
                    widthFactor: _hold.value,
                    heightFactor: 1,
                    child: ColoredBox(color: context.neuFg),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: Dimensions.sixteen,
                vertical: Dimensions.twelve,
              ),
              child: Text(
                _letGoEarly ? 'Keep holding to cancel' : 'Hold to cancel',
                textAlign: TextAlign.center,
                style: neuSosText(context, 17, weight: FontWeight.w700),
              ),
            ),
          ],
        ),
      ),
    );
    if (held) {
      return NeuWell(radius: Dimensions.circular, depth: 4, child: content);
    }
    return DecoratedBox(
      decoration: BoxDecoration(
        color: context.neuBg,
        borderRadius: BorderRadius.circular(Dimensions.circular),
        boxShadow: context.neuRaise(5, 10),
      ),
      child: content,
    );
  }

  @override
  Widget build(BuildContext context) {
    final Color ink = context.heroInk;
    return Semantics(
      button: true,
      label: 'Cancel SOS',
      hint: 'Hold for one second to cancel',
      onTap: widget.onCancel,
      excludeSemantics: true,
      child: Listener(
        behavior: HitTestBehavior.opaque,
        onPointerDown: _down,
        onPointerUp: _up,
        onPointerCancel: _up,
        child: context.design.neumorphic
            ? _neu(context)
            : Container(
                constraints: const BoxConstraints(minHeight: 60),
                decoration: BoxDecoration(
                  border: Border.all(
                    color: ink.withValues(alpha: 0.6),
                    width: 1.5,
                  ),
                  borderRadius: BorderRadius.circular(Dimensions.circular),
                ),
                clipBehavior: Clip.antiAlias,
                child: Stack(
                  alignment: Alignment.center,
                  children: <Widget>[
                    // A solid ink bar along the bottom fills left to right while
                    // held. A faint full-height tint was about 1.4:1 and hard to
                    // see, and it is the only sign the hold is working.
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 0,
                      height: Dimensions.eight,
                      child: AnimatedBuilder(
                        animation: _hold,
                        builder: (BuildContext context, Widget? _) => Align(
                          alignment: Alignment.centerLeft,
                          child: FractionallySizedBox(
                            widthFactor: _hold.value,
                            heightFactor: 1,
                            child: ColoredBox(color: ink),
                          ),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(Dimensions.twelve),
                      child: Text(
                        _letGoEarly
                            ? 'Keep holding to cancel'
                            : 'Hold to cancel',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w600, color: ink),
                      ),
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}

/// The neumorphic countdown ring (board: r 136 of 150, stroke 8, round
/// caps): a red arc that fills clockwise from the top as the seconds pass.
class _NeuRingPainter extends CustomPainter {
  _NeuRingPainter({required this.progress, required this.color});

  final double progress;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0) return;
    final double scale = size.shortestSide / 300;
    final Rect rect = Rect.fromCircle(
      center: size.center(Offset.zero),
      radius: 136 * scale,
    );
    canvas.drawArc(
      rect,
      -math.pi / 2,
      math.pi * 2 * progress.clamp(0, 1),
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 8 * scale
        ..strokeCap = StrokeCap.round
        ..color = color,
    );
  }

  @override
  bool shouldRepaint(_NeuRingPainter old) =>
      old.progress != progress || old.color != color;
}

/// Inner shadows on the neumorphic SOS disc (CSS `inset` shadows): a light
/// gloss on the upper left and a darker edge on the lower right; pressed,
/// the other way round, so the disc looks pushed in.
class _DiscGlossPainter extends CustomPainter {
  _DiscGlossPainter({required this.pressed});

  final bool pressed;

  // Colour, offset and CSS blur of each inset shadow, from the board.
  static const List<(Color, Offset, double)> _rest = <(Color, Offset, double)>[
    (Color(0x40FFFFFF), Offset(4, 4), 10),
    (Color(0x2E000000), Offset(-6, -6), 14),
  ];
  static const List<(Color, Offset, double)> _pressed =
      <(Color, Offset, double)>[
        (Color(0x40000000), Offset(8, 8), 16),
        (Color(0x2EFFFFFF), Offset(-6, -6), 14),
      ];

  @override
  void paint(Canvas canvas, Size size) {
    final Rect rect = Offset.zero & size;
    canvas.save();
    canvas.clipPath(Path()..addOval(rect));
    for (final (Color color, Offset offset, double blur)
        in pressed ? _pressed : _rest) {
      final Path ring = Path.combine(
        PathOperation.difference,
        Path()..addRect(rect.inflate(blur * 2)),
        Path()..addOval(rect.shift(offset)),
      );
      canvas.drawPath(
        ring,
        Paint()
          ..color = color
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, blur / 2),
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_DiscGlossPainter old) => old.pressed != pressed;
}
