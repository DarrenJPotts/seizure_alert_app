import 'package:seizure_app/core/themes/app_palette.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:seizure_app/core/constants/dimensions.dart';
import 'package:seizure_app/core/dtos/result_dto.dart';
import 'package:seizure_app/core/widgets/bottom_sheet/app_bottom_sheet.dart';
import 'package:seizure_app/core/widgets/settings/neu_settings.dart';

typedef ChangeEmailCallback =
    Future<ResultDto<void>> Function({
      required String newEmail,
      required String password,
    });

class ChangeEmailSheet extends StatefulWidget {
  const ChangeEmailSheet({
    super.key,
    required this.currentEmail,
    required this.onChangeEmail,
  });

  final String currentEmail;
  final ChangeEmailCallback onChangeEmail;

  static Future<void> show({
    required String currentEmail,
    required ChangeEmailCallback onChangeEmail,
  }) => AppBottomSheet.show(
    context: Get.context!,
    builder: (_) => ChangeEmailSheet(
      currentEmail: currentEmail,
      onChangeEmail: onChangeEmail,
    ),
  );

  @override
  State<ChangeEmailSheet> createState() => _ChangeEmailSheetState();
}

class _ChangeEmailSheetState extends State<ChangeEmailSheet> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscure = true;
  bool _isBusy = false;
  String? _error;
  String? _sentToEmail;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _confirm() async {
    final newEmail = _emailController.text.trim();
    final password = _passwordController.text;

    if (newEmail.isEmpty || !newEmail.contains('@')) {
      setState(() => _error = 'Enter a valid email address.');
      return;
    }
    if (newEmail == widget.currentEmail) {
      setState(() => _error = 'That is already your current email.');
      return;
    }
    if (password.isEmpty) {
      setState(() => _error = 'Enter your password to confirm.');
      return;
    }

    setState(() {
      _isBusy = true;
      _error = null;
    });

    final result = await widget.onChangeEmail(
      newEmail: newEmail,
      password: password,
    );

    if (!mounted) return;

    if (result.isSuccess) {
      setState(() {
        _isBusy = false;
        _sentToEmail = newEmail;
      });
    } else {
      setState(() {
        _isBusy = false;
        _error = result.error;
      });
    }
  }

  void _clearError(String _) {
    if (_error != null) setState(() => _error = null);
  }

  /// Neumorphic (board sheet language: inset fields, raised pills).
  Widget _neu(BuildContext context) {
    if (_sentToEmail != null) {
      return NeuSheetContent(
        children: <Widget>[
          const NeuSheetHeader(title: 'Check your inbox'),
          NeuBody(
            'We sent a confirmation link to $_sentToEmail. Your email stays '
            'the same until you confirm it there.',
          ),
          NeuActionButton(
            label: 'Done',
            primary: true,
            onPressed: () => Get.back(),
          ),
        ],
      );
    }
    return NeuSheetContent(
      children: <Widget>[
        NeuSheetHeader(title: 'Change email', busy: _isBusy),
        NeuNote('Currently: ${widget.currentEmail}'),
        NeuTextField(
          label: 'New email address',
          controller: _emailController,
          hint: 'you@example.com',
          enabled: !_isBusy,
          keyboardType: TextInputType.emailAddress,
          autofillHints: const <String>[AutofillHints.email],
          onChanged: _clearError,
        ),
        NeuTextField(
          label: 'Confirm your password',
          controller: _passwordController,
          hint: 'Enter your password',
          obscureText: _obscure,
          enabled: !_isBusy,
          autofillHints: const <String>[AutofillHints.password],
          onChanged: _clearError,
          errorText: _error,
          suffixIcon: IconButton(
            onPressed: () => setState(() => _obscure = !_obscure),
            tooltip: _obscure ? 'Show password' : 'Hide password',
            icon: Icon(
              _obscure
                  ? Icons.visibility_off_outlined
                  : Icons.visibility_outlined,
              size: 20,
            ),
          ),
        ),
        NeuActionButton(
          label: 'Send confirmation link',
          primary: true,
          busy: _isBusy,
          onPressed: _confirm,
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    if (context.design.neumorphic) return _neu(context);
    return AppBottomSheetContent(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (_sentToEmail != null) ...[
            Text(
              'Check your inbox',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: Dimensions.twelve),
            Text(
              'We sent a confirmation link to $_sentToEmail. Your email stays the same until you confirm it there.',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: Dimensions.twentyFour),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => Get.back(),
                style: ElevatedButton.styleFrom(
                  backgroundColor: context.ink,
                  foregroundColor: context.paper,
                  padding: const EdgeInsets.symmetric(
                    vertical: Dimensions.sixteen,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(
                      context.design.cardRadius,
                    ),
                  ),
                ),
                child: const Text('Done'),
              ),
            ),
            const SizedBox(height: Dimensions.eight),
          ] else ...[
            Text(
              'Change email',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: Dimensions.twelve),
            Text(
              'Currently: ${widget.currentEmail}',
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: context.secondaryInk),
            ),
            const SizedBox(height: Dimensions.twentyFour),

            Text(
              'New email address',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                fontWeight: FontWeight.w600,
                color: context.secondaryInk,
              ),
            ),
            const SizedBox(height: Dimensions.eight),
            TextField(
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              onChanged: (_) {
                if (_error != null) setState(() => _error = null);
              },
              decoration: const InputDecoration(hintText: 'you@example.com'),
            ),
            const SizedBox(height: Dimensions.twentyFour),

            Text(
              'Confirm your password',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                fontWeight: FontWeight.w600,
                color: context.secondaryInk,
              ),
            ),
            const SizedBox(height: Dimensions.eight),
            TextField(
              controller: _passwordController,
              obscureText: _obscure,
              onChanged: (_) {
                if (_error != null) setState(() => _error = null);
              },
              decoration: InputDecoration(
                hintText: 'Enter your password',

                enabledBorder: _error == null
                    ? null
                    : Theme.of(context).inputDecorationTheme.errorBorder,
                focusedBorder: _error == null
                    ? null
                    : Theme.of(context).inputDecorationTheme.focusedErrorBorder,
                suffixIcon: IconButton(
                  onPressed: () => setState(() => _obscure = !_obscure),
                  tooltip: _obscure ? 'Show password' : 'Hide password',
                  icon: Icon(
                    _obscure
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,
                    size: 20,
                  ),
                ),
              ),
            ),

            if (_error != null) ...[
              const SizedBox(height: Dimensions.eight),
              Text(
                _error!,
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(color: Colors.red),
              ),
            ],
            const SizedBox(height: Dimensions.twentyFour),

            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _isBusy ? null : _confirm,
                style: ElevatedButton.styleFrom(
                  backgroundColor: context.ink,
                  foregroundColor: context.paper,
                  disabledBackgroundColor: context.ink.withValues(alpha: 0.38),
                  padding: const EdgeInsets.symmetric(
                    vertical: Dimensions.sixteen,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(
                      context.design.cardRadius,
                    ),
                  ),
                ),
                child: _isBusy
                    ? SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                          color: context.paper,
                          strokeWidth: 2,
                        ),
                      )
                    : const Text('Send confirmation link'),
              ),
            ),
            const SizedBox(height: Dimensions.eight),

            SizedBox(
              width: double.infinity,
              child: TextButton(
                onPressed: _isBusy ? null : () => Get.back(),
                style: TextButton.styleFrom(foregroundColor: context.ink),
                child: const Text('Cancel'),
              ),
            ),
            const SizedBox(height: Dimensions.eight),
          ],
        ],
      ),
    );
  }
}
