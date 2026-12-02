import 'package:flutter/material.dart';

/// Decorative light painted with its final alpha, without an Opacity layer
/// around a blur. This avoids Impeller's unsupported inherited-opacity path.
class NeuGlow extends StatelessWidget {
  const NeuGlow({
    super.key,
    required this.size,
    required this.color,
    this.opacity = 0.3,
    this.scale = 1,
    this.blurRadius = 44,
  }) : assert(opacity >= 0 && opacity <= 1);

  final double size;
  final Color color;
  final double opacity;
  final double scale;
  final double blurRadius;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Transform.scale(
      scale: scale,
      child: RepaintBoundary(
        child: SizedBox.square(
          dimension: size,
          child: DecoratedBox(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: color.withValues(alpha: color.a * opacity),
                  blurRadius: blurRadius,
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
