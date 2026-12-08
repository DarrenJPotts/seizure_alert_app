import 'package:seizure_app/core/widgets/app_loader.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:seizure_app/core/constants/dimensions.dart';
import 'package:seizure_app/core/widgets/neu/neu.dart';
import 'package:seizure_app/core/widgets/neu_well.dart';

/// Neumorphic parts of the onboarding and sign-in screens, taken from the
/// `NeuIntro`, `NeuName`, `NeuAccount`, `NeuSignIn` and `NeuInvite` boards.
/// Used only when `context.design.neumorphic` is true.

/// Board `field`: the 1.5px border of an empty text field.
Color neuFieldBorder(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark
    ? const Color(0xFF8A93A3)
    : const Color(0xFF7B8494);

/// A text style at a board size, in the theme's family.
TextStyle neuText(
  BuildContext context,
  double size, {
  FontWeight weight = FontWeight.w400,
  Color? color,
  double? height,
  double? letterSpacing,
  TextDecoration? decoration,
}) => (Theme.of(context).textTheme.bodyMedium ?? const TextStyle()).copyWith(
  fontSize: size,
  fontWeight: weight,
  color: color ?? context.neuFg,
  height: height,
  letterSpacing: letterSpacing,
  decoration: decoration,
  decorationColor: color ?? context.neuFg,
);

/// One neumorphic onboarding screen: content from the top with a fixed gap
/// between items, and the actions held at the bottom when there is room
/// (scrolled to otherwise, so nothing overflows at 200% text).
class NeuOnboardingPage extends StatelessWidget {
  const NeuOnboardingPage({
    super.key,
    required this.body,
    required this.footer,
    this.gap = Dimensions.twentyFour,
    this.top = Dimensions.eight,
    this.footerGap = Dimensions.twelve,
  });

  final List<Widget> body;
  final List<Widget> footer;

  /// Space between the items (board flex `gap`).
  final double gap;

  /// Space under the status bar (board top padding less the status bar).
  final double top;

  /// Space between the footer's items.
  final double footerGap;

  @override
  Widget build(BuildContext context) => SafeArea(
    // Add breathing room beyond the system bar instead of using the larger
    // of the two paddings, which can leave the final action against the bar.
    minimum: EdgeInsets.only(
      bottom: MediaQuery.paddingOf(context).bottom + Dimensions.twentyEight,
    ),
    child: CustomScrollView(
      slivers: <Widget>[
        SliverPadding(
          padding: EdgeInsets.fromLTRB(
            Dimensions.twentyFour,
            top,
            Dimensions.twentyFour,
            0,
          ),
          sliver: SliverFillRemaining(
            hasScrollBody: false,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                for (int i = 0; i < body.length; i++) ...<Widget>[
                  if (i > 0) SizedBox(height: gap),
                  body[i],
                ],
                const Spacer(),
                SizedBox(height: gap),
                for (int i = 0; i < footer.length; i++) ...<Widget>[
                  if (i > 0) SizedBox(height: footerGap),
                  footer[i],
                ],
              ],
            ),
          ),
        ),
      ],
    ),
  );
}

/// "SeizureAlert": medium then bold (board wordmark).
class NeuWordmark extends StatelessWidget {
  const NeuWordmark({super.key, this.size = 26});

  final double size;

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Seizure Alert',
    header: true,
    excludeSemantics: true,
    child: Text.rich(
      TextSpan(
        children: <InlineSpan>[
          TextSpan(
            text: 'Seizure',
            style: neuText(context, size, weight: FontWeight.w500),
          ),
          TextSpan(
            text: 'Alert',
            style: neuText(context, size, weight: FontWeight.w700),
          ),
        ],
      ),
      style: neuText(context, size, letterSpacing: -0.01 * size),
    ),
  );
}

/// The round raised back button (board: 48, `sh(6, 12)`, chevron).
class NeuBackButton extends StatelessWidget {
  const NeuBackButton({super.key, required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => NeuIconButton(
    icon: Icons.chevron_left_rounded,
    tooltip: 'Back',
    onPressed: onPressed,
  );
}

/// Back button (or [leading]), a two-segment bar and "1 / 2".
class NeuOnboardingProgress extends StatelessWidget {
  const NeuOnboardingProgress({
    super.key,
    required this.step,
    required this.total,
    this.onBack,
    this.leading,
  });

  final int step;
  final int total;
  final VoidCallback? onBack;
  final Widget? leading;

  @override
  Widget build(BuildContext context) {
    final Widget? lead = onBack != null
        ? NeuBackButton(onPressed: onBack!)
        : leading;
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: Dimensions.fortyEight),
      child: Row(
        children: <Widget>[
          if (lead != null) ...<Widget>[
            lead,
            const SizedBox(width: Dimensions.fourteen),
          ],
          Expanded(
            child: Semantics(
              label: 'Setup progress',
              value: 'Step $step of $total',
              child: ExcludeSemantics(
                child: Row(
                  spacing: Dimensions.eight,
                  children: List<Widget>.generate(
                    total,
                    (int i) => Expanded(
                      child: SizedBox(
                        height: Dimensions.eight,
                        child: i < step
                            ? DecoratedBox(
                                decoration: BoxDecoration(
                                  color: context.neuFg,
                                  borderRadius: BorderRadius.circular(
                                    Dimensions.four,
                                  ),
                                ),
                              )
                            : const NeuWell(
                                radius: Dimensions.four,
                                depth: Dimensions.two,
                                child: SizedBox.expand(),
                              ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: Dimensions.fourteen),
          ExcludeSemantics(
            child: Text(
              '$step / $total',
              style:
                  neuText(
                    context,
                    13,
                    weight: FontWeight.w700,
                    color: context.neuMuted,
                    letterSpacing: 0.78,
                  ).copyWith(
                    fontFeatures: const <FontFeature>[
                      FontFeature.tabularFigures(),
                    ],
                  ),
            ),
          ),
        ],
      ),
    );
  }
}

/// A screen title and its muted line.
class NeuOnboardingTitle extends StatelessWidget {
  const NeuOnboardingTitle({
    super.key,
    required this.title,
    this.subtitle,
    this.size = 30,
    this.gap = Dimensions.eight,
    this.subtitleSize = 15,
    this.lineHeight = 1.15,
  });

  final String title;
  final String? subtitle;
  final double size;
  final double gap;
  final double subtitleSize;
  final double lineHeight;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: <Widget>[
      Semantics(
        header: true,
        child: Text(
          title,
          style: neuText(
            context,
            size,
            weight: FontWeight.w700,
            height: lineHeight,
            letterSpacing: -0.01 * size,
          ),
        ),
      ),
      if (subtitle != null) ...<Widget>[
        SizedBox(height: gap),
        Text(
          subtitle!,
          style: neuText(
            context,
            subtitleSize,
            color: context.neuMuted,
            height: 1.45,
          ),
        ),
      ],
    ],
  );
}

/// The big pill action (board: 60 high, 18px bold; secondary 52, 15px
/// semibold). Raised at rest, sunk while pressed; flat with faint text when
/// [onPressed] is null.
class NeuOnboardingButton extends StatelessWidget {
  const NeuOnboardingButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.loading = false,
    this.secondary = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool loading;
  final bool secondary;

  @override
  Widget build(BuildContext context) {
    final bool enabled = onPressed != null;
    return NeuPressable(
      radius: Dimensions.circular,
      minHeight: secondary ? 52 : 60,
      padding: const EdgeInsets.symmetric(
        horizontal: Dimensions.sixteen,
        vertical: Dimensions.eight,
      ),
      semanticLabel: loading ? '$label in progress' : null,
      onTap: loading ? () {} : onPressed,
      child: Center(
        child: loading
            ? SizedBox.square(
                dimension: Dimensions.twenty,
                child: AppLoader(strokeWidth: 2, color: context.neuFg),
              )
            : Text(
                label,
                textAlign: TextAlign.center,
                style: neuText(
                  context,
                  secondary ? 15 : 18,
                  weight: secondary ? FontWeight.w600 : FontWeight.w700,
                  color: enabled ? context.neuFg : context.neuFaint,
                ),
              ),
      ),
    );
  }
}

/// An underlined text action, at least 48 high (board "Read the full
/// privacy notice", "Forgot password?", "Not for you?").
class NeuTextLink extends StatelessWidget {
  const NeuTextLink({
    super.key,
    required this.label,
    required this.onPressed,
    this.size = 14,
    this.weight = FontWeight.w700,
    this.center = false,
  });

  final String label;
  final VoidCallback onPressed;
  final double size;
  final FontWeight weight;
  final bool center;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    child: InkResponse(
      onTap: () {
        HapticFeedback.selectionClick();
        onPressed();
      },
      highlightShape: BoxShape.rectangle,
      containedInkWell: true,
      // The boards show no ripple; keyboard focus still shows.
      splashFactory: NoSplash.splashFactory,
      highlightColor: Colors.transparent,
      borderRadius: BorderRadius.circular(Dimensions.eight),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: Dimensions.fortyEight),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: Dimensions.four),
          child: Align(
            alignment: center ? Alignment.center : Alignment.centerLeft,
            widthFactor: center ? null : 1,
            child: Text(
              label,
              textAlign: center ? TextAlign.center : TextAlign.start,
              style: neuText(
                context,
                size,
                weight: weight,
                decoration: TextDecoration.underline,
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

/// "To continue: add your name." under a disabled button.
class NeuMissingHint extends StatelessWidget {
  const NeuMissingHint({
    super.key,
    required this.missing,
    this.joiner = ' and ',
  });

  final List<String> missing;

  /// How the last item joins the rest.
  final String joiner;

  @override
  Widget build(BuildContext context) {
    if (missing.isEmpty) return const SizedBox.shrink();
    final String list = missing.length == 1
        ? missing.first
        : '${missing.sublist(0, missing.length - 1).join(', ')}$joiner'
              '${missing.last}';
    return Semantics(
      liveRegion: true,
      child: Text(
        'To continue: $list.',
        textAlign: TextAlign.center,
        style: neuText(context, 13, color: context.neuMuted, height: 1.4),
      ),
    );
  }
}

/// A labelled inset text field with the board's 1.5px border; with
/// [password], a show/hide button inside it.
class NeuTextField extends StatefulWidget {
  const NeuTextField({
    super.key,
    required this.label,
    required this.controller,
    this.hint,
    this.helper,
    this.helperStrong = false,
    this.keyboardType,
    this.textInputAction,
    this.textCapitalization = TextCapitalization.none,
    this.autofillHints,
    this.inputFormatters,
    this.password = false,
    this.onSubmitted,
    this.fontSize = 19.2,
    this.fontWeight = FontWeight.w500,
    this.inkWhenFilled = false,
    this.labelTrailing,
  });

  final String label;
  final TextEditingController controller;
  final String? hint;

  /// Live text under the field, announced as it changes.
  final String? helper;

  /// Shows [helper] in bold ink (a met requirement) instead of muted.
  final bool helperStrong;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final TextCapitalization textCapitalization;
  final Iterable<String>? autofillHints;
  final List<TextInputFormatter>? inputFormatters;
  final bool password;
  final ValueChanged<String>? onSubmitted;
  final double fontSize;
  final FontWeight fontWeight;

  /// The border turns to ink once the field has text (board name fields).
  final bool inkWhenFilled;

  /// Beside the label, right-aligned ("Forgot password?").
  final Widget? labelTrailing;

  @override
  State<NeuTextField> createState() => _NeuTextFieldState();
}

class _NeuTextFieldState extends State<NeuTextField> {
  late bool _obscured = widget.password;
  final FocusNode _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    _focus.addListener(_refresh);
    widget.controller.addListener(_refresh);
  }

  @override
  void didUpdateWidget(NeuTextField old) {
    super.didUpdateWidget(old);
    if (old.controller != widget.controller) {
      old.controller.removeListener(_refresh);
      widget.controller.addListener(_refresh);
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_refresh);
    _focus.dispose();
    super.dispose();
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final bool filled = widget.controller.text.trim().isNotEmpty;
    final Color border = _focus.hasFocus || (widget.inkWhenFilled && filled)
        ? context.neuFg
        : neuFieldBorder(context);
    final TextStyle input = neuText(
      context,
      widget.fontSize,
      weight: widget.fontWeight,
    );
    final Widget label = Text(
      widget.label,
      style: neuText(context, 14, weight: FontWeight.w700),
    );
    final Widget field = Container(
      foregroundDecoration: BoxDecoration(
        border: Border.all(
          color: _focus.hasFocus ? border : Colors.transparent,
          width: 1.5,
        ),
        borderRadius: BorderRadius.circular(Dimensions.eighteen),
      ),
      child: NeuWell(
        radius: Dimensions.eighteen,
        depth: Dimensions.four,
        child: TextField(
          controller: widget.controller,
          focusNode: _focus,
          keyboardType: widget.keyboardType,
          textInputAction: widget.textInputAction,
          textCapitalization: widget.textCapitalization,
          autofillHints: widget.autofillHints,
          inputFormatters: widget.inputFormatters,
          obscureText: _obscured,
          autocorrect: !widget.password,
          enableSuggestions: !widget.password,
          onSubmitted: widget.onSubmitted,
          style: input,
          cursorColor: context.neuFg,
          textAlignVertical: TextAlignVertical.center,
          decoration: InputDecoration(
            hintText: widget.hint,
            hintStyle: input.copyWith(
              color: context.neuFg.withValues(alpha: 0.75),
            ),
            constraints: const BoxConstraints(minHeight: 56),
            isDense: true,
            filled: false,
            border: InputBorder.none,
            enabledBorder: InputBorder.none,
            focusedBorder: InputBorder.none,
            disabledBorder: InputBorder.none,
            errorBorder: InputBorder.none,
            focusedErrorBorder: InputBorder.none,
            contentPadding: EdgeInsets.fromLTRB(
              Dimensions.sixteen,
              Dimensions.twelve,
              widget.password ? Dimensions.four : Dimensions.sixteen,
              Dimensions.twelve,
            ),
            suffixIconConstraints: const BoxConstraints(
              minWidth: 52,
              minHeight: Dimensions.fortyEight,
            ),
            suffixIcon: widget.password
                ? Padding(
                    padding: const EdgeInsets.only(right: Dimensions.four),
                    child: IconButton(
                      tooltip: _obscured ? 'Show password' : 'Hide password',
                      isSelected: !_obscured,
                      color: context.neuFg,
                      iconSize: Dimensions.twentyTwo,
                      icon: Icon(
                        _obscured
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                      ),
                      onPressed: () {
                        HapticFeedback.selectionClick();
                        setState(() => _obscured = !_obscured);
                      },
                    ),
                  )
                : null,
          ),
        ),
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (widget.labelTrailing == null)
          ExcludeSemantics(child: label)
        else
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: Dimensions.twelve,
            children: <Widget>[
              ExcludeSemantics(child: label),
              widget.labelTrailing!,
            ],
          ),
        SizedBox(
          height: widget.labelTrailing == null
              ? Dimensions.eight
              : Dimensions.six,
        ),
        // The visible label also names the field for a screen reader.
        MergeSemantics(
          child: Semantics(label: widget.label, child: field),
        ),
        if (widget.helper != null) ...<Widget>[
          const SizedBox(height: Dimensions.eight),
          Semantics(
            liveRegion: true,
            child: Text.rich(
              TextSpan(
                children: <InlineSpan>[
                  // A drawn tick: the face has no check-mark glyph.
                  if (widget.helperStrong)
                    WidgetSpan(
                      alignment: PlaceholderAlignment.middle,
                      child: Padding(
                        padding: const EdgeInsets.only(right: Dimensions.four),
                        child: Icon(
                          Icons.check_rounded,
                          size: Dimensions.fourteen,
                          color: context.neuFg,
                        ),
                      ),
                    ),
                  TextSpan(text: widget.helper),
                ],
              ),
              style: neuText(
                context,
                13,
                weight: widget.helperStrong ? FontWeight.w700 : FontWeight.w500,
                color: widget.helperStrong ? context.neuFg : context.neuMuted,
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// The consent tick box: an inset 28 square with an ink tick.
class NeuConsentTick extends StatelessWidget {
  const NeuConsentTick({super.key, required this.value});

  final bool value;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: Dimensions.twentyEight,
    child: NeuWell(
      radius: Dimensions.eight,
      depth: Dimensions.four,
      child: Center(
        child: AnimatedOpacity(
          opacity: value ? 1 : 0,
          duration: MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : const Duration(milliseconds: 160),
          child: Icon(
            Icons.check_rounded,
            size: Dimensions.twenty,
            color: context.neuFg,
          ),
        ),
      ),
    ),
  );
}
