import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../constants/dimensions.dart';
import '../themes/app_palette.dart';

/// One option in [ChoiceSegments].
class ChoiceOption<T> {
  const ChoiceOption(this.value, this.label);
  final T value;
  final String label;
}

/// A row (or grid) of outlined options where one can be chosen; the chosen
/// one is filled. With [allowClear], tapping the chosen option clears it, so
/// "nothing chosen" needs no option of its own. Options are at least 48 dp
/// high and stack into one column when their labels do not fit side by side
/// (large text, narrow screens).
class ChoiceSegments<T> extends StatelessWidget {
  const ChoiceSegments({
    super.key,
    required this.options,
    required this.selected,
    required this.onChanged,
    this.columns,
    this.allowClear = true,
    this.semanticsLabel,
    this.pill = false,
  });

  final List<ChoiceOption<T>> options;
  final T? selected;
  final ValueChanged<T?>? onChanged;

  /// Options per row; all on one row when null.
  final int? columns;
  final bool allowClear;

  /// Read before each option, e.g. "Mood".
  final String? semanticsLabel;

  /// Fully rounded options, for a two-way view switch.
  final bool pill;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (BuildContext context, BoxConstraints constraints) {
      final TextStyle style = Theme.of(
        context,
      ).textTheme.bodyMedium!.copyWith(fontWeight: FontWeight.w600);
      final TextScaler scaler = MediaQuery.textScalerOf(context);
      double widest = 0;
      for (final ChoiceOption<T> option in options) {
        final TextPainter painter = TextPainter(
          text: TextSpan(text: option.label, style: style),
          textDirection: Directionality.of(context),
          textScaler: scaler,
          maxLines: 1,
        )..layout();
        widest = math.max(widest, painter.width);
        painter.dispose();
      }
      const double gap = Dimensions.six;
      double cell(int n) => (constraints.maxWidth - gap * (n - 1)) / n;
      final int preferred = columns ?? options.length;
      final int perRow = <int>[
        preferred,
        if (preferred > 2) 2,
        1,
      ].firstWhere((int n) => n == 1 || cell(n) >= widest + Dimensions.twenty);
      final List<List<ChoiceOption<T>>> rows = <List<ChoiceOption<T>>>[];
      for (int i = 0; i < options.length; i += perRow) {
        rows.add(options.sublist(i, math.min(i + perRow, options.length)));
      }
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: gap,
        children: <Widget>[
          for (final List<ChoiceOption<T>> row in rows)
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: gap,
                children: <Widget>[
                  for (int i = 0; i < perRow; i++)
                    Expanded(
                      child: i < row.length
                          ? _Segment<T>(
                              option: row[i],
                              selected: row[i].value == selected,
                              style: style,
                              pill: pill,
                              semanticsLabel: semanticsLabel,
                              onTap: onChanged == null
                                  ? null
                                  : () {
                                      HapticFeedback.selectionClick();
                                      final bool same =
                                          row[i].value == selected;
                                      if (same && !allowClear) return;
                                      onChanged!(same ? null : row[i].value);
                                    },
                            )
                          : const SizedBox.shrink(),
                    ),
                ],
              ),
            ),
        ],
      );
    },
  );
}

class _Segment<T> extends StatelessWidget {
  const _Segment({
    required this.option,
    required this.selected,
    required this.style,
    required this.pill,
    required this.onTap,
    this.semanticsLabel,
  });

  final ChoiceOption<T> option;
  final bool selected;
  final TextStyle style;
  final bool pill;
  final VoidCallback? onTap;
  final String? semanticsLabel;

  @override
  Widget build(BuildContext context) {
    final BorderRadius radius = BorderRadius.circular(
      pill ? Dimensions.circular : Dimensions.fourteen,
    );
    return Semantics(
      button: true,
      inMutuallyExclusiveGroup: true,
      checked: selected,
      selected: selected,
      enabled: onTap != null,
      label: semanticsLabel == null
          ? option.label
          : '$semanticsLabel: ${option.label}',
      excludeSemantics: true,
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: Dimensions.fortyEight),
        child: AnimatedContainer(
          duration: MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : const Duration(milliseconds: 150),
          curve: Curves.easeInOut,
          decoration: BoxDecoration(
            color: selected ? context.ink : Colors.transparent,
            borderRadius: radius,
            border: Border.all(
              color: selected
                  ? context.ink
                  : context.ink.withValues(alpha: 0.3),
              width: 1.5,
            ),
          ),
          child: Material(
            color: Colors.transparent,
            borderRadius: radius,
            child: InkWell(
              borderRadius: radius,
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: Dimensions.eight,
                  vertical: Dimensions.ten,
                ),
                child: Center(
                  child: Text(
                    option.label,
                    textAlign: TextAlign.center,
                    style: style.copyWith(
                      color: selected ? context.paper : context.ink,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
