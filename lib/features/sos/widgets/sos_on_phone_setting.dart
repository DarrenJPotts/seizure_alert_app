import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:seizure_app/core/helpers/app_snackbar.dart';
import 'package:seizure_app/core/services/app_mode_service.dart';
import 'package:seizure_app/core/themes/app_palette.dart';
import 'package:seizure_app/core/widgets/settings/settings_group.dart';
import 'package:seizure_app/features/root/root_view.dart';
import 'package:seizure_app/features/sos/view_models/sos_view_model.dart';

/// Turns SOS on or off on this phone, with feedback.
///
/// Turning it on is one tap. Turning it off hides the SOS button, so it asks
/// first, and never while an SOS is active. [confirm] is false only when the
/// person has just answered that exact question (Circle's "Do you need SOS
/// yourself?").
Future<void> changeSosOnThisPhone(
  BuildContext context,
  RootViewModel root,
  bool on, {
  bool confirm = true,
}) async {
  if (root.sosOnThisPhone == on) return;

  if (on) {
    HapticFeedback.selectionClick();
    await root.setSosOnThisPhone(true);
    showAppSnackbar('SOS is on', 'Tap SOS any time to alert your circle.');
    return;
  }

  final bool sosActive =
      Get.isRegistered<SosViewModel>() &&
      Get.find<SosViewModel>().activeSos.value != null;
  if (sosActive) {
    await showDialog<void>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        title: const Text('Your SOS is active'),
        content: const Text('End your SOS before turning SOS off.'),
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

  final bool? confirmed = !confirm
      ? true
      : await showDialog<bool>(
          context: context,
          builder: (BuildContext ctx) => AlertDialog(
            title: const Text('Switch to Caregiver mode?'),
            content: const Text(
              'SOS will be off on this phone. Only caregiver screens will be shown. Daily log '
              'and your medical details will be hidden. Nothing is deleted. Alerts '
              'from people you look out for still reach you.',
            ),
            actions: <Widget>[
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(false),
                child: const Text('Keep SOS on'),
              ),
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(true),
                style: TextButton.styleFrom(foregroundColor: context.ink),
                child: const Text('Switch to Caregiver mode'),
              ),
            ],
          ),
        );
  if (confirmed != true) return;
  HapticFeedback.selectionClick();
  await root.setSosOnThisPhone(false);
  showAppSnackbar(
    'Caregiver mode is on',
    'Your SOS is off. Switch back from Profile.',
  );
}

/// "SOS on this phone" for Profile. Hidden when the app shell is not set up
/// (some tests build Profile on its own).
class SosOnPhoneSettingRow extends StatelessWidget {
  const SosOnPhoneSettingRow({super.key});

  @override
  Widget build(BuildContext context) {
    if (!Get.isRegistered<AppModeService>() ||
        !Get.isRegistered<RootViewModel>()) {
      return const SizedBox.shrink();
    }
    final RootViewModel root = Get.find<RootViewModel>();
    return Obx(
      () => SettingsSwitchRow(
        icon: Icons.emergency_outlined,
        title: 'Switch to Caregiver mode',
        subtitle: root.sosOnThisPhone
            ? 'Turns off your SOS and shows only caregiver screens.'
            : 'Caregiver mode is on. Turn off to restore your SOS and personal screens.',
        value: !root.sosOnThisPhone,
        loading: root.switchingMode.value,
        onChanged: (bool caregiver) =>
            changeSosOnThisPhone(context, root, !caregiver),
      ),
    );
  }
}
