import 'package:seizure_app/core/themes/app_palette.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:seizure_app/core/constants/dimensions.dart';
import 'package:seizure_app/core/dtos/wearable_device_dto.dart';
import 'package:seizure_app/core/routes/app_routes.dart';
import 'package:seizure_app/core/services/app_mode_service.dart';
import 'package:seizure_app/features/caregiver/view_models/caregiver_view_model.dart';
import 'package:seizure_app/core/widgets/settings/settings_group.dart';
import 'package:seizure_app/core/widgets/settings/settings_screen_header.dart';
import 'package:seizure_app/features/safety_readiness/view_models/safety_readiness_view_model.dart';
import 'package:seizure_app/features/safety_readiness/widgets/pairing_code_sheet.dart';
import 'package:seizure_app/features/root/root_view.dart';
import 'package:seizure_app/features/safety_readiness/widgets/neu_safety_readiness_view.dart';

/// Safety setup: everything alerts depend on, in one place. Phone
/// permissions (notifications, location) are set from here only. With SOS
/// off it shows just what receiving alerts needs.
class SafetyReadinessView extends GetView<SafetyReadinessViewModel> {
  const SafetyReadinessView({super.key});

  @override
  Widget build(BuildContext context) {
    if (context.design.neumorphic) {
      return NeuSafetyReadinessView(controller: controller);
    }
    return _dotMatrix(context);
  }

  Widget _dotMatrix(BuildContext context) => Scaffold(
    backgroundColor: context.paper,
    body: SafeArea(
      bottom: true,
      child: ListView(
        children: <Widget>[
          SettingsScreenHeader(
            title: 'Safety setup',
            backLabel: 'Profile',
            onBack: Get.back,
            trailing: Obx(
              () => IconButton(
                tooltip: 'Refresh readiness',
                onPressed: controller.loading.value
                    ? null
                    : controller.refreshReadiness,
                icon: controller.loading.value
                    ? SizedBox.square(
                        dimension: Dimensions.eighteen,
                        child: CircularProgressIndicator(
                          strokeWidth: 1.5,
                          color: context.ink,
                        ),
                      )
                    : const Icon(Icons.refresh),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              Dimensions.twentyFour,
              Dimensions.twentyFour,
              Dimensions.twentyFour,
              Dimensions.twentyFour,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Obx(() {
                  final error = controller.error.value;
                  if (error == null) return const SizedBox.shrink();
                  return Padding(
                    padding: const EdgeInsets.only(
                      bottom: Dimensions.twentyFour,
                    ),
                    child: Text(
                      error,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  );
                }),
                _OverallStatus(controller: controller),
                const SizedBox(height: Dimensions.twentyFour),
                _PhoneSection(controller: controller),
                const SizedBox(height: Dimensions.twentyFour),
                _bySos(
                  (bool sosOff) => sosOff
                      ? _LookOutSection(controller: controller)
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: <Widget>[
                            _CaregiverSection(controller: controller),
                            const SizedBox(height: Dimensions.twentyFour),
                            _WearableSection(controller: controller),
                          ],
                        ),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

/// Rebuilds when SOS on this phone changes; SOS counts as on when the
/// setting is not available (screens built on their own in tests).
Widget _bySos(Widget Function(bool sosOff) build) =>
    Get.isRegistered<AppModeService>()
    ? Obx(() => build(Get.find<AppModeService>().caregiverMode.value))
    : build(false);

class _OverallStatus extends StatelessWidget {
  const _OverallStatus({required this.controller});

  final SafetyReadinessViewModel controller;

  @override
  Widget build(BuildContext context) => Obx(() => _content(context));

  Widget _content(BuildContext context) {
    final bool loading = controller.loading.value;
    final bool sosOff = controller.sosOff;
    final bool ready =
        !loading &&
        controller.networkAvailable.value &&
        controller.notificationsReady &&
        (sosOff
            ? controller.watchedCount > 0
            : controller.locationReady.value &&
                  controller.readyCaregiverCount > 0);
    return Container(
      padding: const EdgeInsets.all(Dimensions.twenty),
      decoration: BoxDecoration(
        color: ready ? context.ink : context.paper,
        border: context.designBorder,
        borderRadius: BorderRadius.circular(Dimensions.sixteen),
      ),
      child: Row(
        children: <Widget>[
          Icon(
            ready ? Icons.check_circle_outline : Icons.warning_amber_outlined,
            color: ready ? context.paper : context.ink,
          ),
          const SizedBox(width: Dimensions.twelve),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  loading
                      ? 'Checking readiness'
                      : ready
                      ? (sosOff
                            ? 'Ready to receive alerts'
                            : 'Core alerts are ready')
                      : 'Setup needs attention',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: ready ? context.paper : context.ink,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: Dimensions.four),
                Text(
                  loading
                      ? 'Checking this phone and your connected caregivers.'
                      : ready
                      ? (sosOff
                            ? 'Alerts from people you look out for can reach this phone.'
                            : 'This phone can send an alert to at least one connected caregiver.')
                      : 'Review the checks below before relying on alerts.',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: ready
                        ? context.paper.withValues(alpha: 0.7)
                        : context.secondaryInk,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PhoneSection extends StatelessWidget {
  const _PhoneSection({required this.controller});

  final SafetyReadinessViewModel controller;

  @override
  Widget build(BuildContext context) => Obx(() => _content(context));

  Widget _content(BuildContext context) => SettingsSection(
    label: 'This phone',
    children: <Widget>[
      _ReadinessRow(
        icon: Icons.wifi_outlined,
        title: 'Connection',
        ready: controller.networkAvailable.value,
        value: controller.networkAvailable.value ? 'Available' : 'Offline',
      ),
      _ReadinessRow(
        icon: Icons.notifications_outlined,
        title: 'Push notifications',
        ready: controller.notificationsReady,
        value: controller.notificationsReady ? 'Ready' : 'Turn on',
        onTap: controller.notificationsReady
            ? null
            : controller.requestNotifications,
      ),
      if (!controller.sosOff)
        _ReadinessRow(
          icon: Icons.location_on_outlined,
          title: 'Alert location',
          ready: controller.locationReady.value,
          value: controller.locationReady.value ? 'Available' : 'Allow',
          onTap: controller.locationReady.value
              ? null
              : controller.requestLocation,
        ),
    ],
  );
}

class _CaregiverSection extends StatelessWidget {
  const _CaregiverSection({required this.controller});

  final SafetyReadinessViewModel controller;

  @override
  Widget build(BuildContext context) => Obx(() => _content(context));

  Widget _content(BuildContext context) => SettingsSection(
    label: 'Caregiver delivery',
    children: <Widget>[
      _ReadinessRow(
        icon: Icons.people_outline,
        title: 'Connected caregivers',
        ready: controller.readyCaregiverCount > 0,
        value: '${controller.readyCaregiverCount} ready',
      ),
      _ReadinessRow(
        icon: Icons.notification_important_outlined,
        title: 'Last delivery test',
        ready:
            controller.readyCaregiverCount > 0 &&
            controller.testedCaregiverCount == controller.readyCaregiverCount,
        value: _testLabel(controller),
      ),
      SettingsNavRow(
        icon: Icons.contacts_outlined,
        title: 'Manage caregivers',
        onTap: () {
          Get.back<void>();
          if (Get.isRegistered<RootViewModel>()) {
            Get.find<RootViewModel>().changePage(AppTab.circle);
          } else {
            Get.offAllNamed(AppRoutes.root);
          }
        },
      ),
    ],
  );

  String _testLabel(SafetyReadinessViewModel controller) {
    final DateTime? testedAt = controller.lastCaregiverTest;
    if (testedAt == null) return 'Not tested';
    final int days = DateTime.now().difference(testedAt).inDays;
    final String when = days == 0 ? 'Today' : '$days days ago';
    return '${controller.testedCaregiverCount}/${controller.readyCaregiverCount} reached · $when';
  }
}

/// With SOS off: who this phone gets alerts from.
class _LookOutSection extends StatelessWidget {
  const _LookOutSection({required this.controller});

  final SafetyReadinessViewModel controller;

  @override
  Widget build(BuildContext context) => Get.isRegistered<CaregiverViewModel>()
      ? Obx(() => _content())
      : _content();

  Widget _content() => SettingsSection(
    label: 'Alerts you get',
    children: <Widget>[
      _ReadinessRow(
        icon: Icons.people_outline,
        title: 'People you look out for',
        ready: controller.watchedCount > 0,
        value: '${controller.watchedCount}',
      ),
      SettingsNavRow(
        icon: Icons.contacts_outlined,
        title: 'Open Circle',
        onTap: () {
          Get.back<void>();
          if (Get.isRegistered<RootViewModel>()) {
            Get.find<RootViewModel>().changePage(AppTab.circle);
          }
        },
      ),
    ],
  );
}

class _WearableSection extends StatelessWidget {
  const _WearableSection({required this.controller});

  final SafetyReadinessViewModel controller;

  @override
  Widget build(BuildContext context) => Obx(() => _content(context));

  Widget _content(BuildContext context) => SettingsSection(
    label: 'Wearables',
    children: <Widget>[
      if (controller.devices.isEmpty)
        const SettingsMessageRow(
          'No wearable paired. A paired Garmin can send a manual SOS and show your current safety state.',
        )
      else
        for (final WearableDeviceDto device in controller.devices)
          SettingsTileRow(
            leading: const Icon(Icons.watch_outlined),
            title: device.name,
            subtitle: _deviceStatus(device),
            trailing: controller.removingDeviceId.value == device.id
                ? SizedBox.square(
                    dimension: Dimensions.eighteen,
                    child: CircularProgressIndicator(
                      color: context.ink,
                      strokeWidth: 1.5,
                    ),
                  )
                : Icon(Icons.delete_outline, color: context.secondaryInk),
            onTap: controller.removingDeviceId.value == null
                ? () => _removeDevice(context, device)
                : null,
          ),
      SettingsActionRow(
        title: 'Pair a Garmin watch',
        onTap: controller.creatingPairingCode.value
            ? () {}
            : () => _showPairingCode(context),
      ),
    ],
  );

  String _deviceStatus(WearableDeviceDto device) {
    final String battery = device.batteryPercent == null
        ? 'Battery unavailable'
        : '${device.batteryPercent}% battery';
    return device.recentlySeen
        ? 'Connected · $battery'
        : 'Not recently seen · $battery';
  }

  Future<void> _showPairingCode(BuildContext context) async {
    HapticFeedback.selectionClick();
    final result = await controller.createPairingCode();
    if (!context.mounted) return;
    if (!result.isSuccess || result.data == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(result.error ?? 'Could not create a code.')),
      );
      return;
    }
    await showPairingCodeSheet(context, result.data!);
  }

  Future<void> _removeDevice(
    BuildContext context,
    WearableDeviceDto device,
  ) async {
    final bool confirmed =
        await showDialog<bool>(
          context: context,
          builder: (BuildContext dialogContext) => AlertDialog(
            title: const Text('Remove this wearable?'),
            content: Text(
              '${device.name} will no longer be able to send alerts.',
            ),
            actions: <Widget>[
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(false),
                child: const Text('Cancel'),
              ),
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(true),
                child: const Text('Remove'),
              ),
            ],
          ),
        ) ??
        false;
    if (!confirmed) return;
    final String? error = await controller.removeDevice(device.id);
    if (error != null && context.mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error)));
    }
  }
}

class _ReadinessRow extends StatelessWidget {
  const _ReadinessRow({
    required this.icon,
    required this.title,
    required this.value,
    required this.ready,
    this.onTap,
  });

  final IconData icon;
  final String title;
  final String value;
  final bool ready;

  /// Fixes the check (opens the permission prompt), when it can be fixed
  /// from here.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => SettingsValueRow(
    icon: icon,
    label: title,
    value: ready ? '✓ $value' : '! $value',
    valueColor: ready ? context.secondaryInk : context.ink,
    onTap: onTap,
  );
}
