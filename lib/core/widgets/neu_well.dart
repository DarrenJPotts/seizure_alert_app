import 'package:flutter/material.dart';
import 'package:seizure_app/core/themes/app_design.dart';

/// A neumorphic inset well: the surface looks pressed into the page, with
/// a dark inner shadow on the upper left and a light one on the lower
/// right. Flutter's [BoxShadow] has no inset, so this paints them.
class NeuWell extends StatelessWidget {
  const NeuWell({
    super.key,
    required this.child,
    this.circle = false,
    this.radius = 24,
    this.depth = 6,
    this.color,
  });

  final Widget child;
  final bool circle;
  final double radius;
  final double depth;

  /// The well's fill; the page colour by default.
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final AppDesign design =
        theme.extension<AppDesign>() ?? const AppDesign(AppDesign.defaultStyle);
    final Brightness b = theme.brightness;
    return CustomPaint(
      foregroundPainter: _InnerShadowPainter(
        circle: circle,
        radius: radius,
        depth: depth,
        dark: AppDesign.neuShadowDark(b),
        light: AppDesign.neuShadowLight(b),
      ),
      child: Container(
        decoration: BoxDecoration(
          color: color ?? design.pageSurface(theme.colorScheme),
          shape: circle ? BoxShape.circle : BoxShape.rectangle,
          borderRadius: circle ? null : BorderRadius.circular(radius),
        ),
        child: child,
      ),
    );
  }
}

/// The background of a neumorphic button: raised (two shadows outside its
/// edge) at rest, inset (two shadows inside) while pressed, flat while
/// disabled. The button's own colour is painted by its Material beneath,
/// so per-button colours still show. Used from the theme's button styles.
class NeuButtonSurface extends StatelessWidget {
  const NeuButtonSurface({
    super.key,
    required this.pressed,
    required this.disabled,
    this.radius = 18,
    this.depth = 5,
    this.child,
  });

  final bool pressed;
  final bool disabled;
  final double radius;
  final double depth;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final Brightness b = Theme.of(context).brightness;
    final Color dark = AppDesign.neuShadowDark(b);
    final Color light = AppDesign.neuShadowLight(b);
    return CustomPaint(
      painter: disabled || pressed
          ? null
          : _OuterShadowPainter(
              radius: radius,
              depth: depth,
              dark: dark,
              light: light,
            ),
      foregroundPainter: pressed && !disabled
          ? _InnerShadowPainter(
              circle: false,
              radius: radius,
              depth: depth,
              dark: dark,
              light: light,
            )
          : null,
      child: child,
    );
  }
}

class _OuterShadowPainter extends CustomPainter {
  _OuterShadowPainter({
    required this.radius,
    required this.depth,
    required this.dark,
    required this.light,
  });

  final double radius;
  final double depth;
  final Color dark;
  final Color light;

  @override
  void paint(Canvas canvas, Size size) {
    final RRect shape = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(radius.clamp(0, size.shortestSide / 2)),
    );
    // Only outside the button, so its own colour is never darkened.
    canvas.save();
    canvas.clipPath(
      Path.combine(
        PathOperation.difference,
        Path()..addRect((Offset.zero & size).inflate(depth * 6)),
        Path()..addRRect(shape),
      ),
    );
    for (final (Color color, Offset offset) in <(Color, Offset)>[
      (dark, Offset(depth, depth)),
      (light, Offset(-depth, -depth)),
    ]) {
      canvas.drawRRect(
        shape.shift(offset),
        Paint()
          ..color = color
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, depth),
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_OuterShadowPainter old) =>
      old.radius != radius ||
      old.depth != depth ||
      old.dark != dark ||
      old.light != light;
}

class _InnerShadowPainter extends CustomPainter {
  _InnerShadowPainter({
    required this.circle,
    required this.radius,
    required this.depth,
    required this.dark,
    required this.light,
  });

  final bool circle;
  final double radius;
  final double depth;
  final Color dark;
  final Color light;

  @override
  void paint(Canvas canvas, Size size) {
    final Rect rect = Offset.zero & size;
    final RRect shape = RRect.fromRectAndRadius(
      rect,
      Radius.circular(circle ? size.shortestSide / 2 : radius),
    );
    canvas.save();
    canvas.clipRRect(shape);
    void shadow(Color color, Offset offset) {
      final Path ring = Path.combine(
        PathOperation.difference,
        Path()..addRect(rect.inflate(depth * 4)),
        Path()..addRRect(shape.shift(offset)),
      );
      canvas.drawPath(
        ring,
        Paint()
          ..color = color
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, depth),
      );
    }

    shadow(dark, Offset(depth, depth));
    shadow(light, Offset(-depth, -depth));
    canvas.restore();
  }

  @override
  bool shouldRepaint(_InnerShadowPainter old) =>
      old.circle != circle ||
      old.radius != radius ||
      old.depth != depth ||
      old.dark != dark ||
      old.light != light;
}
