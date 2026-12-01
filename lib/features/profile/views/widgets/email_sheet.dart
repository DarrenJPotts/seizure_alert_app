import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:seizure_app/core/constants/dimensions.dart';
import 'package:seizure_app/core/widgets/settings/neu_settings.dart';
import 'package:seizure_app/core/themes/app_palette.dart';
import 'package:seizure_app/core/widgets/bottom_sheet/app_bottom_sheet.dart';
import 'package:seizure_app/features/profile/view_models/profile_view_model.dart';
import 'package:seizure_app/features/profile/views/widgets/change_email_sheet.dart';

/// The one Email row's sheet: the address, whether it is verified, and the
/// two things to do with it (verify, change).
class EmailSheet extends StatelessWidget {
  const EmailSheet({super.key, required this.profile, required this.email});

  final ProfileViewModel profile;
  final String email;

  static Future<void> show(
    BuildContext context, {
    required ProfileViewModel profile,
    required String email,
  }) => AppBottomSheet.show<void>(
    context: context,
    builder: (_) => EmailSheet(profile: profile, email: email),
  );

  void _change(BuildContext context) {
    Navigator.of(context).pop();
    ChangeEmailSheet.show(
      currentEmail: email,
      onChangeEmail: profile.changeEmail,
    );
  }

  /// Neumorphic: the address in an inset panel with its ✓ / ! state.
  Widget _neu(BuildContext context, bool verified) => NeuSheetContent(
    children: <Widget>[
      const NeuSheetHeader(title: 'Email'),
      NeuInsetPanel(
        child: Row(
          children: <Widget>[
            NeuGlyph(ok: verified, size: 28),
            const SizedBox(width: Dimensions.twelve),
            Expanded(
              child: NeuRowLabel(
                size: 15,
                label: email,
                sub: verified
                    ? 'Verified'
                    : 'Not verified yet. Verifying lets you reset your '
                          'password if you forget it.',
              ),
            ),
          ],
        ),
      ),
      if (!verified)
        Obx(
          () => NeuActionButton(
            label: 'Send verification link',
            primary: true,
            busy: profile.isSendingEmailVerification.value,
            onPressed: () async {
              await profile.sendEmailVerification();
              if (context.mounted) Navigator.of(context).pop();
            },
          ),
        ),
      NeuActionButton(
        label: 'Change email',
        primary: verified,
        onPressed: () => _change(context),
      ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    final bool verified = profile.emailVerified;
    if (context.design.neumorphic) return _neu(context, verified);
    return AppBottomSheetContent(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Semantics(
            header: true,
            child: Text(
              'Email',
              style: text.titleLarge?.copyWith(fontWeight: FontWeight.w700),
            ),
          ),
          const SizedBox(height: Dimensions.twelve),
          Text(email, style: text.bodyLarge),
          const SizedBox(height: Dimensions.four),
          Text(
            verified
                ? '✓ Verified'
                : '! Not verified yet. Verifying lets you reset your password '
                      'if you forget it.',
            style: text.bodyMedium?.copyWith(color: context.secondaryInk),
          ),
          const SizedBox(height: Dimensions.twenty),
          if (!verified) ...<Widget>[
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                minimumSize: const Size.fromHeight(52),
              ),
              onPressed: profile.isSendingEmailVerification.value
                  ? null
                  : () async {
                      await profile.sendEmailVerification();
                      if (context.mounted) Navigator.of(context).pop();
                    },
              child: const Text('Send verification link'),
            ),
            const SizedBox(height: Dimensions.eight),
          ],
          OutlinedButton(
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(52),
            ),
            onPressed: () {
              Navigator.of(context).pop();
              ChangeEmailSheet.show(
                currentEmail: email,
                onChangeEmail: profile.changeEmail,
              );
            },
            child: const Text('Change email'),
          ),
        ],
      ),
    );
  }
}
