import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:seizure_app/core/constants/dimensions.dart';
import 'package:seizure_app/core/themes/app_palette.dart';
import 'package:seizure_app/core/widgets/app_wordmark.dart';
import 'package:seizure_app/features/onboarding/view_models/onboarding_view_model.dart';
import 'package:seizure_app/features/onboarding/widgets/neu_onboarding_intro.dart';
import 'package:seizure_app/features/onboarding/widgets/onboarding_parts.dart';
import 'package:seizure_app/features/sos/widgets/dot_ring.dart';

/// First screen for a new user: what the app does, then two short steps.
class OnboardingIntro extends StatelessWidget {
  const OnboardingIntro({super.key, required this.vm});

  final OnboardingViewModel vm;

  static const List<({String tag, String title, String detail})> _points =
      <({String tag, String title, String detail})>[
        (
          tag: 'SOS',
          title: 'Ask for help',
          detail: 'One tap on this phone, or from a paired Garmin watch.',
        ),
        (
          tag: 'LOG',
          title: 'Keep a clear record',
          detail: 'Log seizures and spot patterns over time.',
        ),
        (
          tag: 'YOU+',
          title: 'Build your Circle',
          detail: 'The people who get your alerts and Heads Ups.',
        ),
      ];

  @override
  Widget build(BuildContext context) {
    if (context.design.neumorphic) {
      return NeuOnboardingIntro(vm: vm, points: _points);
    }
    final TextTheme text = Theme.of(context).textTheme;
    return OnboardingPage(
      header: const Align(
        alignment: Alignment.centerLeft,
        child: AppWordmark(width: 150),
      ),
      body: <Widget>[
        const Center(child: _IntroMark()),
        const SizedBox(height: Dimensions.twentyEight),
        const OnboardingTitle(
          title: 'Support, when you need it.',
          subtitle:
              'Alert your Circle in one tap, keep a clear record, and plan '
              'ahead together.',
        ),
        const SizedBox(height: Dimensions.twentyFour),
        for (final point in _points) ...<Widget>[
          MergeSemantics(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                OnboardingTag(text: point.tag),
                const SizedBox(width: Dimensions.fourteen),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        point.title,
                        style: text.bodyLarge?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: Dimensions.two),
                      Text(
                        point.detail,
                        style: text.bodyMedium?.copyWith(
                          color: context.secondaryInk,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: Dimensions.sixteen),
        ],
      ],
      footer: <Widget>[
        Text(
          '2 SHORT STEPS',
          textAlign: TextAlign.center,
          style: text.labelSmall?.copyWith(color: context.secondaryInk),
        ),
        const SizedBox(height: Dimensions.eight),
        OnboardingPrimaryButton(
          label: 'Get started',
          onPressed: vm.startStandard,
        ),
        const SizedBox(height: Dimensions.four),
        TextButton(
          onPressed: vm.goToSignIn,
          child: const Text('I already have an account'),
        ),
        TextButton(
          onPressed: vm.startInvited,
          child: const Text('Have an invite code?'),
        ),
      ],
    );
  }
}

/// The SOS disc in its dot ring. Decorative: the screen says what SOS is.
class _IntroMark extends StatelessWidget {
  const _IntroMark();

  static const double _size = 200;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    // SliverFillRemaining measures intrinsic height; bound the responsive
    // illustration before it reaches LayoutBuilder.
    child: SizedBox.square(
      dimension: _size,
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          final double size = math.min(_size, constraints.maxWidth);
          return SizedBox.square(
            dimension: size,
            child: Stack(
              alignment: Alignment.center,
              children: <Widget>[
                const Positioned.fill(
                  child: DotRing(
                    count: 32,
                    dotSize: Dimensions.six,
                    shimmer: true,
                  ),
                ),
                Container(
                  width: size * 0.62,
                  height: size * 0.62,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: context.design.accent ?? context.heroSurface,
                  ),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      'SOS',
                      textScaler: TextScaler.noScaling,
                      style: context.design.displayFace(
                        TextStyle(
                          fontSize: 44,
                          fontWeight: FontWeight.w700,
                          height: 1,
                          color: context.design.onAccent,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    ),
  );
}
