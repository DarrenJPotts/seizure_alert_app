import 'package:seizure_app/core/widgets/app_loader.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:seizure_app/core/constants/dimensions.dart';
import 'package:seizure_app/core/dtos/wearable_device_dto.dart';
import 'package:seizure_app/core/routes/app_routes.dart';
import 'package:seizure_app/core/services/app_mode_service.dart';
import 'package:seizure_app/core/widgets/neu/neu.dart';
import 'package:seizure_app/core/widgets/settings/neu_settings.dart';
import 'package:seizure_app/features/caregiver/view_models/caregiver_view_model.dart';
import 'package:seizure_app/features/root/root_view.dart';
import 'package:seizure_app/features/safety_readiness/view_models/safety_readiness_view_model.dart';
import 'package:seizure_app/features/safety_readiness/widgets/pairing_code_sheet.dart';

/// Safety setup in the Neumorphic style (board Profile › Safety setup):
/// each check is a row with a ✓ or ! disc, what it is, its state, and a
/// Fix pill when it can be fixed from here. Same checks and actions as the
/// Dot matrix screen.
class NeuSafetyReadinessView extends StatelessWidget {
  const NeuSafetyReadinessView({super.key, required this.controller});

  final SafetyReadinessViewModel controller;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: context.neuBg,
    body: SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(
          Dimensions.twenty,
          Dimensions.eight,
          Dimensions.twenty,
          Dimensions.twentyFour,
        ),
        children: <Widget>[
          NeuBackHeader(
            title: 'Safety setup',
            backLabel: 'Back to Profile',
            onBack: Get.back,
            trailing: Obx(
              () => controller.loading.value
                  ? SizedBox.square(
                      dimension: Dimensions.fortyEight,
                      child: Center(
                        child: SizedBox.square(
                          dimension: Dimensions.twenty,
                          child: AppLoader(
                            strokeWidth: 1.5,
                            color: context.neuFg,
                          ),
                        ),
                      ),
                    )
                  : NeuIconButton(
                      icon: Icons.refresh,
                      tooltip: 'Refresh readiness',
                      onPressed: controller.refreshReadiness,
                    ),
            ),
          ),
          const SizedBox(height: Dimensions.twenty),
          Obx(() {
            final String? error = controller.error.value;
            if (error == null) return const SizedBox.shrink();
            return Padding(
              padding: const EdgeInsets.only(bottom: Dimensions.twenty),
              child: NeuInsetPanel(
                child: Text(error, style: context.neuText(14, height: 1.45)),
              ),
            );
          }),
          _Overall(controller: controller),
          const SizedBox(height: Dimensions.twenty),
          _Phone(controller: controller),
          const SizedBox(height: Dimensions.twenty),
          _bySos(
            (bool sosOff) => sosOff
                ? _LookOut(controller: controller)
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      _Caregivers(controller: controller),
                      const SizedBox(height: Dimensions.twenty),
                      _Wearables(controller: controller),
                    ],
                  ),
          ),
        ],
      ),
    ),
  );
}

Widget _bySos(Widget Function(bool sosOff) build) =>
    Get.isRegistered<AppModeService>()
    ? Obx(() => build(Get.find<AppModeService>().caregiverMode.value))
    : build(false);

void _openCircle() {
  Get.back<void>();
  if (Get.isRegistered<RootViewModel>()) {
    Get.find<RootViewModel>().changePage(AppTab.circle);
  } else {
    Get.offAllNamed(AppRoutes.root);
  }
}

/// A titled raised card of check rows (board setup list: 12 apart when
/// four or fewer, plain with dividers when more).
class _CheckCard extends StatelessWidget {
  const _CheckCard({required this.title, required this.rows});

  final String title;
  final List<Widget> rows;

  @override
  Widget build(BuildContext context) {
    final bool few = rows.length <= 4;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        NeuSectionTitle(title),
        const SizedBox(height: Dimensions.ten),
        NeuCard(
          padding: const EdgeInsets.symmetric(
            horizontal: Dimensions.sixteen,
            vertical: Dimensions.six,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: few ? Dimensions.twelve : 0,
            children: <Widget>[
              for (int i = 0; i < rows.length; i++)
                NeuRowScope(
                  tile: false,
                  separator: !few && i < rows.length - 1,
                  child: rows[i],
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// One check: a 28 ✓ / ! disc, label (15px bold), state (13px muted), and
/// a Fix pill when it can be fixed here.
class _CheckRow extends StatelessWidget {
  const _CheckRow({
    required this.label,
    required this.state,
    required this.ok,
    this.fixLabel,
    this.onFix,
  });

  final String label;
  final String state;
  final bool ok;
  final String? fixLabel;
  final VoidCallback? onFix;

  @override
  Widget build(BuildContext context) {
    final bool divided = NeuRowScope.maybeOf(context)?.separator ?? false;
    return Container(
      constraints: const BoxConstraints(minHeight: 64),
      padding: const EdgeInsets.symmetric(
        horizontal: Dimensions.four,
        vertical: Dimensions.ten,
      ),
      decoration: BoxDecoration(
        border: divided
            ? Border(bottom: BorderSide(color: context.neuTrack))
            : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: [
              NeuGlyph(ok: ok, size: 28),
              const SizedBox(width: Dimensions.twelve),
              Expanded(
                child: Semantics(
                  label: '$label, ${ok ? '' : 'needs attention, '}$state',
                  excludeSemantics: true,
                  child: NeuRowLabel(label: label, sub: state, size: 15),
                ),
              ),
            ],
          ),
          if (onFix != null) ...<Widget>[
            const SizedBox(height: Dimensions.eight),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: NeuSmallPill(
                label: fixLabel ?? 'Fix',
                semanticLabel: '${fixLabel ?? 'Fix'} $label',
                fontSize: 14,
                weight: FontWeight.w700,
                onPressed: onFix,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _Overall extends StatelessWidget {
  const _Overall({required this.controller});

  final SafetyReadinessViewModel controller;

  @override
  Widget build(BuildContext context) => Obx(() {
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
    final String title = loading
        ? 'Checking readiness'
        : ready
        ? (sosOff ? 'Ready to receive alerts' : 'Core alerts are ready')
        : 'Setup needs attention';
    final String body = loading
        ? 'Checking this phone and your connected caregivers.'
        : ready
        ? (sosOff
              ? 'Alerts from people you look out for can reach this phone.'
              : 'This phone can send an alert to at least one connected caregiver.')
        : 'Review the checks below before relying on alerts.';
    return Semantics(
      liveRegion: true,
      label: '$title. $body',
      excludeSemantics: true,
      child: NeuCard(
        child: Row(
          children: <Widget>[
            if (loading)
              SizedBox.square(
                dimension: 28,
                child: Padding(
                  padding: const EdgeInsets.all(Dimensions.four),
                  child: AppLoader(strokeWidth: 1.5, color: context.neuFg),
                ),
              )
            else
              NeuGlyph(ok: ready, size: 28),
            const SizedBox(width: Dimensions.fourteen),
            Expanded(
              child: NeuRowLabel(label: title, sub: body),
            ),
          ],
        ),
      ),
    );
  });
}

class _Phone extends StatelessWidget {
  const _Phone({required this.controller});

  final SafetyReadinessViewModel controller;

  @override
  Widget build(BuildContext context) => Obx(
    () => _CheckCard(
      title: 'This phone',
      rows: <Widget>[
        _CheckRow(
          label: 'Connection',
          ok: controller.networkAvailable.value,
          state: controller.networkAvailable.value ? 'Available' : 'Offline',
        ),
        _CheckRow(
          label: 'Push notifications',
          ok: controller.notificationsReady,
          state: controller.notificationsReady ? 'Ready' : 'Off',
          fixLabel: 'Turn on',
          onFix: controller.notificationsReady
              ? null
              : controller.requestNotifications,
        ),
        if (!controller.sosOff)
          _CheckRow(
            label: 'Alert location',
            ok: controller.locationReady.value,
            state: controller.locationReady.value ? 'Available' : 'Not allowed',
            fixLabel: 'Allow',
            onFix: controller.locationReady.value
                ? null
                : controller.requestLocation,
          ),
      ],
    ),
  );
}

class _Caregivers extends StatelessWidget {
  const _Caregivers({required this.controller});

  final SafetyReadinessViewModel controller;

  String _testLabel() {
    final DateTime? testedAt = controller.lastCaregiverTest;
    if (testedAt == null) return 'Not tested';
    final int days = DateTime.now().difference(testedAt).inDays;
    final String when = days == 0 ? 'Today' : '$days days ago';
    return '${controller.testedCaregiverCount}/${controller.readyCaregiverCount} reached · $when';
  }

  @override
  Widget build(BuildContext context) => Obx(
    () => _CheckCard(
      title: 'Caregiver delivery',
      rows: <Widget>[
        _CheckRow(
          label: 'Connected caregivers',
          ok: controller.readyCaregiverCount > 0,
          state: '${controller.readyCaregiverCount} ready',
        ),
        _CheckRow(
          label: 'Last delivery test',
          ok:
              controller.readyCaregiverCount > 0 &&
              controller.testedCaregiverCount == controller.readyCaregiverCount,
          state: _testLabel(),
        ),
        const NeuNavRow(label: 'Manage caregivers', onTap: _openCircle),
      ],
    ),
  );
}

class _LookOut extends StatelessWidget {
  const _LookOut({required this.controller});

  final SafetyReadinessViewModel controller;

  Widget _content() => _CheckCard(
    title: 'Alerts you get',
    rows: <Widget>[
      _CheckRow(
        label: 'People you look out for',
        ok: controller.watchedCount > 0,
        state: '${controller.watchedCount}',
      ),
      NeuNavRow(
        label: 'Open Circle',
        onTap: () {
          Get.back<void>();
          if (Get.isRegistered<RootViewModel>()) {
            Get.find<RootViewModel>().changePage(AppTab.circle);
          }
        },
      ),
    ],
  );

  @override
  Widget build(BuildContext context) =>
      Get.isRegistered<CaregiverViewModel>() ? Obx(_content) : _content();
}

class _Wearables extends StatelessWidget {
  const _Wearables({required this.controller});

  final SafetyReadinessViewModel controller;

  String _status(WearableDeviceDto device) {
    final String battery = device.batteryPercent == null
        ? 'Battery unavailable'
        : '${device.batteryPercent}% battery';
    return device.recentlySeen
        ? 'Connected · $battery'
        : 'Not recently seen · $battery';
  }

  Future<void> _pair(BuildContext context) async {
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

  Future<void> _remove(BuildContext context, WearableDeviceDto device) async {
    final bool remove =
        await showNeuChoiceSheet<bool>(
          context,
          title: 'Remove this wearable?',
          body: '${device.name} will no longer be able to send alerts.',
          actions: const <NeuSheetAction<bool>>[
            NeuSheetAction<bool>('Cancel', false, primary: true),
            NeuSheetAction<bool>('Remove', true, danger: true),
          ],
        ) ??
        false;
    if (!remove) return;
    final String? error = await controller.removeDevice(device.id);
    if (error != null && context.mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error)));
    }
  }

  @override
  Widget build(BuildContext context) => Obx(
    () => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        const NeuSectionTitle('Wearables'),
        const SizedBox(height: Dimensions.ten),
        NeuCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: Dimensions.sixteen,
            children: <Widget>[
              if (controller.devices.isEmpty)
                const NeuNote(
                  'No wearable paired. A paired Garmin can send a manual SOS '
                  'and show your current safety state.',
                )
              else
                for (final WearableDeviceDto device in controller.devices)
                  Row(
                    children: <Widget>[
                      ExcludeSemantics(
                        child: Icon(
                          Icons.watch_outlined,
                          size: 24,
                          color: context.neuFg,
                        ),
                      ),
                      const SizedBox(width: Dimensions.twelve),
                      Expanded(
                        child: NeuRowLabel(
                          label: device.name,
                          sub: _status(device),
                          size: 15,
                        ),
                      ),
                      const SizedBox(width: Dimensions.twelve),
                      if (controller.removingDeviceId.value == device.id)
                        SizedBox.square(
                          dimension: Dimensions.twenty,
                          child: AppLoader(
                            strokeWidth: 1.5,
                            color: context.neuFg,
                          ),
                        )
                      else
                        NeuSmallPill(
                          label: 'Remove',
                          semanticLabel: 'Remove ${device.name}',
                          fontSize: 14,
                          weight: FontWeight.w700,
                          onPressed: controller.removingDeviceId.value == null
                              ? () => _remove(context, device)
                              : null,
                        ),
                    ],
                  ),
              NeuActionButton(
                label: 'Pair a Garmin watch',
                icon: Icons.add,
                busy: controller.creatingPairingCode.value,
                onPressed: () => _pair(context),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}
