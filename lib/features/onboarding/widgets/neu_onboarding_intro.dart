import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:seizure_app/core/constants/dimensions.dart';
import 'package:seizure_app/core/themes/app_palette.dart';
import 'package:seizure_app/core/widgets/neu/neu.dart';
import 'package:seizure_app/core/widgets/neu_well.dart';
import 'package:seizure_app/features/onboarding/view_models/onboarding_view_model.dart';
import 'package:seizure_app/features/onboarding/widgets/neu_onboarding_parts.dart';

/// The intro in the Neumorphic style (board `NeuIntro`): wordmark, the SOS
/// disc in an inset well, what the app does, then the two actions.
class NeuOnboardingIntro extends StatelessWidget {
  const NeuOnboardingIntro({super.key, required this.vm, required this.points});

  final OnboardingViewModel vm;
  final List<({String tag, String title, String detail})> points;

  @override
  Widget build(BuildContext context) => NeuOnboardingPage(
    top: Dimensions.sixteen,
    gap: Dimensions.twentyEight,
    footerGap: Dimensions.sixteen,
    body: <Widget>[
      const Align(alignment: Alignment.centerLeft, child: NeuWordmark()),
      const Center(child: _NeuSosMark()),
      const NeuOnboardingTitle(
        title: 'Support, when you need it.',
        subtitle:
            'Alert your Circle in one tap, keep a clear record, and plan '
            'ahead together.',
        size: 34,
        gap: Dimensions.ten,
        subtitleSize: 16,
        lineHeight: 1.1,
      ),
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: Dimensions.sixteen,
        children: <Widget>[for (final point in points) _Point(point: point)],
      ),
    ],
    footer: <Widget>[
      Text(
        '2 SHORT STEPS',
        textAlign: TextAlign.center,
        style: neuText(
          context,
          12,
          weight: FontWeight.w700,
          color: context.neuFaint,
          letterSpacing: 1.68,
        ),
      ),
      NeuOnboardingButton(label: 'Get started', onPressed: vm.startStandard),
      NeuOnboardingButton(
        label: 'I already have an account',
        secondary: true,
        onPressed: vm.goToSignIn,
      ),
      NeuTextLink(
        label: 'Have an invite code?',
        weight: FontWeight.w600,
        center: true,
        onPressed: vm.startInvited,
      ),
    ],
  );
}

class _Point extends StatelessWidget {
  const _Point({required this.point});

  final ({String tag, String title, String detail}) point;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        ExcludeSemantics(
          child: Container(
            constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
            padding: const EdgeInsets.symmetric(horizontal: Dimensions.four),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: context.neuBg,
              borderRadius: BorderRadius.circular(Dimensions.sixteen),
              boxShadow: context.neuRaise(5, 10),
            ),
            child: Text(
              point.tag,
              textScaler: MediaQuery.textScalerOf(
                context,
              ).clamp(maxScaleFactor: 1.4),
              style: neuText(
                context,
                11,
                weight: FontWeight.w700,
                letterSpacing: 0.44,
              ),
            ),
          ),
        ),
        const SizedBox(width: Dimensions.fourteen),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(top: Dimensions.two),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: Dimensions.two,
              children: <Widget>[
                Text(
                  point.title,
                  style: neuText(context, 16, weight: FontWeight.w700),
                ),
                Text(
                  point.detail,
                  style: neuText(
                    context,
                    14,
                    color: context.neuMuted,
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    ),
  );
}

/// The red SOS disc glowing softly in a deep inset well. Decorative: the
/// screen says what SOS is.
class _NeuSosMark extends StatefulWidget {
  const _NeuSosMark();

  @override
  State<_NeuSosMark> createState() => _NeuSosMarkState();
}

class _NeuSosMarkState extends State<_NeuSosMark>
    with SingleTickerProviderStateMixin {
  late final AnimationController _glow = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _glow.stop();
    } else if (!_glow.isAnimating) {
      _glow.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _glow.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final Color sos = context.neuSos;
    final bool still = MediaQuery.disableAnimationsOf(context);
    return ExcludeSemantics(
      child: SizedBox.square(
        dimension: 220,
        child: NeuWell(
          circle: true,
          depth: Dimensions.twelve,
          child: Stack(
            alignment: Alignment.center,
            children: <Widget>[
              AnimatedBuilder(
                animation: _glow,
                builder: (BuildContext context, Widget? child) {
                  final double t = still
                      ? 0
                      : Curves.easeInOut.transform(_glow.value);
                  return Opacity(
                    opacity: still ? 0.3 : 0.25 + 0.3 * t,
                    child: Transform.scale(scale: 1 + 0.06 * t, child: child),
                  );
                },
                child: ImageFiltered(
                  imageFilter: ui.ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                  child: Container(
                    width: 156,
                    height: 156,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: sos,
                    ),
                  ),
                ),
              ),
              CustomPaint(
                foregroundPainter: _DiscHighlightPainter(),
                child: Container(
                  width: 152,
                  height: 152,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: sos,
                    boxShadow: context.neuRaise(10, 22),
                  ),
                  child: Text(
                    'SOS',
                    textScaler: TextScaler.noScaling,
                    style: neuText(
                      context,
                      52,
                      weight: FontWeight.w700,
                      color: context.design.onAccent,
                      height: 1,
                      letterSpacing: 1.56,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The disc's soft inner light (top left) and shade (bottom right).
class _DiscHighlightPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final Rect rect = Offset.zero & size;
    final Path disc = Path()..addOval(rect);
    canvas.save();
    canvas.clipPath(disc);
    void inner(Color color, Offset offset, double sigma) {
      canvas.drawPath(
        Path.combine(
          PathOperation.difference,
          Path()..addRect(rect.inflate(sigma * 4)),
          Path()..addOval(rect.shift(offset)),
        ),
        Paint()
          ..color = color
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, sigma),
      );
    }

    inner(Colors.white.withValues(alpha: 0.25), const Offset(4, 4), 5);
    inner(Colors.black.withValues(alpha: 0.18), const Offset(-6, -6), 7);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_DiscHighlightPainter oldDelegate) => false;
}
