import 'package:seizure_app/core/widgets/app_loader.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:seizure_app/core/constants/dimensions.dart';
import 'package:seizure_app/core/widgets/neu/neu.dart';
import 'package:seizure_app/core/widgets/neu_well.dart';

/// Pieces of the Neumorphic Circle board (`NeuCircle.dc.html`) that the
/// shared `neu.dart` kit does not have: board type sizes, the person rows,
/// inset panels, labelled inset fields and the confirm dialog. Used only
/// when `context.design.neumorphic` is true. Alert history and the invite
/// screens use them too, so they read in the same language.

/// Board text: an explicit size and weight in the app's font.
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

/// Board `inv` / `invFg`: an inverted disc (the watched person's avatar,
/// the "connected" tick).
Color neuInv(BuildContext context) => context.neuFg;
Color neuInvFg(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark
    ? const Color(0xFF232A35)
    : const Color(0xFFFFFFFF);

/// Board `field`: the outline of a text field.
Color neuFieldBorder(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark
    ? const Color(0xFF8A93A3)
    : const Color(0xFF7B8494);

/// The tab's title block: 24 bold title, 14 muted line under it.
class NeuPageTitle extends StatelessWidget {
  const NeuPageTitle({super.key, required this.title, this.subtitle});

  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: const BoxConstraints(minHeight: Dimensions.fortyEight),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.center,
      children: <Widget>[
        Semantics(
          header: true,
          child: Text(
            title,
            style: neuText(
              context,
              24,
              weight: FontWeight.w700,
              letterSpacing: -0.24,
            ),
          ),
        ),
        if (subtitle != null) ...<Widget>[
          const SizedBox(height: Dimensions.four),
          Text(
            subtitle!,
            style: neuText(context, 14, color: context.neuMuted, height: 1.45),
          ),
        ],
      ],
    ),
  );
}

/// A full-screen route's header: a round back button and the title.
class NeuBackHeader extends StatelessWidget {
  const NeuBackHeader({super.key, required this.title, this.onBack});

  final String title;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) => Row(
    children: <Widget>[
      NeuIconButton(
        icon: Icons.arrow_back,
        tooltip: 'Back',
        onPressed: onBack ?? () => Navigator.of(context).maybePop(),
      ),
      const SizedBox(width: Dimensions.sixteen),
      Expanded(child: NeuPageTitle(title: title)),
    ],
  );
}

/// "YOUR ALERTS GO TO": 12 bold, spaced capitals in the faint ink.
class NeuSectionLabel extends StatelessWidget {
  const NeuSectionLabel(this.text, {super.key, this.header = true});

  final String text;
  final bool header;

  @override
  Widget build(BuildContext context) => Semantics(
    header: header,
    child: Text(
      text.toUpperCase(),
      style: neuText(
        context,
        12,
        weight: FontWeight.w700,
        letterSpacing: 0.72,
        color: context.neuFaint,
      ),
    ),
  );
}

/// A sheet's title: 22 bold, announced as a heading.
class NeuSheetTitle extends StatelessWidget {
  const NeuSheetTitle(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: Text(text, style: neuText(context, 22, weight: FontWeight.w700)),
  );
}

/// An inset panel (board `insetSm`, radius 18): facts, the status of a
/// person, the switch in a sheet.
class NeuPanel extends StatelessWidget {
  const NeuPanel({
    super.key,
    required this.child,
    this.radius = Dimensions.eighteen,
    this.padding = const EdgeInsets.symmetric(
      horizontal: Dimensions.sixteen,
      vertical: Dimensions.twelve,
    ),
  });

  final Widget child;
  final double radius;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    child: NeuInset(radius: radius, padding: padding, child: child),
  );
}

/// A label over a value inside a [NeuPanel] ("MOBILE" / "+27 82 …").
class NeuFact extends StatelessWidget {
  const NeuFact({
    super.key,
    required this.label,
    required this.value,
    this.valueSize = 16,
    this.tabular = false,
  });

  final String label;
  final String value;
  final double valueSize;
  final bool tabular;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: <Widget>[
      NeuSectionLabel(label, header: false),
      const SizedBox(height: Dimensions.two),
      Text(
        value,
        style: neuText(
          context,
          valueSize,
          weight: FontWeight.w700,
          tabular: tabular,
        ),
      ),
    ],
  );
}

/// How a status dot is drawn. The word next to it always carries the
/// meaning; the dot never does on its own.
enum NeuMark { ok, hollow, sos, ink }

/// A 10 dp dot and a short bold status ("● Ready", "○ Invited").
class NeuStatusMark extends StatelessWidget {
  const NeuStatusMark({
    super.key,
    required this.label,
    required this.mark,
    this.muted = false,
  });

  final String label;
  final NeuMark mark;

  /// Board: a person who has not joined has a muted status.
  final bool muted;

  @override
  Widget build(BuildContext context) {
    final Color? fill = switch (mark) {
      NeuMark.ok => context.neuOk,
      NeuMark.sos => context.neuSos,
      NeuMark.ink => context.neuFg,
      NeuMark.hollow => null,
    };
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Container(
          width: Dimensions.ten,
          height: Dimensions.ten,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: fill,
            border: fill == null
                ? Border.all(color: context.neuFaint, width: Dimensions.two)
                : null,
            boxShadow: fill == null || mark == NeuMark.ink
                ? null
                : <BoxShadow>[BoxShadow(color: fill, blurRadius: 8)],
          ),
        ),
        const SizedBox(width: Dimensions.six),
        Flexible(
          child: Text(
            label,
            style: neuText(
              context,
              13,
              weight: FontWeight.w700,
              color: muted ? context.neuMuted : context.neuFg,
            ),
          ),
        ),
      ],
    );
  }
}

/// A row you can press. As a tile (up to four in a card) it is raised
/// (`sh(5, 10)`, radius 16); in a longer list it is flat with a soft line
/// under it. Either way it sinks while pressed.
class NeuRowButton extends StatefulWidget {
  const NeuRowButton({
    super.key,
    required this.child,
    required this.onTap,
    required this.semanticsLabel,
    this.tile = true,
    this.separator = false,
    this.minHeight = 68,
  });

  final Widget child;
  final VoidCallback onTap;
  final String semanticsLabel;
  final bool tile;
  final bool separator;
  final double minHeight;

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
    final EdgeInsets padding = widget.tile
        ? const EdgeInsets.symmetric(
            horizontal: Dimensions.fourteen,
            vertical: Dimensions.ten,
          )
        : const EdgeInsets.symmetric(
            horizontal: Dimensions.four,
            vertical: Dimensions.ten,
          );
    final Widget content = ConstrainedBox(
      constraints: BoxConstraints(minHeight: widget.minHeight),
      child: Padding(
        padding: padding,
        child: Align(alignment: Alignment.centerLeft, child: widget.child),
      ),
    );
    final Widget surface = _down
        ? NeuWell(radius: Dimensions.sixteen, depth: 4, child: content)
        : AnimatedContainer(
            duration: MediaQuery.disableAnimationsOf(context)
                ? Duration.zero
                : const Duration(milliseconds: 140),
            curve: Curves.easeInOut,
            decoration: BoxDecoration(
              color: widget.tile ? context.neuBg : null,
              borderRadius: BorderRadius.circular(
                widget.tile ? Dimensions.sixteen : 0,
              ),
              boxShadow: widget.tile ? context.neuRaise(5, 10) : null,
              border: widget.separator
                  ? Border(bottom: BorderSide(color: context.neuTrack))
                  : null,
            ),
            child: content,
          );
    return Semantics(
      button: true,
      label: widget.semanticsLabel,
      excludeSemantics: true,
      onTap: widget.onTap,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => _set(true),
        onTapCancel: () => _set(false),
        onTapUp: (_) => _set(false),
        onTap: () {
          HapticFeedback.selectionClick();
          widget.onTap();
        },
        child: surface,
      ),
    );
  }
}

/// Individual raised rows for short lists; one surface with flat, separated
/// rows for longer lists. Each person has only one surrounding surface.
class NeuRowList extends StatelessWidget {
  const NeuRowList({super.key, required this.count, required this.builder});

  final int count;

  /// Builds row [index]; [tile] and [separator] say how to draw it.
  final Widget Function(int index, bool tile, bool separator) builder;

  @override
  Widget build(BuildContext context) {
    final bool tiles = count <= 4;
    final rows = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: tiles ? Dimensions.twelve : 0,
      children: <Widget>[
        for (int i = 0; i < count; i++)
          builder(i, tiles, !tiles && i < count - 1),
      ],
    );
    if (tiles) return rows;
    return NeuCard(
      padding: const EdgeInsets.symmetric(
        horizontal: Dimensions.sixteen,
        vertical: Dimensions.four,
      ),
      child: rows,
    );
  }
}

/// Initials in a 44 disc: inset for people who get your alerts, inverted
/// for people you look out for.
class NeuAvatar extends StatelessWidget {
  const NeuAvatar({super.key, required this.initials, this.inverted = false});

  final String initials;
  final bool inverted;

  @override
  Widget build(BuildContext context) {
    final Widget text = Text(
      initials,
      textScaler: TextScaler.noScaling,
      style: neuText(
        context,
        14,
        weight: FontWeight.w700,
        color: inverted ? neuInvFg(context) : context.neuFg,
      ),
    );
    return ExcludeSemantics(
      child: SizedBox.square(
        dimension: 44,
        child: inverted
            ? DecoratedBox(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: neuInv(context),
                ),
                child: Center(child: text),
              )
            : NeuInset(circle: true, child: Center(child: text)),
      ),
    );
  }
}

/// Avatar, name over one line, and a status at the end. At large text the
/// status moves under the name.
class NeuPersonRowContent extends StatelessWidget {
  const NeuPersonRowContent({
    super.key,
    required this.avatar,
    required this.name,
    required this.sub,
    required this.status,
  });

  final Widget avatar;
  final String name;
  final String sub;
  final Widget status;

  @override
  Widget build(BuildContext context) {
    final bool stacked = MediaQuery.textScalerOf(context).scale(1) > 1.4;
    return Row(
      children: <Widget>[
        avatar,
        const SizedBox(width: Dimensions.twelve),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(name, style: neuText(context, 16, weight: FontWeight.w700)),
              const SizedBox(height: Dimensions.two),
              Text(sub, style: neuText(context, 13, color: context.neuMuted)),
              if (stacked) ...<Widget>[
                const SizedBox(height: Dimensions.six),
                status,
              ],
            ],
          ),
        ),
        if (!stacked) ...<Widget>[
          const SizedBox(width: Dimensions.twelve),
          status,
        ],
      ],
    );
  }
}

/// A raised pill button with board type: [size] and [weight] set how
/// strong it reads (Done 17/700, secondary 15/600).
class NeuActionPill extends StatelessWidget {
  const NeuActionPill({
    super.key,
    required this.label,
    required this.onPressed,
    this.size = 16,
    this.weight = FontWeight.w700,
    this.minHeight = 52,
    this.color,
    this.icon,
    this.heavyHaptic = false,
    this.busy = false,
    this.primary,
  });

  final String label;
  final VoidCallback? onPressed;
  final double size;
  final FontWeight weight;
  final double minHeight;
  final Color? color;
  final IconData? icon;
  final bool heavyHaptic;

  /// Shows a small spinner in place of the label, and is not pressable.
  final bool busy;
  final bool? primary;

  @override
  Widget build(BuildContext context) {
    final bool enabled = onPressed != null && !busy;
    final bool raised = primary != false;
    final Color ink = !enabled
        ? context.neuFaint
        : (color ?? (raised ? context.neuFg : context.neuMuted));
    return NeuPressable(
      radius: Dimensions.circular,
      offset: raised ? 4 : 0,
      blur: raised ? 8 : 0,
      minHeight: minHeight,
      heavyHaptic: heavyHaptic,
      semanticLabel: busy ? label : null,
      padding: const EdgeInsets.symmetric(
        horizontal: Dimensions.twenty,
        vertical: Dimensions.eight,
      ),
      onTap: enabled ? onPressed : null,
      child: Center(
        child: busy
            ? SizedBox.square(
                dimension: Dimensions.twenty,
                child: AppLoader(strokeWidth: 2, color: ink),
              )
            : Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  if (icon != null) ...<Widget>[
                    Icon(icon, size: 20, color: ink),
                    const SizedBox(width: Dimensions.ten),
                  ],
                  Flexible(
                    child: Text(
                      label,
                      textAlign: TextAlign.center,
                      style: neuText(context, size, weight: weight, color: ink),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

/// A two-line pill (board SOS question): a title and a muted line under it.
class NeuTwoLinePill extends StatelessWidget {
  const NeuTwoLinePill({
    super.key,
    required this.title,
    required this.detail,
    required this.onPressed,
    this.strong = false,
  });

  final String title;
  final String detail;
  final VoidCallback onPressed;
  final bool strong;

  @override
  Widget build(BuildContext context) => NeuPressable(
    radius: Dimensions.circular,
    offset: strong ? 4 : 0,
    blur: strong ? 8 : 0,
    minHeight: 60,
    padding: const EdgeInsets.symmetric(
      horizontal: Dimensions.sixteen,
      vertical: Dimensions.eight,
    ),
    onTap: onPressed,
    child: Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(
            title,
            textAlign: TextAlign.center,
            style: neuText(
              context,
              strong ? 17 : 16,
              color: strong ? context.neuFg : context.neuMuted,
              weight: strong ? FontWeight.w700 : FontWeight.w600,
            ),
          ),
          const SizedBox(height: Dimensions.two),
          Text(
            detail,
            textAlign: TextAlign.center,
            style: neuText(
              context,
              12,
              weight: FontWeight.w600,
              color: context.neuMuted,
            ),
          ),
        ],
      ),
    ),
  );
}

/// A quiet text action (board "Not now"): no surface, muted, 48 high.
class NeuQuietAction extends StatelessWidget {
  const NeuQuietAction({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.color,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final Color ink = onPressed == null
        ? context.neuFaint
        : color ?? context.neuMuted;
    return Semantics(
      button: true,
      enabled: onPressed != null,
      label: label,
      excludeSemantics: true,
      onTap: onPressed,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onPressed == null
            ? null
            : () {
                HapticFeedback.selectionClick();
                onPressed!();
              },
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: Dimensions.fortyEight),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              if (icon != null) ...<Widget>[
                Icon(icon, size: 18, color: ink),
                const SizedBox(width: Dimensions.eight),
              ],
              Flexible(
                child: Text(
                  label,
                  textAlign: TextAlign.center,
                  style: neuText(
                    context,
                    15,
                    weight: FontWeight.w600,
                    color: ink,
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

/// A raised card for an empty or failed list: a bold line, a muted line
/// and an optional way forward.
class NeuMessageCard extends StatelessWidget {
  const NeuMessageCard({
    super.key,
    required this.title,
    required this.detail,
    this.action,
  });

  final String title;
  final String? detail;
  final Widget? action;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    child: NeuCard(
      padding: const EdgeInsets.symmetric(
        horizontal: Dimensions.sixteen,
        vertical: Dimensions.twentyFour,
      ),
      child: Column(
        children: <Widget>[
          Text(
            title,
            textAlign: TextAlign.center,
            style: neuText(context, 16, weight: FontWeight.w700),
          ),
          if (detail != null) ...<Widget>[
            const SizedBox(height: Dimensions.eight),
            Text(
              detail!,
              textAlign: TextAlign.center,
              style: neuText(
                context,
                14,
                color: context.neuMuted,
                height: 1.45,
              ),
            ),
          ],
          if (action != null) ...<Widget>[
            const SizedBox(height: Dimensions.sixteen),
            SizedBox(width: double.infinity, child: action),
          ],
        ],
      ),
    ),
  );
}

/// A spinner in the page ink, for loading lists.
class NeuLoading extends StatelessWidget {
  const NeuLoading({super.key});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(Dimensions.twentyFour),
    child: Center(child: AppLoader()),
  );
}

/// A labelled inset text field (board: 14 bold label over a 52 high well
/// with a 1.5 outline, radius 18). [code] makes the large centred code
/// field (64 high, 28 bold, spaced). Validates with the surrounding [Form].
class NeuTextField extends StatefulWidget {
  const NeuTextField({
    super.key,
    required this.controller,
    required this.label,
    this.hintText,
    this.keyboardType,
    this.inputFormatters,
    this.maxLength,
    this.textCapitalization = TextCapitalization.none,
    this.textInputAction,
    this.validator,
    this.onChanged,
    this.autofillHints,
    this.code = false,
    this.errorText,
  });

  final TextEditingController controller;
  final String label;
  final String? hintText;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? inputFormatters;
  final int? maxLength;
  final TextCapitalization textCapitalization;
  final TextInputAction? textInputAction;
  final String? Function(String?)? validator;
  final ValueChanged<String>? onChanged;
  final Iterable<String>? autofillHints;
  final bool code;

  /// An error from outside the form (a code that did not work).
  final String? errorText;

  @override
  State<NeuTextField> createState() => _NeuTextFieldState();
}

class _NeuTextFieldState extends State<NeuTextField> {
  final FocusNode _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    _focus.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FormField<String>(
    initialValue: widget.controller.text,
    validator: widget.validator == null
        ? null
        : (_) => widget.validator!(widget.controller.text),
    builder: (FormFieldState<String> field) {
      final String? error = field.errorText ?? widget.errorText;
      final Color outline = error != null
          ? context.neuDanger
          : _focus.hasFocus
          ? context.neuFg
          : neuFieldBorder(context);
      final TextStyle style = widget.code
          ? neuText(
              context,
              28,
              weight: FontWeight.w700,
              letterSpacing: 3.9,
              tabular: true,
            )
          : neuText(context, 17, weight: FontWeight.w500);
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(
            widget.label,
            style: neuText(context, 14, weight: FontWeight.w700),
          ),
          const SizedBox(height: Dimensions.eight),
          DecoratedBox(
            position: DecorationPosition.foreground,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(Dimensions.eighteen),
              border: Border.all(
                color: error != null || _focus.hasFocus
                    ? outline
                    : Colors.transparent,
                width: 1.5,
              ),
            ),
            child: NeuWell(
              radius: Dimensions.eighteen,
              depth: 4,
              color: context.neuBg,
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: widget.code ? 64 : 52),
                child: Center(
                  child: TextField(
                    controller: widget.controller,
                    focusNode: _focus,
                    keyboardType: widget.keyboardType,
                    inputFormatters: widget.inputFormatters,
                    maxLength: widget.maxLength,
                    maxLengthEnforcement: MaxLengthEnforcement.enforced,
                    textCapitalization: widget.textCapitalization,
                    textInputAction: widget.textInputAction,
                    autofillHints: widget.autofillHints,
                    textAlign: widget.code ? TextAlign.center : TextAlign.start,
                    style: style,
                    cursorColor: context.neuFg,
                    onChanged: (String v) {
                      field.didChange(v);
                      widget.onChanged?.call(v);
                    },
                    decoration: InputDecoration(
                      hintText: widget.hintText,
                      hintStyle: style.copyWith(
                        color: context.neuFg.withValues(alpha: 0.75),
                      ),
                      counterText: '',
                      filled: false,
                      isDense: true,
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      errorBorder: InputBorder.none,
                      focusedErrorBorder: InputBorder.none,
                      disabledBorder: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: Dimensions.sixteen,
                        vertical: Dimensions.fourteen,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          if (error != null) ...<Widget>[
            const SizedBox(height: Dimensions.six),
            Semantics(
              liveRegion: true,
              child: Text(
                error,
                style: neuText(
                  context,
                  13,
                  weight: FontWeight.w600,
                  color: context.neuDanger,
                ),
              ),
            ),
          ],
        ],
      );
    },
  );
}

/// A labelled switch row (title, muted line, switch).
class NeuSwitchRow extends StatelessWidget {
  const NeuSwitchRow({
    super.key,
    required this.title,
    required this.value,
    required this.onChanged,
    this.subtitle,
    this.loading = false,
  });

  final String title;
  final String? subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;
  final bool loading;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Row(
      children: <Widget>[
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(title, style: neuText(context, 16, weight: FontWeight.w700)),
              if (subtitle != null) ...<Widget>[
                const SizedBox(height: Dimensions.two),
                Text(
                  subtitle!,
                  style: neuText(context, 13, color: context.neuMuted),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(width: Dimensions.twelve),
        if (loading)
          SizedBox(
            width: 60,
            height: Dimensions.fortyEight,
            child: Center(
              child: SizedBox.square(
                dimension: Dimensions.twenty,
                child: AppLoader(strokeWidth: 2, color: context.neuFg),
              ),
            ),
          )
        else
          NeuSwitch(value: value, onChanged: onChanged, semanticLabel: title),
      ],
    ),
  );
}

/// The board's confirm dialog: a raised card (radius 32), a 22 bold title,
/// a muted line, the safe choice first and the destructive one in the
/// danger ink. Resolves true when [confirmLabel] is chosen.
Future<bool> showNeuConfirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  required String cancelLabel,
  required String confirmLabel,
  bool destructive = true,
}) async =>
    await showDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => NeuConfirmDialog(
        title: title,
        message: message,
        cancelLabel: cancelLabel,
        confirmLabel: confirmLabel,
        destructive: destructive,
      ),
    ) ??
    false;

class NeuConfirmDialog extends StatelessWidget {
  const NeuConfirmDialog({
    super.key,
    required this.title,
    required this.message,
    required this.cancelLabel,
    required this.confirmLabel,
    this.destructive = true,
  });

  final String title;
  final String message;
  final String cancelLabel;
  final String confirmLabel;
  final bool destructive;

  @override
  Widget build(BuildContext context) => Dialog(
    backgroundColor: Colors.transparent,
    elevation: 0,
    insetPadding: const EdgeInsets.all(Dimensions.twenty),
    child: Container(
      padding: const EdgeInsets.fromLTRB(
        Dimensions.twenty,
        Dimensions.twentyFour,
        Dimensions.twenty,
        Dimensions.twenty,
      ),
      decoration: BoxDecoration(
        color: context.neuBg,
        borderRadius: BorderRadius.circular(Dimensions.thirtyTwo),
        boxShadow: context.neuDialogShadows,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            NeuSheetTitle(title),
            const SizedBox(height: Dimensions.fourteen),
            Text(
              message,
              style: neuText(
                context,
                15,
                color: context.neuMuted,
                height: 1.45,
              ),
            ),
            const SizedBox(height: Dimensions.eighteen),
            NeuActionPill(
              label: cancelLabel,
              primary: destructive,
              minHeight: 56,
              onPressed: () => Navigator.of(context).pop(false),
            ),
            const SizedBox(height: Dimensions.fourteen),
            NeuActionPill(
              label: confirmLabel,
              primary: !destructive,
              minHeight: 56,
              color: destructive ? context.neuDanger : null,
              onPressed: () => Navigator.of(context).pop(true),
            ),
          ],
        ),
      ),
    ),
  );
}
