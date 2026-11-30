import 'package:seizure_app/core/themes/app_palette.dart';
import 'package:flutter/material.dart';
import 'package:seizure_app/core/constants/dimensions.dart';

/// The onboarding header: a back button (or [leading]), one bar segment per
/// step and "1 / 2".
class OnboardingProgress extends StatelessWidget {
  const OnboardingProgress({
    super.key,
    required this.step,
    required this.total,
    this.onBack,
    this.leading,
  });

  /// 1-based position of the current screen.
  final int step;
  final int total;

  /// Shows a back button when set.
  final VoidCallback? onBack;

  /// Shown instead of a back button, for screens with nothing to go back to.
  final Widget? leading;

  @override
  Widget build(BuildContext context) => Row(
    children: <Widget>[
      if (onBack != null)
        IconButton(
          onPressed: onBack,
          tooltip: 'Back',
          icon: const Icon(Icons.arrow_back),
        )
      else
        ?leading,
      if (onBack != null || leading != null)
        const SizedBox(width: Dimensions.eight),
      Expanded(
        child: Semantics(
          label: 'Setup progress',
          value: 'Step $step of $total',
          child: ExcludeSemantics(
            child: Row(
              spacing: Dimensions.six,
              children: List<Widget>.generate(
                total,
                (int i) => Expanded(
                  child: AnimatedContainer(
                    duration: MediaQuery.disableAnimationsOf(context)
                        ? Duration.zero
                        : const Duration(milliseconds: 300),
                    curve: Curves.easeInOut,
                    height: Dimensions.four,
                    decoration: BoxDecoration(
                      color: i < step
                          ? context.ink
                          : context.ink.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(Dimensions.two),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
      const SizedBox(width: Dimensions.twelve),
      ExcludeSemantics(
        child: Text(
          '$step / $total',
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
            color: context.secondaryInk,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.2,
          ),
        ),
      ),
    ],
  );
}
