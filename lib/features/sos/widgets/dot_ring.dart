import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:seizure_app/core/themes/app_palette.dart';

/// A ring of LED-style dots around the SOS target, drawn from the top and
/// clockwise.
///
/// * [lit] dots are drawn in [litColor] (the countdown fills the ring).
/// * With [shimmer], a bright spot travels slowly round the unlit ring to show
///   the target is live. It is off under reduced motion, and the ring is
///   always decorative: callers give the target its own semantics.
class DotRing extends StatefulWidget {
  const DotRing({
    super.key,
    required this.count,
    required this.dotSize,
    this.lit = 0,
    this.litColor,
    this.offColor,
    this.shimmer = false,
  });

  final int count;
  final double dotSize;
  final int lit;
  final Color? litColor;
  final Color? offColor;
  final bool shimmer;

  /// One lap of the shimmer, as in the design.
  static const Duration lap = Duration(milliseconds: 2400);

  /// The unlit dot colour: faint ink, so the ring reads in both themes.
  static Color offColorOf(BuildContext context) =>
      context.ink.withValues(alpha: 0.18);

  @override
  State<DotRing> createState() => _DotRingState();
}

class _DotRingState extends State<DotRing> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: DotRing.lap,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncAnimation();
  }

  @override
  void didUpdateWidget(DotRing oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncAnimation();
  }

  void _syncAnimation() {
    final bool run = widget.shimmer && !MediaQuery.disableAnimationsOf(context);
    if (run && !_controller.isAnimating) {
      _controller.repeat();
    } else if (!run && _controller.isAnimating) {
      _controller.stop();
      _controller.value = 0;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final Color off = widget.offColor ?? DotRing.offColorOf(context);
    final Color lit = widget.litColor ?? context.ink;
    return ExcludeSemantics(
      child: RepaintBoundary(
        child: CustomPaint(
          painter: _DotRingPainter(
            count: widget.count,
            dotSize: widget.dotSize,
            lit: widget.lit,
            litColor: lit,
            offColor: off,
            shimmerColor: context.ink,
            shimmer: widget.shimmer && _controller.isAnimating
                ? _controller
                : null,
          ),
          child: const SizedBox.expand(),
        ),
      ),
    );
  }
}

class _DotRingPainter extends CustomPainter {
  _DotRingPainter({
    required this.count,
    required this.dotSize,
    required this.lit,
    required this.litColor,
    required this.offColor,
    required this.shimmerColor,
    this.shimmer,
  }) : super(repaint: shimmer);

  final int count;
  final double dotSize;
  final int lit;
  final Color litColor;
  final Color offColor;
  final Color shimmerColor;
  final Animation<double>? shimmer;

  /// Brightness of dot [i] in the travelling shimmer: each dot lights at its
  /// own offset round the lap, peaks at 8 % of the lap and fades by 22 %.
  double _glow(int i, double t) {
    final double local = (t - i / count) % 1.0;
    if (local < 0.08) return local / 0.08;
    if (local < 0.22) return 1 - (local - 0.08) / 0.14;
    return 0;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final double side = math.min(size.width, size.height);
    final Offset centre = size.center(Offset.zero);
    final double radius = (side - dotSize) / 2;
    final Paint paint = Paint()..isAntiAlias = true;
    final double? t = shimmer?.value;
    for (int i = 0; i < count; i++) {
      final double angle = -math.pi / 2 + (i / count) * math.pi * 2;
      final Offset at =
          centre + Offset(math.cos(angle), math.sin(angle)) * radius;
      Color color = i < lit ? litColor : offColor;
      if (i >= lit && t != null) {
        color = Color.lerp(offColor, shimmerColor, _glow(i, t))!;
      }
      paint.color = color;
      canvas.drawCircle(at, dotSize / 2, paint);
    }
  }

  @override
  bool shouldRepaint(_DotRingPainter old) =>
      old.count != count ||
      old.dotSize != dotSize ||
      old.lit != lit ||
      old.litColor != litColor ||
      old.offColor != offColor ||
      old.shimmerColor != shimmerColor ||
      old.shimmer != shimmer;
}
