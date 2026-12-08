import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:seizure_app/core/constants/dimensions.dart';
import 'package:seizure_app/core/widgets/neu/neu.dart';
import 'package:seizure_app/core/widgets/neu_well.dart';

/// Neumorphic pieces of the Daily log board (`NeuDailyLog.dc.html`) used by
/// Daily log, its check-in card and the log and report sheets. Use them
/// only when `context.design.neumorphic` is true.

/// Board text: DM Sans from the theme at an explicit board size.
TextStyle neuText(
  BuildContext context,
  double size, {
  FontWeight weight = FontWeight.w400,
  Color? color,
  double? height,
  double? letterSpacing,
  bool tabular = false,
}) => (Theme.of(context).textTheme.bodyMedium ?? const TextStyle()).copyWith(
  fontSize: size,
  fontWeight: weight,
  color: color ?? context.neuFg,
  height: height,
  letterSpacing: letterSpacing,
  fontFeatures: tabular
      ? const <FontFeature>[FontFeature.tabularFigures()]
      : null,
);

/// Board `field`: the 1.5px outline of text and time fields.
extension NeuFieldColor on BuildContext {
  Color get neuField => Theme.of(this).brightness == Brightness.dark
      ? const Color(0xFF8A93A3)
      : const Color(0xFF7B8494);
}

/// The red diamond that marks SOS on the board: a square turned 45°.
class SosDiamond extends StatelessWidget {
  const SosDiamond({super.key, this.size = Dimensions.six});

  final double size;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: Transform.rotate(
      angle: math.pi / 4,
      child: ColoredBox(color: context.neuSos),
    ),
  );
}

/// A raised pill action (board: Report, + Log a seizure, + Add a note,
/// Close, Save). Raised `sh(5, 10)`, sunk while pressed.
class NeuActionPill extends StatelessWidget {
  const NeuActionPill({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.minHeight = Dimensions.fortyEight,
    this.fontSize = 15,
    this.weight = FontWeight.w600,
    this.horizontalPadding = Dimensions.eighteen,
    this.color,
    this.child,
    this.semanticLabel,
    this.primary,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final double minHeight;
  final double fontSize;
  final FontWeight weight;
  final double horizontalPadding;

  /// Text colour; ink by default.
  final Color? color;

  /// Replaces the label, for a progress indicator while saving.
  final Widget? child;
  final String? semanticLabel;
  final bool? primary;

  @override
  Widget build(BuildContext context) {
    final bool raised = primary != false;
    final Color ink = onPressed == null
        ? context.neuFaint
        : color ?? (raised ? context.neuFg : context.neuMuted);
    return NeuPressable(
      radius: Dimensions.circular,
      offset: raised ? 4 : 0,
      blur: raised ? 8 : 0,
      minHeight: minHeight,
      semanticLabel: semanticLabel,
      padding: EdgeInsets.symmetric(
        horizontal: horizontalPadding,
        vertical: Dimensions.six,
      ),
      onTap: onPressed,
      child: Center(
        widthFactor: 1,
        child:
            child ??
            Row(
              mainAxisSize: MainAxisSize.min,
              spacing: Dimensions.eight,
              children: <Widget>[
                if (icon != null) Icon(icon, size: 18, color: ink),
                Flexible(
                  child: Text(
                    label,
                    textAlign: TextAlign.center,
                    style: neuText(
                      context,
                      fontSize,
                      weight: weight,
                      color: ink,
                    ),
                  ),
                ),
              ],
            ),
      ),
    );
  }
}

/// A board choice tile (`seg`): raised at rest, inset and bold when chosen.
/// [radio] gives it radio semantics; otherwise it is a toggle.
class NeuChoiceTile extends StatelessWidget {
  const NeuChoiceTile({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.radio = true,
    this.pill = false,
  });

  final String label;
  final bool selected;
  final VoidCallback? onTap;
  final bool radio;

  /// Trigger chips are pills sized to their text; scale options are tiles.
  final bool pill;

  @override
  Widget build(BuildContext context) => Semantics(
    inMutuallyExclusiveGroup: radio ? true : null,
    checked: radio ? selected : null,
    toggled: radio ? null : selected,
    child: NeuPressable(
      radius: pill ? Dimensions.circular : Dimensions.sixteen,
      selected: selected,
      onTap: onTap,
      semanticLabel: label,
      padding: EdgeInsets.symmetric(
        horizontal: pill ? Dimensions.sixteen : Dimensions.six,
        vertical: Dimensions.six,
      ),
      child: Center(
        widthFactor: pill ? 1 : null,
        child: ExcludeSemantics(
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: neuText(
              context,
              14,
              weight: selected ? FontWeight.w700 : FontWeight.w600,
              color: onTap == null ? context.neuFaint : context.neuFg,
            ),
          ),
        ),
      ),
    ),
  );
}

/// The board's flat segmented choice (`flatSeg`): no track; the chosen
/// option sits inset, the others are flat (Week / Month, report period).
class NeuFlatSegments<T> extends StatelessWidget {
  const NeuFlatSegments({
    super.key,
    required this.options,
    required this.selected,
    required this.onChanged,
    required this.semanticsLabel,
    this.fontSize = 15,
  });

  final List<(T, String)> options;
  final T selected;
  final ValueChanged<T>? onChanged;
  final String semanticsLabel;
  final double fontSize;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    label: semanticsLabel,
    explicitChildNodes: true,
    child: Padding(
      padding: const EdgeInsets.all(Dimensions.six),
      child: Row(
        spacing: Dimensions.six,
        children: <Widget>[
          for (final (T value, String label) in options)
            Expanded(
              child: _FlatSegment(
                label: label,
                selected: value == selected,
                fontSize: fontSize,
                onTap: onChanged == null
                    ? null
                    : () {
                        HapticFeedback.selectionClick();
                        onChanged!(value);
                      },
              ),
            ),
        ],
      ),
    ),
  );
}

class _FlatSegment extends StatelessWidget {
  const _FlatSegment({
    required this.label,
    required this.selected,
    required this.fontSize,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final double fontSize;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final Widget text = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: Dimensions.fortyEight),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: Dimensions.eight,
            vertical: Dimensions.six,
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: neuText(
              context,
              fontSize,
              weight: selected ? FontWeight.w700 : FontWeight.w600,
              color: onTap == null ? context.neuFaint : context.neuFg,
            ),
          ),
        ),
      ),
    );
    return Semantics(
      button: true,
      inMutuallyExclusiveGroup: true,
      checked: selected,
      enabled: onTap != null,
      label: label,
      excludeSemantics: true,
      onTap: onTap,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: selected
            ? NeuWell(radius: Dimensions.circular, depth: 4, child: text)
            : text,
      ),
    );
  }
}

/// A round raised − / + button (board: 48, `sh(6, 12)`, a bold glyph).
class NeuStepButton extends StatelessWidget {
  const NeuStepButton({
    super.key,
    required this.increase,
    required this.tooltip,
    required this.onPressed,
  });

  /// + when true, − when false.
  final bool increase;
  final String tooltip;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => NeuIconButton(
    icon: increase ? Icons.add_rounded : Icons.remove_rounded,
    tooltip: tooltip,
    onPressed: onPressed,
  );
}

/// An inset well drawn behind its content, so raised buttons inside it keep
/// their full shadow (board: the duration wells).
class NeuWellBehind extends StatelessWidget {
  const NeuWellBehind({
    super.key,
    required this.child,
    this.radius = Dimensions.twentyFour,
    this.padding = const EdgeInsets.all(Dimensions.eight),
  });

  final Widget child;
  final double radius;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) => Stack(
    children: <Widget>[
      Positioned.fill(
        child: NeuWell(
          radius: radius,
          depth: 4,
          child: const SizedBox.expand(),
        ),
      ),
      Padding(padding: padding, child: child),
    ],
  );
}

/// A row that is one switch (board: title, muted subtitle, inset track).
/// The whole row toggles, and it is at least 52 high.
class NeuSwitchRow extends StatelessWidget {
  const NeuSwitchRow({
    super.key,
    required this.title,
    required this.value,
    required this.onChanged,
    this.subtitle,
  });

  final String title;
  final String? subtitle;
  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    final VoidCallback? toggle = onChanged == null
        ? null
        : () {
            HapticFeedback.selectionClick();
            onChanged!(!value);
          };
    return Semantics(
      toggled: value,
      enabled: onChanged != null,
      label: title,
      hint: subtitle,
      excludeSemantics: true,
      onTap: toggle,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: toggle,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 52),
          child: Row(
            spacing: Dimensions.twelve,
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  spacing: Dimensions.two,
                  children: <Widget>[
                    Text(
                      title,
                      style: neuText(context, 15, weight: FontWeight.w700),
                    ),
                    if (subtitle != null)
                      Text(
                        subtitle!,
                        style: neuText(context, 13, color: context.neuMuted),
                      ),
                  ],
                ),
              ),
              NeuSwitch(
                value: value,
                onChanged: onChanged,
                semanticLabel: title,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A labelled inset text field (board: Note, Notes): label above, a 1.5px
/// outlined field pressed into the page, radius 18.
class NeuTextField extends StatelessWidget {
  const NeuTextField({
    super.key,
    required this.label,
    required this.controller,
    this.hint,
    this.maxLength,
    this.minLines = 1,
    this.maxLines = 1,
    this.onChanged,
    this.autofocus = false,
    this.keyboardType,
    this.inputFormatters,
    this.textCapitalization = TextCapitalization.sentences,
  });

  final String label;
  final TextEditingController controller;
  final String? hint;
  final int? maxLength;
  final int minLines;
  final int maxLines;
  final ValueChanged<String>? onChanged;
  final bool autofocus;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? inputFormatters;
  final TextCapitalization textCapitalization;

  @override
  Widget build(BuildContext context) {
    OutlineInputBorder outline(Color color, double width) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(Dimensions.eighteen),
      borderSide: BorderSide(color: color, width: width),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: Dimensions.eight,
      children: <Widget>[
        ExcludeSemantics(
          child: Text(
            label,
            style: neuText(context, 15, weight: FontWeight.w700),
          ),
        ),
        NeuWell(
          radius: Dimensions.eighteen,
          depth: 4,
          child: Semantics(
            label: label,
            child: TextField(
              controller: controller,
              autofocus: autofocus,
              maxLength: maxLength,
              minLines: minLines,
              maxLines: maxLines,
              keyboardType: keyboardType,
              inputFormatters: inputFormatters,
              textCapitalization: textCapitalization,
              onChanged: onChanged,
              style: neuText(
                context,
                16,
                weight: FontWeight.w500,
                height: 1.45,
              ),
              decoration: InputDecoration(
                hintText: hint,
                hintStyle: neuText(context, 16, color: context.neuMuted),
                counterText: '',
                filled: false,
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: Dimensions.sixteen,
                  vertical: Dimensions.fourteen,
                ),
                border: outline(context.neuField, 1.5),
                enabledBorder: outline(context.neuField, 1.5),
                focusedBorder: outline(context.neuFg, 2),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// A sheet's title row: bold title, raised Close pill.
class NeuSheetHeader extends StatelessWidget {
  const NeuSheetHeader({super.key, required this.title, required this.onClose});

  final String title;
  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context) => Row(
    spacing: Dimensions.twelve,
    children: <Widget>[
      Expanded(
        child: Semantics(
          header: true,
          child: Text(
            title,
            style: neuText(context, 22, weight: FontWeight.w700),
          ),
        ),
      ),
      NeuActionPill(
        label: 'Close',
        primary: false,
        horizontalPadding: Dimensions.sixteen,
        onPressed: onClose,
      ),
    ],
  );
}

/// The board's confirmation dialog: a raised card (radius 32), the safe
/// choice first, the action in the danger colour below it. Returns true
/// when [confirmLabel] was chosen.
Future<bool> showNeuConfirm(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  String cancelLabel = 'Cancel',
  bool danger = true,
}) async =>
    await showDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        insetPadding: const EdgeInsets.symmetric(
          horizontal: Dimensions.twenty,
          vertical: Dimensions.twentyFour,
        ),
        child: Container(
          padding: const EdgeInsets.fromLTRB(
            Dimensions.twenty,
            Dimensions.twentyFour,
            Dimensions.twenty,
            Dimensions.twenty,
          ),
          decoration: BoxDecoration(
            color: ctx.neuBg,
            borderRadius: BorderRadius.circular(Dimensions.thirtyTwo),
            boxShadow: ctx.neuRaise(8, 18),
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: Dimensions.fourteen,
              children: <Widget>[
                Semantics(
                  header: true,
                  child: Text(
                    title,
                    style: neuText(ctx, 22, weight: FontWeight.w700),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(bottom: Dimensions.four),
                  child: Text(
                    message,
                    style: neuText(ctx, 15, color: ctx.neuMuted, height: 1.45),
                  ),
                ),
                NeuActionPill(
                  label: cancelLabel,
                  primary: danger,
                  minHeight: 56,
                  fontSize: 16,
                  weight: FontWeight.w700,
                  onPressed: () => Navigator.of(ctx).pop(false),
                ),
                NeuActionPill(
                  label: confirmLabel,
                  primary: !danger,
                  minHeight: 56,
                  fontSize: 16,
                  weight: FontWeight.w700,
                  color: danger ? ctx.neuDanger : null,
                  onPressed: () => Navigator.of(ctx).pop(true),
                ),
              ],
            ),
          ),
        ),
      ),
    ) ==
    true;
