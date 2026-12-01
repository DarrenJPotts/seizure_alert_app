import 'package:flutter/material.dart';
import 'package:seizure_app/core/constants/dimensions.dart';
import 'package:seizure_app/core/widgets/neu/neu.dart';

/// Type and small marks for the Neumorphic Home, taken from the Home board
/// (`NeuHome.dc.html`). The boards set exact sizes, so these do too; the
/// family comes from the theme (DM Sans) and scales with the text setting.
extension NeuHomeText on BuildContext {
  TextStyle neuText(
    double size, {
    FontWeight weight = FontWeight.w400,
    Color? color,
    double? height,
    double letterSpacing = 0,
  }) => (Theme.of(this).textTheme.bodyMedium ?? const TextStyle()).copyWith(
    fontSize: size,
    fontWeight: weight,
    color: color ?? neuFg,
    height: height,
    letterSpacing: letterSpacing,
  );

  /// Board eyebrow labels ("LOG", "YOU LOOK OUT FOR"): 12px bold, 0.08em
  /// tracking, faint.
  TextStyle get neuEyebrow => neuText(
    12,
    weight: FontWeight.w700,
    color: neuFaint,
    letterSpacing: 0.96,
  );
}

/// The board's tick: `M5 12l5 5 9-10`, stroke 3, round caps.
class NeuTick extends StatelessWidget {
  const NeuTick({super.key, this.size = 14, this.color});

  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size.square(size),
    painter: _StrokePainter(
      color: color ?? context.neuFg,
      stroke: 3,
      points: const <Offset>[Offset(5, 12), Offset(10, 17), Offset(19, 7)],
    ),
  );
}

/// The board's chevron: `M9 6l6 6-6 6`, stroke 2.
class NeuChevron extends StatelessWidget {
  const NeuChevron({super.key, this.size = Dimensions.twenty, this.color});

  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: CustomPaint(
      size: Size.square(size),
      painter: _StrokePainter(
        color: color ?? IconTheme.of(context).color ?? context.neuFg,
        stroke: 2,
        points: const <Offset>[Offset(9, 6), Offset(15, 12), Offset(9, 18)],
      ),
    ),
  );
}

/// Draws a polyline given in a 24×24 viewBox, as the board's SVG icons are.
class _StrokePainter extends CustomPainter {
  const _StrokePainter({
    required this.color,
    required this.stroke,
    required this.points,
  });

  final Color color;
  final double stroke;
  final List<Offset> points;

  @override
  void paint(Canvas canvas, Size size) {
    final double scale = size.shortestSide / 24;
    final Path path = Path()
      ..moveTo(points.first.dx * scale, points.first.dy * scale);
    for (final Offset p in points.skip(1)) {
      path.lineTo(p.dx * scale, p.dy * scale);
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke * scale
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_StrokePainter old) =>
      old.color != color || old.stroke != stroke || old.points != points;
}

/// A small inset pill tag ("MOST IMPORTANT", "OPTIONAL"): board
/// `insetXs`, 4×9 padding, 11px bold uppercase with 0.06em tracking.
class NeuHomeTag extends StatelessWidget {
  const NeuHomeTag({super.key, required this.label, this.strong = false});

  final String label;

  /// Ink instead of muted (the "most important" tag).
  final bool strong;

  @override
  Widget build(BuildContext context) => NeuInset(
    radius: Dimensions.circular,
    depth: 2,
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
    child: Text(
      label,
      style: context.neuText(
        11,
        weight: FontWeight.w700,
        color: strong ? context.neuFg : context.neuMuted,
        letterSpacing: 0.66,
      ),
    ),
  );
}

/// The round "avatar" of the board: an inset ring with a raised disc in it.
class NeuRingBadge extends StatelessWidget {
  const NeuRingBadge({
    super.key,
    required this.child,
    this.outer = 56,
    this.inner = 42,
    this.raise = 3,
  });

  final Widget child;
  final double outer;
  final double inner;
  final double raise;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: outer,
    child: NeuInset(
      circle: true,
      child: Center(
        child: Container(
          width: inner,
          height: inner,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: context.neuBg,
            shape: BoxShape.circle,
            boxShadow: context.neuRaise(raise, raise * 2),
          ),
          child: child,
        ),
      ),
    ),
  );
}
