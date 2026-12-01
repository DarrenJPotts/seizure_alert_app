import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:seizure_app/core/constants/dimensions.dart';
import 'package:seizure_app/core/widgets/bottom_sheet/app_bottom_sheet.dart';
import 'package:seizure_app/core/widgets/neu/neu.dart';
import 'package:seizure_app/core/widgets/neu_well.dart';

/// Settings in the Neumorphic style, from the Profile design board
/// (`NeuProfile.dc.html`): raised section cards whose rows are raised tiles
/// when a card holds four rows or fewer and plain rows with soft dividers
/// when it holds more, board switches, segmented tracks, sheet headers with
/// a Close pill, inset fields and pill buttons. Use only when
/// `context.design.neumorphic` is true.

/// Board colours not in [NeuTokens].
extension NeuSettingsTokens on BuildContext {
  bool get _isDark => Theme.of(this).brightness == Brightness.dark;

  /// Board `field`: the 1.5px border of inputs.
  Color get neuFieldBorder =>
      _isDark ? const Color(0xFF8A93A3) : const Color(0xFF7B8494);

  /// Board `inv` / `invFg`: inverted surfaces (medical card preview, the
  /// ✓ glyph).
  Color get neuInv => neuFg;
  Color get neuInvFg => _isDark ? const Color(0xFF232A35) : Colors.white;

  /// Board `focus`: the focus ring.
  Color get neuFocus =>
      _isDark ? const Color(0xFF8EA2FF) : const Color(0xFF3B5BDB);

  /// Board text: [size] in px (16px = 1em), DM Sans from the theme.
  TextStyle neuText(
    double size, {
    FontWeight weight = FontWeight.w400,
    Color? color,
    double? height,
    double? letterSpacing,
  }) => (Theme.of(this).textTheme.bodyMedium ?? const TextStyle()).copyWith(
    fontSize: size,
    fontWeight: weight,
    color: color ?? neuFg,
    height: height,
    letterSpacing: letterSpacing,
  );
}

Duration _motion(BuildContext context, int ms) =>
    MediaQuery.disableAnimationsOf(context)
    ? Duration.zero
    : Duration(milliseconds: ms);

// ------------------------------------------------------------- Sections

/// A section title: 12px, bold, uppercase, faint (board `h2`).
class NeuSectionTitle extends StatelessWidget {
  const NeuSectionTitle(this.title, {super.key});

  final String title;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: Dimensions.four),
    child: Semantics(
      header: true,
      child: Text(
        title.toUpperCase(),
        style: context.neuText(
          12,
          weight: FontWeight.w700,
          color: context.neuFaint,
          letterSpacing: 0.72,
        ),
      ),
    ),
  );
}

/// How a row in a [NeuSettingsSection] is drawn.
class NeuRowScope extends InheritedWidget {
  const NeuRowScope({
    super.key,
    required this.tile,
    required this.separator,
    required super.child,
  });

  /// A raised tile (four rows or fewer) rather than a plain row.
  final bool tile;

  /// A soft divider under a plain row that is not the last.
  final bool separator;

  static NeuRowScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<NeuRowScope>();

  @override
  bool updateShouldNotify(NeuRowScope old) =>
      old.tile != tile || old.separator != separator;
}

/// A titled raised card of rows (board `secOf`): up to four rows are raised
/// tiles 12 apart inside 16 padding; more are plain rows with dividers.
class NeuSettingsSection extends StatelessWidget {
  const NeuSettingsSection({super.key, this.title, required this.rows});

  final String? title;
  final List<Widget> rows;

  @override
  Widget build(BuildContext context) {
    final bool tiles = rows.length <= 4;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (title != null) ...<Widget>[
          NeuSectionTitle(title!),
          const SizedBox(height: Dimensions.ten),
        ],
        NeuCard(
          padding: tiles
              ? const EdgeInsets.all(Dimensions.sixteen)
              : const EdgeInsets.symmetric(
                  horizontal: Dimensions.sixteen,
                  vertical: Dimensions.four,
                ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              for (int i = 0; i < rows.length; i++) ...<Widget>[
                if (tiles && i > 0) const SizedBox(height: Dimensions.twelve),
                NeuRowScope(
                  tile: tiles,
                  separator: !tiles && i < rows.length - 1,
                  child: rows[i],
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/// A titled raised card with free content (board App section: padding 16,
/// 18 between groups).
class NeuSettingsCard extends StatelessWidget {
  const NeuSettingsCard({super.key, this.title, required this.children});

  final String? title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: <Widget>[
      if (title != null) ...<Widget>[
        NeuSectionTitle(title!),
        const SizedBox(height: Dimensions.ten),
      ],
      NeuCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: Dimensions.eighteen,
          children: children,
        ),
      ),
    ],
  );
}

// ------------------------------------------------------------------ Rows

/// The pressable body of a row: a raised tile (sunk while pressed) or a
/// plain row with an optional divider, from the enclosing [NeuRowScope]
/// unless [tile] is given.
class NeuRowButton extends StatefulWidget {
  const NeuRowButton({
    super.key,
    required this.child,
    required this.onTap,
    this.minHeight = 64,
    this.tile,
  });

  final Widget child;
  final VoidCallback? onTap;
  final double minHeight;
  final bool? tile;

  @override
  State<NeuRowButton> createState() => _NeuRowButtonState();
}

class _NeuRowButtonState extends State<NeuRowButton> {
  bool _down = false;

  void _set(bool down) {
    if (_down != down) setState(() => _down = down);
  }

  @override
  Widget build(BuildContext context) {
    final NeuRowScope? scope = NeuRowScope.maybeOf(context);
    final bool tile = widget.tile ?? scope?.tile ?? false;
    final bool separator = widget.tile == null && (scope?.separator ?? false);
    final bool enabled = widget.onTap != null;
    final Widget content = ConstrainedBox(
      constraints: BoxConstraints(minHeight: widget.minHeight),
      child: Padding(
        // Plain rows in a section list sit 4 in; loose rows in a free card
        // (board App card) line up with its other content.
        padding: EdgeInsets.symmetric(
          horizontal: tile
              ? Dimensions.fourteen
              : scope == null
              ? 0
              : Dimensions.four,
          vertical: Dimensions.ten,
        ),
        child: Align(alignment: Alignment.centerLeft, child: widget.child),
      ),
    );
    final Widget body;
    if (_down && enabled) {
      body = NeuWell(
        radius: 16,
        depth: 4,
        color: context.neuBg,
        child: content,
      );
    } else if (tile) {
      body = AnimatedContainer(
        duration: _motion(context, 140),
        curve: Curves.easeInOut,
        decoration: BoxDecoration(
          color: context.neuBg,
          borderRadius: BorderRadius.circular(16),
          boxShadow: context.neuRaise(5, 10),
        ),
        child: content,
      );
    } else {
      body = DecoratedBox(
        decoration: BoxDecoration(
          border: separator
              ? Border(bottom: BorderSide(color: context.neuTrack))
              : null,
        ),
        child: content,
      );
    }
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: enabled ? (_) => _set(true) : null,
      onTapUp: enabled ? (_) => _set(false) : null,
      onTapCancel: enabled ? () => _set(false) : null,
      onTap: enabled
          ? () {
              HapticFeedback.selectionClick();
              widget.onTap!();
            }
          : null,
      child: body,
    );
  }
}

/// The ✓ / ! mark beside a value: ✓ on an inverted disc, ! in an inset
/// one. Never the only signal; the value says it in words.
class NeuGlyph extends StatelessWidget {
  const NeuGlyph({super.key, required this.ok, this.size = 20});

  final bool ok;
  final double size;

  @override
  Widget build(BuildContext context) {
    final TextStyle style = context.neuText(
      size * 0.5,
      weight: FontWeight.w700,
      color: ok ? context.neuInvFg : context.neuFg,
      height: 1,
    );
    // DM Sans has no ✓, so the tick is an icon.
    final Widget mark = Center(
      child: ok
          ? Icon(Icons.check, size: size * 0.62, color: context.neuInvFg)
          : Text('!', textScaler: TextScaler.noScaling, style: style),
    );
    return ExcludeSemantics(
      child: SizedBox.square(
        dimension: size,
        child: ok
            ? DecoratedBox(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: context.neuInv,
                ),
                child: mark,
              )
            : NeuWell(
                circle: true,
                depth: 2,
                color: context.neuBg,
                child: mark,
              ),
      ),
    );
  }
}

/// Label and an optional muted line under it.
class NeuRowLabel extends StatelessWidget {
  const NeuRowLabel({super.key, required this.label, this.sub, this.size = 16});

  final String label;
  final String? sub;
  final double size;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    mainAxisSize: MainAxisSize.min,
    children: <Widget>[
      Text(label, style: context.neuText(size, weight: FontWeight.w700)),
      if (sub != null && sub!.isNotEmpty) ...<Widget>[
        const SizedBox(height: Dimensions.two),
        Text(sub!, style: context.neuText(13, color: context.neuMuted)),
      ],
    ],
  );
}

/// A row that opens something: label (and sub line), a value with an
/// optional ✓ / ! glyph, and a chevron (board nav rows).
class NeuNavRow extends StatelessWidget {
  const NeuNavRow({
    super.key,
    required this.label,
    required this.onTap,
    this.sub,
    this.value,
    this.ok,
    this.loading = false,
    this.minHeight = 64,
    this.semanticLabel,
  });

  final String label;
  final String? sub;
  final String? value;

  /// Shows ✓ (true) or ! (false) before the value; none when null.
  final bool? ok;
  final bool loading;
  final VoidCallback? onTap;
  final double minHeight;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final bool warn = ok == false;
    final String spoken =
        semanticLabel ??
        <String>[
          label,
          if (sub != null && sub!.isNotEmpty) sub!,
          if (warn) 'needs attention',
          if (value != null && value!.isNotEmpty) value!,
        ].join(', ');
    return Semantics(
      button: true,
      enabled: onTap != null && !loading,
      label: spoken,
      excludeSemantics: true,
      child: NeuRowButton(
        minHeight: minHeight,
        onTap: loading ? null : onTap,
        child: _stacked(context)
            ? _stackedBody(context, warn)
            : _inlineBody(context, warn),
      ),
    );
  }

  /// At large text sizes the value goes under the label so neither has to
  /// break mid-word.
  static bool _stacked(BuildContext context) =>
      MediaQuery.textScalerOf(context).scale(16) > 22;

  Widget _valueText(BuildContext context, bool warn, TextAlign align) => Text(
    value!,
    textAlign: align,
    style: context.neuText(
      13,
      weight: FontWeight.w700,
      color: warn ? context.neuFg : context.neuMuted,
    ),
  );

  Widget _stackedBody(BuildContext context, bool warn) => Row(
    children: <Widget>[
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: Dimensions.four,
          children: <Widget>[
            NeuRowLabel(label: label, sub: sub),
            if (loading)
              SizedBox.square(
                dimension: Dimensions.sixteen,
                child: CircularProgressIndicator(
                  strokeWidth: 1.5,
                  color: context.neuFg,
                ),
              )
            else if ((value != null && value!.isNotEmpty) || ok != null)
              Row(
                children: <Widget>[
                  if (ok != null) ...<Widget>[
                    NeuGlyph(ok: ok!),
                    const SizedBox(width: Dimensions.six),
                  ],
                  if (value != null && value!.isNotEmpty)
                    Flexible(child: _valueText(context, warn, TextAlign.start)),
                ],
              ),
          ],
        ),
      ),
      const SizedBox(width: Dimensions.six),
      Icon(Icons.chevron_right, size: 20, color: context.neuFg),
    ],
  );

  Widget _inlineBody(BuildContext context, bool warn) => Row(
    children: <Widget>[
      Expanded(
        child: NeuRowLabel(label: label, sub: sub),
      ),
      if (loading) ...<Widget>[
        const SizedBox(width: Dimensions.ten),
        SizedBox.square(
          dimension: Dimensions.sixteen,
          child: CircularProgressIndicator(
            strokeWidth: 1.5,
            color: context.neuFg,
          ),
        ),
      ] else if ((value != null && value!.isNotEmpty) ||
          ok != null) ...<Widget>[
        const SizedBox(width: Dimensions.ten),
        // The value keeps its width (board `flex-shrink: 0`) up to
        // about 40% of the screen, then wraps.
        ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: MediaQuery.sizeOf(context).width * 0.38,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.end,
            children: <Widget>[
              if (ok != null) ...<Widget>[
                NeuGlyph(ok: ok!),
                const SizedBox(width: Dimensions.six),
              ],
              if (value != null && value!.isNotEmpty)
                Flexible(child: _valueText(context, warn, TextAlign.end)),
            ],
          ),
        ),
      ],
      const SizedBox(width: Dimensions.ten),
      Icon(Icons.chevron_right, size: 20, color: context.neuFg),
    ],
  );
}

/// The board switch: a 54×32 inset track, a 24 knob (ink when on, faint
/// when off). Decorative; the row carries the switch semantics.
class NeuKnob extends StatelessWidget {
  const NeuKnob({super.key, required this.value});

  final bool value;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: SizedBox(
      width: 54,
      height: 32,
      child: NeuWell(
        radius: 16,
        depth: 4,
        color: context.neuBg,
        child: Padding(
          padding: const EdgeInsets.all(Dimensions.four),
          child: AnimatedAlign(
            duration: _motion(context, 200),
            curve: const Cubic(0.2, 0.8, 0.2, 1),
            alignment: value ? Alignment.centerRight : Alignment.centerLeft,
            child: Container(
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: value ? context.neuFg : context.neuFaint,
                boxShadow: context.neuRaise(2, 4),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

/// A whole-row switch (board `role="switch"` rows).
class NeuSwitchRow extends StatelessWidget {
  const NeuSwitchRow({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    this.sub,
    this.loading = false,
    this.tile,
    this.minHeight = 64,
    this.labelSize = 16,
  });

  final String label;
  final String? sub;
  final bool value;
  final ValueChanged<bool>? onChanged;
  final bool loading;

  /// Forces a tile or plain row; from the section otherwise.
  final bool? tile;
  final double minHeight;
  final double labelSize;

  @override
  Widget build(BuildContext context) => Semantics(
    toggled: value,
    enabled: onChanged != null && !loading,
    label: sub == null || sub!.isEmpty ? label : '$label. $sub',
    excludeSemantics: true,
    child: NeuRowButton(
      tile: tile,
      minHeight: minHeight,
      onTap: loading || onChanged == null ? null : () => onChanged!(!value),
      child: Row(
        children: <Widget>[
          Expanded(
            child: NeuRowLabel(label: label, sub: sub, size: labelSize),
          ),
          const SizedBox(width: Dimensions.twelve),
          if (loading)
            SizedBox(
              width: 54,
              child: Center(
                child: SizedBox.square(
                  dimension: Dimensions.twenty,
                  child: CircularProgressIndicator(
                    strokeWidth: 1.5,
                    color: context.neuFg,
                  ),
                ),
              ),
            )
          else
            NeuKnob(value: value),
        ],
      ),
    ),
  );
}

// -------------------------------------------------------------- Choices

/// A segmented choice (board Style / Theme): an inset pill track, padding
/// and gap 6, the chosen option raised `sh(4, 8)` in bold ink.
class NeuSegmentTrack<T> extends StatelessWidget {
  const NeuSegmentTrack({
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
    child: NeuWell(
      radius: Dimensions.circular,
      depth: 4,
      color: context.neuBg,
      child: Padding(
        padding: const EdgeInsets.all(Dimensions.six),
        child: Row(
          spacing: Dimensions.six,
          children: <Widget>[
            for (final (T value, String label) in options)
              Expanded(
                child: _Segment(
                  label: label,
                  on: value == selected,
                  onTap: () {
                    HapticFeedback.selectionClick();
                    onChanged(value);
                  },
                ),
              ),
          ],
        ),
      ),
    ),
  );
}

class _Segment extends StatelessWidget {
  const _Segment({required this.label, required this.on, required this.onTap});

  final String label;
  final bool on;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    inMutuallyExclusiveGroup: true,
    checked: on,
    button: true,
    label: label,
    excludeSemantics: true,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: AnimatedContainer(
        duration: _motion(context, 150),
        constraints: const BoxConstraints(minHeight: Dimensions.fortyEight),
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: Dimensions.six),
        decoration: BoxDecoration(
          color: on ? context.neuBg : context.neuBg.withValues(alpha: 0),
          borderRadius: BorderRadius.circular(Dimensions.circular),
          boxShadow: on ? context.neuRaise(4, 8) : const <BoxShadow>[],
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            label,
            maxLines: 1,
            style: context.neuText(
              14,
              weight: on ? FontWeight.w700 : FontWeight.w600,
              color: on ? context.neuFg : context.neuMuted,
            ),
          ),
        ),
      ),
    ),
  );
}

/// One choice of a few (board call-after and countdown options): raised
/// r16 tiles, the chosen one inset and bold.
class NeuChoiceGrid<T> extends StatelessWidget {
  const NeuChoiceGrid({
    super.key,
    required this.options,
    required this.selected,
    required this.onChanged,
  });

  final List<(T, String)> options;
  final T? selected;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) => Row(
    spacing: Dimensions.twelve,
    children: <Widget>[
      for (final (T value, String label) in options)
        Expanded(
          child: Semantics(
            inMutuallyExclusiveGroup: true,
            checked: value == selected,
            label: label,
            excludeSemantics: true,
            child: NeuPressable(
              selected: value == selected,
              onTap: () => onChanged(value),
              child: Center(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    label,
                    maxLines: 1,
                    style: context.neuText(
                      14,
                      weight: value == selected
                          ? FontWeight.w700
                          : FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
    ],
  );
}

/// An on/off pill (board "Rescue medication"): raised when off, inset and
/// bold when on.
class NeuToggleChip extends StatelessWidget {
  const NeuToggleChip({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) => Semantics(
    checked: value,
    enabled: onChanged != null,
    label: label,
    excludeSemantics: true,
    child: NeuPressable(
      radius: Dimensions.circular,
      selected: value,
      padding: const EdgeInsets.symmetric(horizontal: Dimensions.eighteen),
      onTap: onChanged == null ? null : () => onChanged!(!value),
      child: Center(
        widthFactor: 1,
        child: Text(
          label,
          style: context.neuText(
            14,
            weight: value ? FontWeight.w700 : FontWeight.w600,
            color: onChanged == null ? context.neuFaint : null,
          ),
        ),
      ),
    ),
  );
}

// -------------------------------------------------------------- Buttons

/// A raised pill: primary 56 tall at 17px bold, secondary 52 at 15px
/// semibold (board sheet actions). Flat and faint when disabled.
class NeuActionButton extends StatelessWidget {
  const NeuActionButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.primary = false,
    this.danger = false,
    this.bold,
    this.icon,
    this.busy = false,
    this.heavyHaptic = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool primary;
  final bool danger;

  /// Bold at secondary size (board "Turn SOS off").
  final bool? bold;
  final IconData? icon;

  /// Shows a spinner and ignores taps.
  final bool busy;
  final bool heavyHaptic;

  @override
  Widget build(BuildContext context) {
    final bool enabled = onPressed != null && !busy;
    final Color color = !enabled
        ? context.neuFaint
        : danger
        ? context.neuDanger
        : context.neuFg;
    return NeuPressable(
      radius: Dimensions.circular,
      minHeight: primary ? 56 : 52,
      heavyHaptic: heavyHaptic,
      semanticLabel: busy ? label : null,
      padding: const EdgeInsets.symmetric(
        horizontal: Dimensions.eighteen,
        vertical: Dimensions.eight,
      ),
      onTap: enabled ? onPressed : null,
      child: Center(
        child: busy
            ? SizedBox.square(
                dimension: Dimensions.twenty,
                child: CircularProgressIndicator(strokeWidth: 2, color: color),
              )
            : Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  if (icon != null) ...<Widget>[
                    Icon(icon, size: 18, color: color),
                    const SizedBox(width: Dimensions.ten),
                  ],
                  Flexible(
                    child: Text(
                      label,
                      textAlign: TextAlign.center,
                      style: context.neuText(
                        primary ? 17 : 15,
                        weight: primary || (bold ?? danger)
                            ? FontWeight.w700
                            : FontWeight.w600,
                        color: color,
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

/// A small raised pill: Edit, Close, Fix (48 tall).
class NeuSmallPill extends StatelessWidget {
  const NeuSmallPill({
    super.key,
    required this.label,
    required this.onPressed,
    this.semanticLabel,
    this.horizontalPadding = Dimensions.eighteen,
    this.fontSize = 15,
    this.weight = FontWeight.w600,
  });

  final String label;
  final VoidCallback? onPressed;
  final String? semanticLabel;
  final double horizontalPadding;
  final double fontSize;
  final FontWeight weight;

  @override
  Widget build(BuildContext context) => NeuPressable(
    radius: Dimensions.circular,
    semanticLabel: semanticLabel,
    padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
    onTap: onPressed,
    child: Center(
      widthFactor: 1,
      child: Text(
        label,
        style: context.neuText(
          fontSize,
          weight: weight,
          color: onPressed == null ? context.neuFaint : null,
        ),
      ),
    ),
  );
}

// ------------------------------------------------------------------ Text

/// Muted supporting copy (board 13px, line height 1.45).
class NeuNote extends StatelessWidget {
  const NeuNote(this.text, {super.key, this.color});

  final String text;
  final Color? color;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: context.neuText(13, color: color ?? context.neuMuted, height: 1.45),
  );
}

/// Body copy in sheets (board 15px, line height 1.5).
class NeuBody extends StatelessWidget {
  const NeuBody(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) =>
      Text(text, style: context.neuText(15, height: 1.5));
}

/// An inset panel (board notes and bullet lists: radius 18, `ins(4, 8)`).
class NeuInsetPanel extends StatelessWidget {
  const NeuInsetPanel({super.key, required this.child, this.padding});

  final Widget child;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) => NeuWell(
    radius: 18,
    depth: 4,
    color: context.neuBg,
    child: Padding(
      padding:
          padding ??
          const EdgeInsets.symmetric(
            horizontal: Dimensions.sixteen,
            vertical: Dimensions.fourteen,
          ),
      child: child,
    ),
  );
}

/// An inset bulleted list in muted 14px (board "what changes" lists).
class NeuBullets extends StatelessWidget {
  const NeuBullets(this.items, {super.key});

  final List<String> items;

  @override
  Widget build(BuildContext context) {
    final TextStyle style = context.neuText(
      14,
      color: context.neuMuted,
      height: 1.45,
    );
    return NeuInsetPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: Dimensions.eight,
        children: <Widget>[
          for (final String item in items)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                ExcludeSemantics(child: Text('•  ', style: style)),
                Expanded(child: Text(item, style: style)),
              ],
            ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------- Fields

/// A label (14px bold) over a field, 8 apart.
class NeuLabeled extends StatelessWidget {
  const NeuLabeled({super.key, required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: Dimensions.eight,
    children: <Widget>[
      Text(label, style: context.neuText(14, weight: FontWeight.w700)),
      child,
    ],
  );
}

/// The decoration of a board input: 1.5px field border, radius 18, no
/// counter (the field shows its own under the well).
InputDecoration neuFieldDecoration(
  BuildContext context, {
  String? hint,
  Widget? suffixIcon,
  bool error = false,
  EdgeInsetsGeometry? contentPadding,
}) {
  OutlineInputBorder border(Color color, double width) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(18),
    borderSide: BorderSide(color: color, width: width),
  );
  final Color edge = error ? context.neuDanger : context.neuFieldBorder;
  return InputDecoration(
    hintText: hint,
    hintStyle: context.neuText(
      17,
      weight: FontWeight.w500,
      color: context.neuMuted,
    ),
    filled: false,
    counterText: '',
    isDense: true,
    contentPadding:
        contentPadding ??
        const EdgeInsets.symmetric(
          horizontal: Dimensions.sixteen,
          vertical: 15,
        ),
    suffixIcon: suffixIcon,
    suffixIconColor: context.neuMuted,
    border: border(edge, 1.5),
    enabledBorder: border(edge, 1.5),
    disabledBorder: border(context.neuFieldBorder.withValues(alpha: 0.6), 1.5),
    focusedBorder: border(error ? context.neuDanger : context.neuFocus, 2),
    errorBorder: border(context.neuDanger, 1.5),
    focusedErrorBorder: border(context.neuDanger, 2),
  );
}

/// An inset input (board: radius 18, `ins(4, 8)`, 1.5px border, 52 tall,
/// 17px medium text), with a label above, and an error or a character
/// count under it.
class NeuTextField extends StatelessWidget {
  const NeuTextField({
    super.key,
    required this.controller,
    this.label,
    this.semanticLabel,
    this.hint,
    this.obscureText = false,
    this.keyboardType,
    this.textCapitalization = TextCapitalization.none,
    this.textInputAction,
    this.inputFormatters,
    this.maxLines = 1,
    this.minLines,
    this.maxLength,
    this.enabled = true,
    this.autofillHints,
    this.suffixIcon,
    this.errorText,
    this.onChanged,
    this.onSubmitted,
    this.validator,
  });

  final TextEditingController controller;
  final String? label;

  /// For a field without a visible label.
  final String? semanticLabel;
  final String? hint;
  final bool obscureText;
  final TextInputType? keyboardType;
  final TextCapitalization textCapitalization;
  final TextInputAction? textInputAction;
  final List<TextInputFormatter>? inputFormatters;
  final int? maxLines;
  final int? minLines;
  final int? maxLength;
  final bool enabled;
  final Iterable<String>? autofillHints;
  final Widget? suffixIcon;
  final String? errorText;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;

  /// Validated by an enclosing [Form]; its message shows under the well.
  final FormFieldValidator<String>? validator;

  @override
  Widget build(BuildContext context) {
    Widget field(String? error) => NeuWell(
      radius: 18,
      depth: 4,
      color: context.neuBg,
      child: Semantics(
        label: label == null ? semanticLabel : null,
        child: TextField(
          controller: controller,
          enabled: enabled,
          obscureText: obscureText,
          keyboardType: keyboardType,
          textCapitalization: textCapitalization,
          textInputAction: textInputAction,
          inputFormatters: inputFormatters,
          maxLines: obscureText ? 1 : maxLines,
          minLines: minLines,
          maxLength: maxLength,
          maxLengthEnforcement: maxLength == null
              ? null
              : MaxLengthEnforcement.enforced,
          autofillHints: autofillHints,
          onChanged: onChanged,
          onSubmitted: onSubmitted,
          style: context.neuText(17, weight: FontWeight.w500, height: 1.3),
          decoration: neuFieldDecoration(
            context,
            hint: hint,
            suffixIcon: suffixIcon,
            error: error != null,
          ),
        ),
      ),
    );

    Widget column(String? error) {
      final Widget body = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        spacing: Dimensions.six,
        children: <Widget>[
          field(error),
          if (error != null)
            Semantics(
              liveRegion: true,
              child: Text(
                error,
                style: context.neuText(13, color: context.neuDanger),
              ),
            )
          else if (maxLength != null)
            ValueListenableBuilder<TextEditingValue>(
              valueListenable: controller,
              builder: (_, TextEditingValue value, _) => Text(
                '${value.text.characters.length}/$maxLength',
                textAlign: TextAlign.end,
                style: context.neuText(12, color: context.neuMuted),
              ),
            ),
        ],
      );
      return label == null ? body : NeuLabeled(label: label!, child: body);
    }

    if (validator == null) return column(errorText);
    return FormField<String>(
      validator: (_) => validator!(controller.text),
      builder: (FormFieldState<String> state) =>
          column(errorText ?? state.errorText),
    );
  }
}

/// A dropdown in a board inset field.
class NeuDropdown<T> extends StatelessWidget {
  const NeuDropdown({
    super.key,
    required this.label,
    required this.value,
    required this.items,
    required this.onChanged,
  });

  final String label;
  final T? value;
  final List<DropdownMenuItem<T>> items;
  final ValueChanged<T?>? onChanged;

  @override
  Widget build(BuildContext context) => NeuLabeled(
    label: label,
    child: NeuWell(
      radius: 18,
      depth: 4,
      color: context.neuBg,
      child: DropdownButtonFormField<T>(
        initialValue: value,
        isExpanded: true,
        dropdownColor: context.neuBg,
        borderRadius: BorderRadius.circular(18),
        style: context.neuText(17, weight: FontWeight.w500),
        iconEnabledColor: context.neuFg,
        decoration: neuFieldDecoration(
          context,
          contentPadding: const EdgeInsets.fromLTRB(
            Dimensions.sixteen,
            Dimensions.twelve,
            Dimensions.twelve,
            Dimensions.twelve,
          ),
        ),
        items: items,
        onChanged: onChanged,
      ),
    ),
  );
}

// ---------------------------------------------------------------- Sheets

/// The content of a Neumorphic sheet (board: padding 12 20 24, the inset
/// handle, 16 between everything). Keeps clear of the keyboard and the
/// navigation bar, and scrolls.
class NeuSheetContent extends StatelessWidget {
  const NeuSheetContent({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final MediaQueryData media = MediaQuery.of(context);
    final double bottomInset =
        media.viewInsets.bottom > media.viewPadding.bottom
        ? media.viewInsets.bottom
        : media.viewPadding.bottom;
    return DefaultTextStyle.merge(
      style: TextStyle(color: context.neuFg),
      child: Padding(
        padding: EdgeInsets.only(bottom: bottomInset),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            Dimensions.twenty,
            Dimensions.twelve,
            Dimensions.twenty,
            Dimensions.twentyFour,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: Dimensions.sixteen,
            children: <Widget>[const AppBottomSheetHandle(), ...children],
          ),
        ),
      ),
    );
  }
}

/// A sheet's title (22px bold) with a raised Close pill (board sheets).
class NeuSheetHeader extends StatelessWidget {
  const NeuSheetHeader({
    super.key,
    required this.title,
    this.onClose,
    this.busy = false,
  });

  final String title;

  /// Closes the sheet; pops it by default.
  final VoidCallback? onClose;

  /// Disables Close while something is being saved.
  final bool busy;

  @override
  Widget build(BuildContext context) => Row(
    children: <Widget>[
      Expanded(
        child: Semantics(
          header: true,
          child: Text(
            title,
            style: context.neuText(22, weight: FontWeight.w700),
          ),
        ),
      ),
      const SizedBox(width: Dimensions.twelve),
      NeuSmallPill(
        label: 'Close',
        horizontalPadding: Dimensions.sixteen,
        onPressed: busy
            ? null
            : onClose ?? () => Navigator.of(context).maybePop(),
      ),
    ],
  );
}

/// An action in [showNeuChoiceSheet].
class NeuSheetAction<T> {
  const NeuSheetAction(
    this.label,
    this.value, {
    this.primary = false,
    this.danger = false,
    this.bold,
  });

  final String label;
  final T value;
  final bool primary;
  final bool danger;
  final bool? bold;
}

/// A question as a Neumorphic sheet (board confirmations): title with
/// Close, body, an optional inset bullet list, and the actions as raised
/// pills, first one focused. Closing without choosing returns null.
Future<T?> showNeuChoiceSheet<T>(
  BuildContext context, {
  required String title,
  String? body,
  List<String>? bullets,
  required List<NeuSheetAction<T>> actions,
}) => AppBottomSheet.show<T>(
  context: context,
  builder: (BuildContext sheet) => NeuSheetContent(
    children: <Widget>[
      NeuSheetHeader(title: title),
      if (body != null) NeuBody(body),
      if (bullets != null && bullets.isNotEmpty) NeuBullets(bullets),
      for (final NeuSheetAction<T> action in actions)
        NeuActionButton(
          label: action.label,
          primary: action.primary,
          danger: action.danger,
          bold: action.bold,
          onPressed: () => Navigator.of(sheet).pop(action.value),
        ),
    ],
  ),
);

// -------------------------------------------------------------- Screens

/// The header of a screen opened from Profile: a round raised Back button
/// and the 24px title (board `NeuAccount` back row, Profile `h1`).
class NeuBackHeader extends StatelessWidget {
  const NeuBackHeader({
    super.key,
    required this.title,
    required this.onBack,
    this.backLabel = 'Back',
    this.trailing,
  });

  final String title;
  final VoidCallback onBack;
  final String backLabel;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Row(
    children: <Widget>[
      NeuIconButton(
        icon: Icons.chevron_left,
        tooltip: backLabel,
        onPressed: onBack,
      ),
      const SizedBox(width: Dimensions.fourteen),
      Expanded(
        child: Semantics(
          header: true,
          child: Text(
            title,
            style: context.neuText(
              24,
              weight: FontWeight.w700,
              letterSpacing: -0.24,
            ),
          ),
        ),
      ),
      if (trailing != null) ...<Widget>[
        const SizedBox(width: Dimensions.twelve),
        trailing!,
      ],
    ],
  );
}
