import 'package:flutter/material.dart';
import 'package:seizure_app/core/constants/dimensions.dart';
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

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    final bool verified = profile.emailVerified;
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
