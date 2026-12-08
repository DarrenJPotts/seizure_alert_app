import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:seizure_app/core/themes/app_design.dart';

/// Shared activity indicator. A recessed orbit in Neumorphic, a travelling
/// dot trail in Dot matrix. Tight parent constraints also support inline use.
///
/// Leave [value] null for an unknown duration. Reduced motion keeps a static
/// indicator and its loading semantics; it never invents percentage progress.
class AppLoader extends StatefulWidget {
  const AppLoader({
    super.key,
    this.size = 40,
    this.color,
    this.backgroundColor,
    this.strokeWidth,
    this.value,
    this.semanticsLabel = 'Loading',
  }) : assert(size > 0 && size < double.infinity),
       assert(strokeWidth == null || strokeWidth > 0),
       assert(value == null || (value >= 0 && value <= 1));

  final double size;
  final Color? color;
  final Color? backgroundColor;
  final double? strokeWidth;
  final double? value;
  final String semanticsLabel;

  @override
  State<AppLoader> createState() => _AppLoaderState();
}

class _AppLoaderState extends State<AppLoader>
    with SingleTickerProviderStateMixin {
  late final AnimationController _phase = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1800),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncMotion();
  }

  @override
  void didUpdateWidget(AppLoader oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncMotion();
  }

  void _syncMotion() {
    final animate =
        widget.value == null &&
        !MediaQuery.disableAnimationsOf(context) &&
        TickerMode.valuesOf(context).enabled;
    if (animate) {
      if (!_phase.isAnimating) _phase.repeat();
    } else {
      _phase.stop();
      _phase.value = 0;
    }
  }

  @override
  void dispose() {
    _phase.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final design = context.design;
    final foreground =
        widget.color ??
        (design.neumorphic
            ? (theme.brightness == Brightness.light
                  ? Colors.black
                  : AppDesign.neuInkDark)
            : theme.colorScheme.onSurface);
    return Semantics(
      label: widget.semanticsLabel,
      value: widget.value == null ? null : '${(widget.value! * 100).round()}%',
      child: ExcludeSemantics(
        child: SizedBox.square(
          dimension: widget.size,
          child: RepaintBoundary(
            child: CustomPaint(
              painter: _LoaderPainter(
                phase: _phase,
                neumorphic: design.neumorphic,
                foreground: foreground,
                track:
                    widget.backgroundColor ??
                    foreground.withValues(
                      alpha: MediaQuery.highContrastOf(context) ? 0.3 : 0.12,
                    ),
                shadow: AppDesign.neuShadowDark(theme.brightness),
                light: AppDesign.neuShadowLight(theme.brightness),
                highContrast: MediaQuery.highContrastOf(context),
                strokeWidth: widget.strokeWidth,
                value: widget.value,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _LoaderPainter extends CustomPainter {
  _LoaderPainter({
    required this.phase,
    required this.neumorphic,
    required this.foreground,
    required this.track,
    required this.shadow,
    required this.light,
    required this.highContrast,
    this.strokeWidth,
    this.value,
  }) : super(repaint: phase);

  final Animation<double> phase;
  final bool neumorphic;
  final Color foreground, track, shadow, light;
  final bool highContrast;
  final double? strokeWidth, value;

  static const _turn = math.pi * 2;

  @override
  void paint(Canvas canvas, Size size) {
    final diameter = size.shortestSide;
    if (diameter <= 0) return;
    final center = size.center(Offset.zero);
    if (!neumorphic) {
      // Fixed dot positions keep the matrix recognizable. Only the soft trail
      // travels; there is no flashing, strobing, or scaling of the whole ring.
      const count = 16;
      final radius = diameter * 0.38;
      for (var i = 0; i < count; i++) {
        final angle = i / count * _turn - math.pi / 2;
        final distance = (phase.value - i / count) % 1;
        final strength = value == null
            ? math.exp(-distance * 5.5)
            : (i < (value! * count).ceil() ? 1.0 : 0.0);
        final paint = Paint()..color = Color.lerp(track, foreground, strength)!;
        canvas.drawCircle(
          center + Offset(math.cos(angle), math.sin(angle)) * radius,
          diameter * 0.043,
          paint,
        );
      }
      return;
    }

    final width = (strokeWidth ?? diameter * 0.115).clamp(
      diameter * 0.025,
      diameter * 0.18,
    );
    final radius = diameter * 0.38;
    final rect = Rect.fromCircle(center: center, radius: radius);
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..strokeCap = StrokeCap.round;
    canvas.drawCircle(center, radius, stroke..color = track);

    // Shade the groove directly rather than clipping blurred strokes. Mask
    // blurs inside a path clip can hit Impeller's inherited-opacity validation
    // during route/button fades. A gradient stroke needs neither a mask filter
    // nor an offscreen layer, and keeps the centre transparent.
    if (!highContrast && diameter >= 28) {
      final inset = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = width
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [shadow, Color.lerp(shadow, light, 0.55)!, light],
        ).createShader(rect.inflate(width / 2));
      canvas.drawCircle(center, radius, inset);
    }

    final sweep = (value ?? 0.68) * _turn;
    if (sweep > 0) {
      stroke.color = foreground;
      if (value == 1) {
        canvas.drawCircle(center, radius, stroke);
      } else {
        canvas.drawArc(
          rect,
          -math.pi / 2 + (value == null ? phase.value * _turn : 0),
          sweep,
          false,
          stroke,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_LoaderPainter old) =>
      old.phase != phase ||
      old.neumorphic != neumorphic ||
      old.foreground != foreground ||
      old.track != track ||
      old.shadow != shadow ||
      old.light != light ||
      old.highContrast != highContrast ||
      old.strokeWidth != strokeWidth ||
      old.value != value;
}
