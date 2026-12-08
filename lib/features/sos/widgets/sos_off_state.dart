import 'package:seizure_app/core/widgets/app_loader.dart';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:seizure_app/core/constants/dimensions.dart';
import 'package:seizure_app/core/themes/app_palette.dart';
import 'package:seizure_app/core/widgets/neu_well.dart';
import 'package:seizure_app/core/widgets/neu/neu.dart';
import 'package:seizure_app/features/sos/widgets/dot_ring.dart';
import 'package:seizure_app/features/sos/widgets/neu_sos.dart';

/// The SOS tab when SOS is off on this phone: an unlit ring with "OFF", why
/// nothing is lost, and one tap to turn SOS back on.
class SosOffState extends StatelessWidget {
  const SosOffState({
    super.key,
    required this.onTurnOn,
    this.busy = false,
    this.onOpenHistory,
  });

  final VoidCallback onTurnOn;
  final bool busy;

  /// Opens alert history, where alerts received from people this user looks
  /// out for are listed.
  final VoidCallback? onOpenHistory;

  static const double _ring = 220;

  /// Neumorphic (`NeuSOS.dc.html`, SOS off): the tab's title row with the
  /// history button, then an inset well holding a raised "OFF" disc, the
  /// explanation and a raised "Turn on SOS" pill, centred in the space.
  Widget _buildNeu(BuildContext context) => CustomScrollView(
    slivers: <Widget>[
      SliverPadding(
        padding: const EdgeInsets.fromLTRB(
          Dimensions.twenty,
          Dimensions.eight,
          Dimensions.twenty,
          0,
        ),
        sliver: SliverToBoxAdapter(
          child: NeuSosHeader(onOpenHistory: onOpenHistory),
        ),
      ),
      SliverFillRemaining(
        hasScrollBody: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            Dimensions.thirtyTwo,
            Dimensions.eighteen,
            Dimensions.thirtyTwo,
            Dimensions.twentyFour,
          ),
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                ExcludeSemantics(
                  child: SizedBox.square(
                    dimension: 200,
                    child: NeuWell(
                      circle: true,
                      depth: 12,
                      child: Center(
                        child: Container(
                          width: 132,
                          height: 132,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: context.neuBg,
                            boxShadow: context.neuRaise(8, 18),
                          ),
                          child: Text(
                            'OFF',
                            textScaler: TextScaler.noScaling,
                            style: neuSosText(
                              context,
                              40,
                              weight: FontWeight.w700,
                              letterSpacing: 1.6,
                              color: context.neuFaint,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: Dimensions.twenty),
                Semantics(
                  header: true,
                  child: Text(
                    'SOS is off on this phone',
                    textAlign: TextAlign.center,
                    style: neuSosText(
                      context,
                      24,
                      weight: FontWeight.w700,
                      letterSpacing: -0.24,
                    ),
                  ),
                ),
                const SizedBox(height: Dimensions.twenty),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 300),
                  child: Text(
                    'Alerts from people you look out for still reach you.',
                    textAlign: TextAlign.center,
                    style: neuSosText(
                      context,
                      15,
                      height: 1.5,
                      color: context.neuMuted,
                    ),
                  ),
                ),
                const SizedBox(height: Dimensions.twenty),
                NeuSosPill(
                  label: 'Turn on SOS',
                  fontSize: 17,
                  horizontalPadding: Dimensions.twentyEight,
                  busy: busy,
                  onPressed: onTurnOn,
                ),
                const SizedBox(height: Dimensions.twenty),
                Text(
                  'You can also change this in Profile › Safety.',
                  textAlign: TextAlign.center,
                  style: neuSosText(context, 13, color: context.neuFaint),
                ),
              ],
            ),
          ),
        ),
      ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    if (context.design.neumorphic) return _buildNeu(context);
    final TextTheme text = Theme.of(context).textTheme;
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        padding: const EdgeInsets.symmetric(
          horizontal: Dimensions.twentyFour,
          vertical: Dimensions.twentyFour,
        ),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minHeight: math.max(
              0,
              constraints.maxHeight - Dimensions.twentyFour * 2,
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              ExcludeSemantics(
                child: SizedBox.square(
                  dimension: math.min(_ring, constraints.maxWidth),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      const Positioned.fill(
                        child: DotRing(count: 32, dotSize: Dimensions.six),
                      ),
                      FractionallySizedBox(
                        widthFactor: 150 / _ring,
                        heightFactor: 150 / _ring,
                        child: CustomPaint(
                          painter: _DashedCirclePainter(
                            color: context.ink.withValues(alpha: 0.3),
                          ),
                          child: Center(
                            child: Padding(
                              padding: const EdgeInsets.all(Dimensions.sixteen),
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  'OFF',
                                  textScaler: TextScaler.noScaling,
                                  style: context.design.displayFace(
                                    TextStyle(
                                      fontSize: 54,
                                      fontWeight: FontWeight.w700,
                                      height: 1,
                                      color: context.secondaryInk,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: Dimensions.eighteen),
              Semantics(
                header: true,
                child: Text(
                  'SOS is off on this phone',
                  textAlign: TextAlign.center,
                  style: text.titleLarge?.copyWith(fontWeight: FontWeight.w700),
                ),
              ),
              const SizedBox(height: Dimensions.eight),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 320),
                child: Text(
                  'Alerts from people you look out for still reach you.',
                  textAlign: TextAlign.center,
                  style: text.bodyMedium?.copyWith(
                    color: context.secondaryInk,
                    height: 1.5,
                  ),
                ),
              ),
              const SizedBox(height: Dimensions.twenty),
              ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 56),
                child: ElevatedButton(
                  onPressed: busy ? null : onTurnOn,
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size(0, 56),
                    padding: const EdgeInsets.symmetric(
                      horizontal: Dimensions.twentyEight,
                    ),
                    shape: const StadiumBorder(),
                  ),
                  child: busy
                      ? SizedBox.square(
                          dimension: Dimensions.twenty,
                          child: AppLoader(
                            strokeWidth: 2,
                            color: Theme.of(context).colorScheme.onPrimary,
                          ),
                        )
                      : const Text('Turn on SOS'),
                ),
              ),
              const SizedBox(height: Dimensions.sixteen),
              Text(
                'You can also change this in Profile › Safety.',
                textAlign: TextAlign.center,
                style: text.bodySmall?.copyWith(color: context.secondaryInk),
              ),
              if (onOpenHistory != null) ...[
                const SizedBox(height: Dimensions.twelve),
                TextButton.icon(
                  style: TextButton.styleFrom(
                    minimumSize: const Size(0, Dimensions.fortyEight),
                  ),
                  onPressed: onOpenHistory,
                  icon: const Icon(Icons.history),
                  label: const Text('Alert history'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _DashedCirclePainter extends CustomPainter {
  _DashedCirclePainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    const int dashes = 36;
    final double radius = math.min(size.width, size.height) / 2 - 1;
    final Rect rect = Rect.fromCircle(
      center: size.center(Offset.zero),
      radius: radius,
    );
    final Paint paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    const double step = 2 * math.pi / dashes;
    for (int i = 0; i < dashes; i++) {
      canvas.drawArc(rect, i * step, step * 0.55, false, paint);
    }
  }

  @override
  bool shouldRepaint(_DashedCirclePainter old) => old.color != color;
}
