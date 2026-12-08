import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:seizure_app/core/constants/dimensions.dart';
import 'package:seizure_app/core/themes/app_palette.dart';
import 'package:seizure_app/core/widgets/neu_well.dart';

/// Building blocks of the Neumorphic style, taken from the neumorphic
/// design boards (`Neu*.dc.html` on the design canvas). Use them only when
/// `context.design.neumorphic` is true; Dot matrix keeps its own widgets.
///
/// Board shadows (`sh(offset, blur)`): cards and bars `sh(8, 18)`, buttons
/// and tiles `sh(5, 10)`, round icon buttons `sh(6, 12)`; insets `ins(4, 8)`
/// for pills, selected chips and the active tab, `ins(12, 24)` for wells.
extension NeuTokens on BuildContext {
  Brightness get _b => Theme.of(this).brightness;
  bool get _dark => _b == Brightness.dark;

  Color get neuBg => _dark ? AppDesign.neuDark : AppDesign.neuLight;
  Color get neuFg => _dark ? AppDesign.neuInkDark : AppDesign.neuInkLight;

  /// Board `muted`: secondary text.
  Color get neuMuted =>
      _dark ? const Color(0xFFB4BCC9) : const Color(0xFF3E4654);

  /// Board `faint`: tertiary text, inactive icons.
  Color get neuFaint =>
      _dark ? const Color(0xFF9AA3B2) : const Color(0xFF535C6B);

  /// Board `track`: soft dividers and empty tracks.
  Color get neuTrack =>
      _dark ? const Color(0xFF1F242B) : const Color(0xFFD3D9E2);
  Color get neuDanger =>
      _dark ? const Color(0xFFFF8A8A) : const Color(0xFFB01522);
  Color get neuOk => AppDesign.neuOk(_b);
  Color get neuSos => design.accent ?? neuFg;

  /// SOS red for text and icons on the page. [neuSos] is for fills (the
  /// disc, dots, the countdown ring): as text it is 4.2:1 on the light page
  /// and 2.8:1 on the dark one. These reach 5.5:1 and 5.7:1 (WCAG AA).
  Color get neuSosInk =>
      _dark ? const Color(0xFFFF7A84) : const Color(0xFFB3202C);

  /// A modal sits over a dim scrim, so its highlight needs less intensity
  /// than a card on the page to avoid a luminous halo.
  List<BoxShadow> get neuDialogShadows => <BoxShadow>[
    BoxShadow(
      color: AppDesign.neuShadowDark(_b).withValues(alpha: 0.45),
      offset: const Offset(4, 4),
      blurRadius: 10,
    ),
    BoxShadow(
      color: AppDesign.neuShadowLight(_b).withValues(alpha: 0.2),
      offset: const Offset(-3, -3),
      blurRadius: 8,
    ),
  ];

  /// `sh(offset, blur)` from the boards.
  List<BoxShadow> neuRaise(double offset, double blur) => <BoxShadow>[
    BoxShadow(
      color: AppDesign.neuShadowDark(_b),
      offset: Offset(offset, offset),
      blurRadius: blur,
    ),
    BoxShadow(
      color: AppDesign.neuShadowLight(_b),
      offset: Offset(-offset, -offset),
      blurRadius: blur,
    ),
  ];
}

/// A raised card: board `raise` = `sh(8, 18)`, radius 24.
class NeuCard extends StatelessWidget {
  const NeuCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(Dimensions.sixteen),
    this.radius = 24,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;

  @override
  Widget build(BuildContext context) => Container(
    padding: padding,
    decoration: BoxDecoration(
      color: context.neuBg,
      borderRadius: BorderRadius.circular(radius),
      boxShadow: context.neuRaise(8, 18),
    ),
    child: child,
  );
}

/// An inset area: pills, the selected tab, tracks, wells.
class NeuInset extends StatelessWidget {
  const NeuInset({
    super.key,
    required this.child,
    this.padding = EdgeInsets.zero,
    this.radius = 16,
    this.depth = 4,
    this.circle = false,
    this.color,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final double depth;
  final bool circle;

  /// Fill; the page colour by default.
  final Color? color;

  @override
  Widget build(BuildContext context) => NeuWell(
    circle: circle,
    radius: radius,
    depth: depth,
    color: color,
    child: Padding(padding: padding, child: child),
  );
}

/// Anything you can press: raised at rest (`sh(5, 10)` by default), sunk
/// while pressed, flat when disabled. Gives haptics and a button role.
class NeuPressable extends StatefulWidget {
  const NeuPressable({
    super.key,
    required this.child,
    required this.onTap,
    this.radius = 16,
    this.offset = 5,
    this.blur = 10,
    this.circle = false,
    this.selected = false,
    this.semanticLabel,
    this.tooltip,
    this.padding = EdgeInsets.zero,
    this.minHeight = Dimensions.fortyEight,
    this.heavyHaptic = false,
    this.color,
  });

  final Widget child;
  final VoidCallback? onTap;
  final double radius;
  final double offset;
  final double blur;
  final bool circle;

  /// Selected things stay inset (chips, segments, the active tab).
  final bool selected;
  final String? semanticLabel;
  final String? tooltip;
  final EdgeInsetsGeometry padding;
  final double minHeight;
  final bool heavyHaptic;

  /// Fill; the page colour by default.
  final Color? color;

  @override
  State<NeuPressable> createState() => _NeuPressableState();
}

class _NeuPressableState extends State<NeuPressable> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final bool enabled = widget.onTap != null;
    final bool sunk = enabled && (_down || widget.selected);
    final Widget content = ConstrainedBox(
      constraints: BoxConstraints(
        minHeight: widget.minHeight,
        minWidth: widget.circle ? widget.minHeight : 0,
      ),
      child: Padding(padding: widget.padding, child: widget.child),
    );
    Widget body;
    if (sunk) {
      body = NeuWell(
        circle: widget.circle,
        radius: widget.radius,
        depth: 4,
        color: widget.color,
        child: content,
      );
    } else {
      body = AnimatedContainer(
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 140),
        curve: Curves.easeInOut,
        decoration: BoxDecoration(
          color: widget.color ?? context.neuBg,
          shape: widget.circle ? BoxShape.circle : BoxShape.rectangle,
          borderRadius: widget.circle
              ? null
              : BorderRadius.circular(widget.radius),
          boxShadow: enabled
              ? context.neuRaise(widget.offset, widget.blur)
              : const <BoxShadow>[],
        ),
        child: content,
      );
    }
    if (enabled && widget.selected) {
      // An inset alone is a 1.2–1.4:1 shadow, too faint to show which
      // chip is chosen (WCAG 1.4.11 asks for 3:1), so selected things also
      // get a thin ink ring.
      body = DecoratedBox(
        position: DecorationPosition.foreground,
        decoration: BoxDecoration(
          shape: widget.circle ? BoxShape.circle : BoxShape.rectangle,
          borderRadius: widget.circle
              ? null
              : BorderRadius.circular(widget.radius),
          border: Border.all(color: context.neuFg, width: 1.5),
        ),
        child: body,
      );
    }
    Widget result = Semantics(
      button: true,
      enabled: enabled,
      selected: widget.selected,
      label: widget.semanticLabel,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: enabled ? (_) => setState(() => _down = true) : null,
        onTapCancel: enabled ? () => setState(() => _down = false) : null,
        onTapUp: enabled ? (_) => setState(() => _down = false) : null,
        onTap: enabled
            ? () {
                widget.heavyHaptic
                    ? HapticFeedback.heavyImpact()
                    : HapticFeedback.selectionClick();
                widget.onTap!();
              }
            : null,
        child: DefaultTextStyle.merge(
          style: TextStyle(color: enabled ? context.neuFg : context.neuFaint),
          child: IconTheme.merge(
            data: IconThemeData(
              color: enabled ? context.neuFg : context.neuFaint,
            ),
            child: body,
          ),
        ),
      ),
    );
    if (widget.tooltip != null) {
      result = Tooltip(message: widget.tooltip!, child: result);
    }
    return result;
  }
}

/// A round raised icon button (board: 48, `sh(6, 12)`).
class NeuIconButton extends StatelessWidget {
  const NeuIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.size = Dimensions.fortyEight,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;
  final double size;

  @override
  Widget build(BuildContext context) => NeuPressable(
    circle: true,
    offset: 6,
    blur: 12,
    minHeight: size,
    tooltip: tooltip,
    semanticLabel: tooltip,
    onTap: onPressed,
    child: SizedBox.square(dimension: size, child: Icon(icon, size: 22)),
  );
}

/// A soft raised pill button (board: secondary and primary actions alike;
/// weight tells them apart).
class NeuPillButton extends StatelessWidget {
  const NeuPillButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.primary = false,
    this.minHeight = 56,
    this.textColor,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool primary;
  final double minHeight;
  final Color? textColor;

  @override
  Widget build(BuildContext context) => NeuPressable(
    radius: Dimensions.circular,
    minHeight: minHeight,
    padding: const EdgeInsets.symmetric(
      horizontal: Dimensions.twenty,
      vertical: Dimensions.ten,
    ),
    onTap: onPressed,
    child: Center(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (icon != null) ...<Widget>[
            Icon(icon, size: 20, color: textColor),
            const SizedBox(width: Dimensions.ten),
          ],
          Flexible(
            child: Text(
              label,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                fontWeight: primary ? FontWeight.w700 : FontWeight.w600,
                color:
                    textColor ??
                    (onPressed == null ? context.neuFaint : context.neuFg),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

/// The inset status pill with a dot (board: "Ready · 3 in your Circle").
class NeuStatusPill extends StatelessWidget {
  const NeuStatusPill({super.key, required this.text, required this.dot});

  final String text;
  final Color dot;

  @override
  Widget build(BuildContext context) => NeuInset(
    radius: Dimensions.circular,
    padding: const EdgeInsets.symmetric(
      horizontal: Dimensions.sixteen,
      vertical: Dimensions.ten,
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Container(
          width: Dimensions.ten,
          height: Dimensions.ten,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: dot,
            boxShadow: <BoxShadow>[
              BoxShadow(color: dot.withValues(alpha: 0.6), blurRadius: 8),
            ],
          ),
        ),
        const SizedBox(width: Dimensions.ten),
        Flexible(
          child: Text(
            text,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: context.neuMuted,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    ),
  );
}

/// A segmented choice: an inset track with the selected option raised
/// (board: Profile Style / Theme, Daily log Week / Month).
class NeuSegmented<T> extends StatelessWidget {
  const NeuSegmented({
    super.key,
    required this.options,
    required this.selected,
    required this.onChanged,
    required this.semanticsLabel,
  });

  final List<(T, String)> options;
  final T? selected;
  final ValueChanged<T> onChanged;
  final String semanticsLabel;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    label: semanticsLabel,
    child: NeuInset(
      radius: Dimensions.circular,
      padding: const EdgeInsets.all(Dimensions.four),
      child: Row(
        children: <Widget>[
          for (final (T value, String label) in options)
            Expanded(
              child: Semantics(
                inMutuallyExclusiveGroup: true,
                checked: value == selected,
                button: true,
                label: label,
                excludeSemantics: true,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () {
                    HapticFeedback.selectionClick();
                    onChanged(value);
                  },
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 44),
                    alignment: Alignment.center,
                    padding: const EdgeInsets.symmetric(
                      horizontal: Dimensions.eight,
                    ),
                    decoration: value == selected
                        ? BoxDecoration(
                            color: context.neuBg,
                            borderRadius: BorderRadius.circular(
                              Dimensions.circular,
                            ),
                            boxShadow: context.neuRaise(4, 8),
                          )
                        : null,
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        fontWeight: value == selected
                            ? FontWeight.w700
                            : FontWeight.w500,
                        color: value == selected
                            ? context.neuFg
                            : context.neuMuted,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    ),
  );
}

/// A switch: inset track, raised thumb (board: ink thumb when on, faint
/// when off; the word on/off is said by the row's label).
class NeuSwitch extends StatelessWidget {
  const NeuSwitch({
    super.key,
    required this.value,
    required this.onChanged,
    required this.semanticLabel,
  });

  final bool value;
  final ValueChanged<bool>? onChanged;
  final String semanticLabel;

  @override
  Widget build(BuildContext context) => Semantics(
    toggled: value,
    enabled: onChanged != null,
    label: semanticLabel,
    excludeSemantics: true,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onChanged == null
          ? null
          : () {
              HapticFeedback.selectionClick();
              onChanged!(!value);
            },
      child: SizedBox(
        width: 60,
        height: Dimensions.fortyEight,
        child: Center(
          child: SizedBox(
            width: 56,
            height: 32,
            // On: an ink track with a page-coloured knob on the right. Off:
            // an inset track with a grey knob on the left. Shadows alone
            // could not tell the two apart in sunlight.
            child: NeuInset(
              radius: Dimensions.circular,
              depth: 3,
              color: value ? context.neuFg : null,
              padding: const EdgeInsets.all(Dimensions.four),
              child: AnimatedAlign(
                duration: MediaQuery.disableAnimationsOf(context)
                    ? Duration.zero
                    : const Duration(milliseconds: 150),
                alignment: value ? Alignment.centerRight : Alignment.centerLeft,
                child: Container(
                  width: 24,
                  height: 24,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: value ? context.neuBg : context.neuFaint,
                    boxShadow: context.neuRaise(2, 4),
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

/// The title row of a tab (board: 22–24px bold title, round raised
/// actions on the right).
class NeuScreenHeader extends StatelessWidget {
  const NeuScreenHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.actions = const <Widget>[],
  });

  final String title;
  final String? subtitle;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) => Row(
    children: <Widget>[
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            if (subtitle != null)
              Text(
                subtitle!,
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(color: context.neuMuted),
              ),
            Semantics(
              header: true,
              child: Text(
                title,
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  fontSize: 22,
                  color: context.neuFg,
                ),
              ),
            ),
          ],
        ),
      ),
      for (final Widget action in actions) ...<Widget>[
        const SizedBox(width: Dimensions.twelve),
        action,
      ],
    ],
  );
}

/// A soft divider between rows in a card (board `track`).
class NeuDivider extends StatelessWidget {
  const NeuDivider({super.key});

  @override
  Widget build(BuildContext context) =>
      Container(height: 1, color: context.neuTrack);
}

/// A small inset label pill (board tags such as "Optional").
class NeuTag extends StatelessWidget {
  const NeuTag({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) => NeuInset(
    radius: Dimensions.circular,
    depth: 2,
    padding: const EdgeInsets.symmetric(
      horizontal: Dimensions.ten,
      vertical: Dimensions.four,
    ),
    child: Text(
      label,
      style: Theme.of(context).textTheme.labelSmall?.copyWith(
        fontWeight: FontWeight.w700,
        color: context.neuMuted,
      ),
    ),
  );
}
