import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:seizure_app/core/themes/app_design.dart';
import 'package:seizure_app/core/widgets/neu_well.dart';

/// One editable value for paste, autofill, deletion and accessibility, drawn
/// as six slots. The decorative slots never take focus away from the input.
class InviteOtpField extends StatefulWidget {
  const InviteOtpField({
    super.key,
    required this.controller,
    this.errorText,
    this.onChanged,
  });
  final TextEditingController controller;
  final String? errorText;
  final ValueChanged<String>? onChanged;

  @override
  State<InviteOtpField> createState() => _InviteOtpFieldState();
}

class _InviteOtpFieldState extends State<InviteOtpField> {
  final _focus = FocusNode();

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Invite code', style: theme.textTheme.labelLarge),
        const SizedBox(height: 10),
        Stack(
          children: [
            SizedBox(
              height: 64,
              child: TextField(
                controller: widget.controller,
                focusNode: _focus,
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.done,
                autofillHints: const [AutofillHints.oneTimeCode],
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(6),
                ],
                style: const TextStyle(color: Colors.transparent),
                cursorColor: Colors.transparent,
                showCursor: false,
                decoration: const InputDecoration(
                  labelText: '6-digit invite code',
                  labelStyle: TextStyle(color: Colors.transparent),
                  floatingLabelBehavior: FloatingLabelBehavior.never,
                  filled: false,
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                ),
                onChanged: widget.onChanged,
              ),
            ),
            Positioned.fill(
              child: IgnorePointer(
                child: ExcludeSemantics(
                  child: ListenableBuilder(
                    listenable: Listenable.merge([widget.controller, _focus]),
                    builder: (context, _) => Row(
                      children: List.generate(6, (index) {
                        final text = widget.controller.text;
                        final active =
                            _focus.hasFocus &&
                            index == (text.length < 6 ? text.length : 5);
                        final digit = Center(
                          child: Text(
                            index < text.length ? text[index] : '',
                            textScaler: MediaQuery.textScalerOf(
                              context,
                            ).clamp(maxScaleFactor: 1.5),
                            style: theme.textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        );
                        return Expanded(
                          child: Padding(
                            padding: EdgeInsetsDirectional.only(
                              end: index == 5 ? 0 : 8,
                            ),
                            child: Container(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(12),
                                border: active
                                    ? Border.all(
                                        color: theme.colorScheme.onSurface,
                                        width: 1.5,
                                      )
                                    : null,
                              ),
                              child: context.design.neumorphic
                                  ? NeuWell(radius: 12, depth: 3, child: digit)
                                  : DecoratedBox(
                                      decoration: BoxDecoration(
                                        border: Border.all(
                                          color: theme.colorScheme.outline,
                                        ),
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: digit,
                                    ),
                            ),
                          ),
                        );
                      }),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        if (widget.errorText != null) ...[
          const SizedBox(height: 8),
          Semantics(
            liveRegion: true,
            child: Text(
              widget.errorText!,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.error,
              ),
            ),
          ),
        ],
      ],
    );
  }
}
