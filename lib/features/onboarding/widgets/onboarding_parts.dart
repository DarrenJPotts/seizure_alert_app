import 'package:seizure_app/core/widgets/app_loader.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:seizure_app/core/constants/dimensions.dart';
import 'package:seizure_app/core/themes/app_palette.dart';

/// One onboarding screen: an optional header, scrolling content, and actions
/// held at the bottom when there is room (and scrolled to otherwise, so
/// nothing overflows at 200% text).
class OnboardingPage extends StatelessWidget {
  const OnboardingPage({
    super.key,
    this.header,
    required this.body,
    required this.footer,
  });

  final Widget? header;
  final List<Widget> body;
  final List<Widget> footer;

  @override
  Widget build(BuildContext context) => SafeArea(
    minimum: EdgeInsets.only(
      bottom: MediaQuery.paddingOf(context).bottom + Dimensions.twentyFour,
    ),
    child: CustomScrollView(
      slivers: <Widget>[
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(
            Dimensions.twentyFour,
            Dimensions.sixteen,
            Dimensions.twentyFour,
            0,
          ),
          sliver: SliverFillRemaining(
            hasScrollBody: false,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                if (header != null) ...<Widget>[
                  header!,
                  const SizedBox(height: Dimensions.twentyFour),
                ],
                ...body,
                const Spacer(),
                const SizedBox(height: Dimensions.twentyFour),
                ...footer,
              ],
            ),
          ),
        ),
      ],
    ),
  );
}

class OnboardingTitle extends StatelessWidget {
  const OnboardingTitle({super.key, required this.title, this.subtitle});

  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: <Widget>[
      Semantics(
        header: true,
        child: Text(
          title,
          // titleLarge, not a headline style: those use the dot-matrix face,
          // which is for numbers and short labels, not sentences.
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w700,
            height: 1.2,
          ),
        ),
      ),
      if (subtitle != null) ...<Widget>[
        const SizedBox(height: Dimensions.eight),
        Text(
          subtitle!,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            color: context.secondaryInk,
            height: 1.45,
          ),
        ),
      ],
    ],
  );
}

/// Full-width primary action. Null [onPressed] shows it disabled.
class OnboardingPrimaryButton extends StatelessWidget {
  const OnboardingPrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.loading = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool loading;

  @override
  Widget build(BuildContext context) => ElevatedButton(
    onPressed: loading || onPressed == null
        ? null
        : () {
            HapticFeedback.selectionClick();
            onPressed!();
          },
    style: ElevatedButton.styleFrom(
      minimumSize: const Size.fromHeight(56),
      shape: const StadiumBorder(),
    ),
    child: loading
        ? Semantics(
            label: '$label in progress',
            child: SizedBox.square(
              dimension: Dimensions.twenty,
              child: AppLoader(
                strokeWidth: 2,
                color: Theme.of(context).colorScheme.onPrimary,
              ),
            ),
          )
        : Text(label, textAlign: TextAlign.center),
  );
}

/// "To continue: add your name." under a disabled button.
class OnboardingMissingHint extends StatelessWidget {
  const OnboardingMissingHint({super.key, required this.missing});

  final List<String> missing;

  @override
  Widget build(BuildContext context) {
    if (missing.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: Dimensions.eight),
      child: Semantics(
        liveRegion: true,
        child: Text(
          'To continue: ${_join(missing)}.',
          textAlign: TextAlign.center,
          style: Theme.of(
            context,
          ).textTheme.bodySmall?.copyWith(color: context.secondaryInk),
        ),
      ),
    );
  }

  static String _join(List<String> items) {
    if (items.length == 1) return items.first;
    return '${items.sublist(0, items.length - 1).join(', ')} and ${items.last}';
  }
}

/// A labelled text field. With [password], it has a show/hide button.
class OnboardingTextField extends StatefulWidget {
  const OnboardingTextField({
    super.key,
    required this.label,
    required this.controller,
    this.hint,
    this.helper,
    this.keyboardType,
    this.textInputAction,
    this.textCapitalization = TextCapitalization.none,
    this.autofillHints,
    this.inputFormatters,
    this.password = false,
    this.onSubmitted,
  });

  final String label;
  final TextEditingController controller;
  final String? hint;

  /// Live text under the field, announced as it changes.
  final String? helper;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final TextCapitalization textCapitalization;
  final Iterable<String>? autofillHints;
  final List<TextInputFormatter>? inputFormatters;
  final bool password;
  final ValueChanged<String>? onSubmitted;

  @override
  State<OnboardingTextField> createState() => _OnboardingTextFieldState();
}

class _OnboardingTextFieldState extends State<OnboardingTextField> {
  late bool _obscured = widget.password;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: <Widget>[
      TextField(
        controller: widget.controller,
        keyboardType: widget.keyboardType,
        textInputAction: widget.textInputAction,
        textCapitalization: widget.textCapitalization,
        autofillHints: widget.autofillHints,
        inputFormatters: widget.inputFormatters,
        obscureText: _obscured,
        autocorrect: !widget.password,
        enableSuggestions: !widget.password,
        onSubmitted: widget.onSubmitted,
        style: Theme.of(context).textTheme.bodyLarge,
        decoration: InputDecoration(
          // Always above the field, so it reads as a label and names the
          // field for screen readers.
          labelText: widget.label,
          floatingLabelBehavior: FloatingLabelBehavior.always,
          hintText: widget.hint,
          suffixIcon: widget.password
              ? IconButton(
                  tooltip: _obscured ? 'Show password' : 'Hide password',
                  isSelected: !_obscured,
                  icon: Icon(
                    _obscured
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                  ),
                  onPressed: () {
                    HapticFeedback.selectionClick();
                    setState(() => _obscured = !_obscured);
                  },
                )
              : null,
        ),
      ),
      if (widget.helper != null) ...<Widget>[
        const SizedBox(height: Dimensions.six),
        Semantics(
          liveRegion: true,
          child: Text(
            widget.helper!,
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(color: context.secondaryInk),
          ),
        ),
      ],
    ],
  );
}

/// The small outlined tag used in the intro and invite lists ("SOS", "LOG").
class OnboardingTag extends StatelessWidget {
  const OnboardingTag({super.key, required this.text, this.color});

  final String text;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final Color ink = color ?? context.ink;
    return ExcludeSemantics(
      child: Container(
        constraints: const BoxConstraints(
          minWidth: Dimensions.thirtySix,
          minHeight: Dimensions.thirtySix,
        ),
        padding: const EdgeInsets.symmetric(horizontal: Dimensions.six),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          border: Border.all(color: ink.withValues(alpha: 0.4)),
          borderRadius: BorderRadius.circular(Dimensions.twelve),
        ),
        child: Text(
          text,
          textScaler: MediaQuery.textScalerOf(
            context,
          ).clamp(maxScaleFactor: 1.4),
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
            color: ink,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.8,
          ),
        ),
      ),
    );
  }
}
