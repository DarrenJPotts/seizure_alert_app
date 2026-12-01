import 'package:seizure_app/core/themes/app_palette.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:seizure_app/core/constants/dimensions.dart';
import 'package:seizure_app/core/formatters/south_african_phone_input_formatter.dart';
import 'package:seizure_app/core/helpers/phone_number.dart';
import 'package:seizure_app/core/dtos/user_dto.dart';
import 'package:seizure_app/core/widgets/bottom_sheet/app_bottom_sheet.dart';
import 'package:seizure_app/core/widgets/settings/neu_settings.dart';

typedef UpdateProfileCallback =
    Future<bool> Function({required String displayName, String? phone});

/// Name and phone only. Medical details live in Profile's Medical card and
/// Medications sheets.
class EditProfileBottomSheet extends StatefulWidget {
  const EditProfileBottomSheet({
    super.key,
    required this.user,
    required this.onSave,
  });

  final UserDto? user;
  final UpdateProfileCallback onSave;

  static Future<void> show({
    required UserDto? user,
    required UpdateProfileCallback onSave,
  }) => AppBottomSheet.show(
    context: Get.context!,
    builder: (_) => EditProfileBottomSheet(user: user, onSave: onSave),
  );

  @override
  State<EditProfileBottomSheet> createState() => _EditProfileBottomSheetState();
}

class _EditProfileBottomSheetState extends State<EditProfileBottomSheet> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _nameController;
  late final TextEditingController _phoneController;

  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final user = widget.user;
    _nameController = TextEditingController(text: user?.displayName ?? '');
    _phoneController = TextEditingController(text: user?.phone ?? '');
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _isSaving = true);

    bool success;
    try {
      success = await widget.onSave(
        displayName: _nameController.text.trim(),
        phone: _phoneController.text.trim(),
      );
    } catch (_) {
      success = false;
    }

    if (!mounted) return;
    setState(() => _isSaving = false);
    if (!success) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Your profile could not be saved. Please try again.'),
        ),
      );
    }
    if (success) Get.back();
  }

  /// Neumorphic (board Edit profile sheet).
  Widget _neu(BuildContext context) => Form(
    key: _formKey,
    child: NeuSheetContent(
      children: <Widget>[
        NeuSheetHeader(title: 'Edit profile', busy: _isSaving),
        NeuTextField(
          label: 'Name',
          controller: _nameController,
          hint: 'Your full name',
          enabled: !_isSaving,
          textCapitalization: TextCapitalization.words,
          autofillHints: const <String>[AutofillHints.name],
          validator: (String? value) => (value == null || value.trim().isEmpty)
              ? 'Enter your name'
              : null,
        ),
        NeuTextField(
          label: 'Mobile number',
          controller: _phoneController,
          hint: 'Your phone number',
          enabled: !_isSaving,
          keyboardType: TextInputType.phone,
          autofillHints: const <String>[AutofillHints.telephoneNumber],
          inputFormatters: <TextInputFormatter>[
            const SouthAfricanPhoneInputFormatter(),
            LengthLimitingTextInputFormatter(
              SouthAfricanPhoneInputFormatter.maxLength,
            ),
          ],
          validator: PhoneNumber.validationError,
        ),
        const NeuNote('Your Circle sees this name on alerts.'),
        NeuActionButton(
          label: 'Save',
          primary: true,
          busy: _isSaving,
          onPressed: _save,
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    if (context.design.neumorphic) return _neu(context);
    return AppBottomSheetContent(
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: Dimensions.twentyFour,
          children: [
            Text(
              'Edit profile',
              style: Theme.of(context).textTheme.titleMedium,
            ),

            _LabeledField(
              label: 'Name',
              child: TextFormField(
                controller: _nameController,
                textCapitalization: TextCapitalization.words,
                style: Theme.of(context).textTheme.bodyMedium,
                validator: (String? value) =>
                    (value == null || value.trim().isEmpty)
                    ? 'Enter your name'
                    : null,
                decoration: _inputDeco(hint: 'Your full name'),
              ),
            ),

            _LabeledField(
              label: 'Mobile number',
              child: TextFormField(
                controller: _phoneController,
                keyboardType: TextInputType.phone,
                inputFormatters: const <TextInputFormatter>[
                  SouthAfricanPhoneInputFormatter(),
                ],
                maxLength: SouthAfricanPhoneInputFormatter.maxLength,
                maxLengthEnforcement: MaxLengthEnforcement.enforced,
                style: Theme.of(context).textTheme.bodyMedium,
                validator: (value) => PhoneNumber.validationError(value),
                decoration: _inputDeco(
                  hint: 'Your phone number',
                  counterText: '',
                ),
              ),
            ),

            Text(
              'Your Circle sees this name on alerts.',
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: context.secondaryInk),
            ),

            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _isSaving ? null : _save,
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
                child: _isSaving
                    ? SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          color: context.paper,
                          strokeWidth: 2,
                        ),
                      )
                    : Text(
                        'Save',
                        style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                          color: context.paper,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
              ),
            ),

            SizedBox(
              width: double.infinity,
              child: TextButton(
                onPressed: _isSaving ? null : () => Get.back(),
                style: TextButton.styleFrom(foregroundColor: context.ink),
                child: const Text('Cancel'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  InputDecoration _inputDeco({String? hint, String? counterText}) =>
      InputDecoration(hintText: hint, counterText: counterText);
}

class _LabeledField extends StatelessWidget {
  const _LabeledField({required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: Dimensions.eight,
      children: [
        Text(label, style: Theme.of(context).textTheme.bodyMedium),
        child,
      ],
    );
  }
}
