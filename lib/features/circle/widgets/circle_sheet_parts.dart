import 'package:flutter/material.dart';
import 'package:seizure_app/core/constants/dimensions.dart';
import 'package:seizure_app/core/themes/app_palette.dart';

/// Title of a Circle sheet, announced as a heading.
class CircleSheetTitle extends StatelessWidget {
  const CircleSheetTitle(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: Text(
      text,
      style: Theme.of(
        context,
      ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
    ),
  );
}

/// "✓ Ready", "… Invited": a glyph and a word, never colour alone.
class CircleStatusPill extends StatelessWidget {
  const CircleStatusPill({super.key, required this.label, required this.glyph});

  final String label;
  final String glyph;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.centerLeft,
    child: Container(
      padding: const EdgeInsets.symmetric(
        horizontal: Dimensions.ten,
        vertical: Dimensions.four,
      ),
      decoration: BoxDecoration(
        border: Border.all(color: context.ink.withValues(alpha: 0.3)),
        borderRadius: BorderRadius.circular(Dimensions.circular),
      ),
      child: Text(
        '$glyph $label',
        style: Theme.of(context).textTheme.labelLarge?.copyWith(
          color: context.ink,
          fontWeight: FontWeight.w600,
        ),
      ),
    ),
  );
}

ButtonStyle circlePrimaryButton() => ElevatedButton.styleFrom(
  minimumSize: const Size.fromHeight(52),
  shape: const StadiumBorder(),
);

ButtonStyle circleSecondaryButton() => OutlinedButton.styleFrom(
  minimumSize: const Size.fromHeight(52),
  shape: const StadiumBorder(),
);
