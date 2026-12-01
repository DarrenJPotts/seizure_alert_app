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
