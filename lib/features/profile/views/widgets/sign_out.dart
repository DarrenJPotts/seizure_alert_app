import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:seizure_app/core/controllers/firebase_auth_controller/firebase_auth_controller.dart';
import 'package:seizure_app/core/themes/app_palette.dart';
import 'package:seizure_app/features/sos/view_models/sos_view_model.dart';

/// Signs out after saying what stops: SOS from this phone and alerts from
/// the Circle. During an active SOS it first offers to cancel the SOS, since
/// signing out used to leave the alert open on the server.
///
/// [signOut] is replaced in tests.
Future<void> confirmAndSignOut(
  BuildContext context, {
  Future<void> Function()? signOut,
}) async {
  final Future<void> Function() doSignOut =
      signOut ?? () => FirebaseAuthController.instance().signOut();
  final SosViewModel? sosVm = Get.isRegistered<SosViewModel>()
      ? Get.find<SosViewModel>()
      : null;
  if (sosVm?.activeSos.value != null) {
    await _confirmSignOutDuringSos(context, sosVm!, doSignOut);
    return;
  }

  final bool? confirmed = await showDialog<bool>(
    context: context,
    builder: (BuildContext ctx) => AlertDialog(
      title: const Text('Sign out?'),
      content: const Text(
        'SOS and alerts from your Circle stop on this phone until you sign '
        'in again.',
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(false),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(true),
          style: TextButton.styleFrom(foregroundColor: ctx.ink),
          child: const Text('Sign out'),
        ),
      ],
    ),
  );

  if (confirmed == true) await doSignOut();
}

Future<void> _confirmSignOutDuringSos(
  BuildContext context,
  SosViewModel sosVm,
  Future<void> Function() signOut,
) async {
  final bool? confirmed = await showDialog<bool>(
    context: context,
    builder: (BuildContext ctx) => AlertDialog(
      title: const Text('Cancel your SOS and sign out?'),
      content: const Text(
        'Your SOS is still active. Signing out cancels it, and your circle '
        'will be told you are okay. Only do this if you no longer need help.',
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(false),
          child: const Text('Keep SOS active'),
        ),
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(true),
          style: TextButton.styleFrom(
            foregroundColor: Theme.of(ctx).colorScheme.error,
          ),
          child: const Text('Cancel SOS and sign out'),
        ),
      ],
    ),
  );
  if (confirmed != true) return;

  final bool cancelled = await sosVm.cancelSosAndConfirm();
  if (!cancelled) {
    if (!context.mounted) return;
    await showDialog<void>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        title: const Text('SOS not cancelled'),
        content: const Text(
          'Your SOS could not be cancelled, so you are still signed in. '
          'Check your connection and try again, or call your circle.',
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('OK'),
          ),
        ],
      ),
    );
    return;
  }
  await signOut();
}
