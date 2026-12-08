import 'package:seizure_app/core/themes/app_palette.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:seizure_app/core/constants/dimensions.dart';
import 'package:seizure_app/core/dtos/alert_dto.dart';
import 'package:seizure_app/core/widgets/alert_map_widget.dart';
import 'package:seizure_app/core/widgets/alert_responses_widget.dart';
import 'package:seizure_app/core/widgets/bottom_sheet/app_bottom_sheet.dart';
import 'package:seizure_app/core/widgets/neu/neu.dart';
import 'package:seizure_app/features/circle/widgets/neu_circle_parts.dart';

class AlertDetailSheet extends StatelessWidget {
  const AlertDetailSheet({super.key, required this.alert});

  final AlertDto alert;

  static void show(AlertDto alert) {
    AppBottomSheet.show(
      context: Get.context!,
      builder: (_) => AlertDetailSheet(alert: alert),
    );
  }

  @override
  Widget build(BuildContext context) {
    final hasLocation = alert.latitude != null && alert.longitude != null;
    if (context.design.neumorphic) return _buildNeu(context, hasLocation);

    return AppBottomSheetContent(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: context.ink.withValues(alpha: 0.06),
                ),
                child: Icon(
                  alertIconForType(alert.type),
                  size: 22,
                  color: context.secondaryInk,
                ),
              ),
              const SizedBox(width: Dimensions.twelve),
              Expanded(
                child: Text(
                  alertLabelForType(alert.type),
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: context.ink.withValues(alpha: 0.06),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  alertLabelForStatus(alert.status),
                  style: Theme.of(
                    context,
                  ).textTheme.labelSmall?.copyWith(color: context.secondaryInk),
                ),
              ),
            ],
          ),
          const SizedBox(height: Dimensions.twentyFour),
          _DetailRow(label: 'Sent', value: formatAlertDate(alert.createdAt)),
          if (alert.resolvedAt != null) ...[
            const SizedBox(height: Dimensions.twelve),
            _DetailRow(
              label: alert.status == AlertStatus.cancelled
                  ? 'Cancelled'
                  : 'Resolved',
              value: formatAlertDate(alert.resolvedAt!),
            ),
          ],
          if (alert.message != null && alert.message!.isNotEmpty) ...[
            const SizedBox(height: Dimensions.twelve),
            _DetailRow(label: 'Note', value: alert.message!),
          ],
          if (alert.locationLabel != null &&
              alert.locationLabel!.isNotEmpty) ...[
            const SizedBox(height: Dimensions.twelve),
            _DetailRow(label: 'Location', value: alert.locationLabel!),
          ],
          const SizedBox(height: Dimensions.twentyFour),
          SizedBox(
            height: 180,
            width: double.infinity,
            child: hasLocation
                ? AlertMapWidget(
                    latitude: alert.latitude!,
                    longitude: alert.longitude!,
                  )
                : const AlertMapPlaceholder(),
          ),
          AlertResponsesWidget(
            alertId: alert.id,
            spacingBefore: Dimensions.twentyFour,
          ),
          const SizedBox(height: Dimensions.twentyFour),
        ],
      ),
    );
  }
}

extension on AlertDetailSheet {
  /// Neumorphic: the type in an inset disc beside a 22 bold title and an
  /// inset status tag, the facts in an inset panel, the map in a rounded
  /// well, who responded, and Done as a raised pill.
  Widget _buildNeu(BuildContext context, bool hasLocation) =>
      AppBottomSheetContent(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          spacing: Dimensions.sixteen,
          children: <Widget>[
            Row(
              children: <Widget>[
                SizedBox.square(
                  dimension: 44,
                  child: NeuInset(
                    circle: true,
                    child: Center(
                      child: Icon(
                        alertIconForType(alert.type),
                        size: 22,
                        color: alert.type == AlertType.sos
                            ? context.neuSosInk
                            : context.neuFg,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: Dimensions.twelve),
                Expanded(child: NeuSheetTitle(alertLabelForType(alert.type))),
                const SizedBox(width: Dimensions.eight),
                NeuTag(label: alertLabelForStatus(alert.status)),
              ],
            ),
            NeuPanel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: Dimensions.twelve,
                children: <Widget>[
                  NeuFact(
                    label: 'Sent',
                    value: formatAlertDate(alert.createdAt),
                    valueSize: 15,
                  ),
                  if (alert.resolvedAt != null)
                    NeuFact(
                      label: alert.status == AlertStatus.cancelled
                          ? 'Cancelled'
                          : 'Resolved',
                      value: formatAlertDate(alert.resolvedAt!),
                      valueSize: 15,
                    ),
                  if (alert.message != null && alert.message!.isNotEmpty)
                    NeuFact(
                      label: 'Note',
                      value: alert.message!,
                      valueSize: 15,
                    ),
                  if (alert.locationLabel != null &&
                      alert.locationLabel!.isNotEmpty)
                    NeuFact(
                      label: 'Location',
                      value: alert.locationLabel!,
                      valueSize: 15,
                    ),
                ],
              ),
            ),
            SizedBox(
              height: 180,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(Dimensions.twentyFour),
                child: hasLocation
                    ? AlertMapWidget(
                        latitude: alert.latitude!,
                        longitude: alert.longitude!,
                      )
                    : const NeuInset(
                        radius: Dimensions.twentyFour,
                        child: AlertMapPlaceholder(),
                      ),
              ),
            ),
            AlertResponsesWidget(alertId: alert.id),
            NeuActionPill(
              primary: true,
              label: 'Done',
              size: 17,
              minHeight: 56,
              onPressed: () => Navigator.of(context).pop(),
            ),
          ],
        ),
      );
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 80,
          child: Text(
            label,
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(color: context.secondaryInk),
          ),
        ),
        Expanded(
          child: Text(value, style: Theme.of(context).textTheme.bodySmall),
        ),
      ],
    );
  }
}

IconData alertIconForType(AlertType type) {
  switch (type) {
    case AlertType.sos:
      return Icons.warning_amber_rounded;
    case AlertType.headsUp:
      return Icons.timer_outlined;
    case AlertType.headsUpExpired:
      return Icons.timer_off_outlined;
  }
}

String alertLabelForType(AlertType type) {
  switch (type) {
    case AlertType.sos:
      return 'SOS';
    case AlertType.headsUp:
      return 'Heads Up';
    case AlertType.headsUpExpired:
      return 'Heads Up Expired';
  }
}

String alertLabelForStatus(AlertStatus status) {
  switch (status) {
    case AlertStatus.sent:
      return 'Active';
    case AlertStatus.resolved:
      return 'Resolved';
    case AlertStatus.cancelled:
      return 'Cancelled';
  }
}

String formatAlertDate(DateTime dt) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final date = DateTime(dt.year, dt.month, dt.day);
  final diff = today.difference(date).inDays;
  if (diff == 0) return 'Today, ${_formatTime(dt)}';
  if (diff == 1) return 'Yesterday, ${_formatTime(dt)}';
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  return '${months[dt.month - 1]} ${dt.day}, ${_formatTime(dt)}';
}

String _formatTime(DateTime dt) {
  final raw = dt.hour % 12;
  final h = raw == 0 ? 12 : raw;
  final m = dt.minute.toString().padLeft(2, '0');
  return '$h:$m ${dt.hour >= 12 ? 'PM' : 'AM'}';
}
