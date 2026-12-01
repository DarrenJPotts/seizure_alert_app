import 'package:flutter/material.dart';
import 'package:seizure_app/core/helpers/app_snackbar.dart';
import 'package:seizure_app/core/services/alert_drill_service.dart';
import 'package:seizure_app/core/themes/app_palette.dart';
import 'package:seizure_app/features/circle/widgets/neu_circle_parts.dart';
import 'package:seizure_app/features/contacts/view_models/contacts_view_model.dart';

/// Sends a test alert to connected caregivers after confirming. It is
/// clearly marked as a test and creates no alert or seizure record.
Future<void> confirmAndSendTestAlert(
  BuildContext context,
  ContactsViewModel contacts,
) async {
  if (contacts.sendingTestAlert.value) return;

  const String confirmTitle = 'Send test alert?';
  const String confirmMessage =
      'Connected caregivers will receive a notification clearly marked '
      'as a test. No emergency alert or seizure record will be created.';
  final bool confirmed = context.design.neumorphic
      ? await showNeuConfirmDialog(
          context,
          title: confirmTitle,
          message: confirmMessage,
          cancelLabel: 'Cancel',
          confirmLabel: 'Send test',
          destructive: false,
        )
      : await showDialog<bool>(
              context: context,
              builder: (BuildContext dialogContext) => AlertDialog(
                title: const Text(confirmTitle),
                content: const Text(confirmMessage),
                actions: <Widget>[
                  TextButton(
                    onPressed: () => Navigator.of(dialogContext).pop(false),
                    child: const Text('Cancel'),
                  ),
                  TextButton(
                    onPressed: () => Navigator.of(dialogContext).pop(true),
                    child: const Text('Send test'),
                  ),
                ],
              ),
            ) ??
            false;
  if (!confirmed) return;

  final result = await contacts.sendTestAlert();
  if (!context.mounted) return;
  if (!result.isSuccess || result.data == null) {
    showAppSnackbar(
      'Test alert not sent',
      result.error ?? 'Check your connection and try again.',
    );
    return;
  }

  final AlertDrillResult drill = result.data!;
  final String message = drill.failedCount == 0
      ? 'Sent to ${drill.sentCount} caregiver ${drill.sentCount == 1 ? 'device' : 'devices'}.'
      : 'Sent to ${drill.sentCount} of ${drill.recipientCount} caregiver devices.';
  showAppSnackbar(
    'Test alert sent',
    '$message Device settings can still prevent it from appearing.',
  );
}
