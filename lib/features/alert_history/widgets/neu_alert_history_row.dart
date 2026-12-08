import 'package:flutter/material.dart';
import 'package:seizure_app/core/constants/dimensions.dart';
import 'package:seizure_app/core/dtos/alert_dto.dart';
import 'package:seizure_app/core/widgets/neu/neu.dart';
import 'package:seizure_app/features/alert_history/widgets/alert_detail_sheet.dart';
import 'package:seizure_app/features/circle/widgets/neu_circle_parts.dart';

/// One alert in the Neumorphic history (board history rows): the type in an
/// inset disc, what happened in bold, "Sent · Resolved" under it, and the
/// time at the end. A flat row with a soft line under it that sinks when
/// pressed.
class NeuAlertHistoryRow extends StatelessWidget {
  const NeuAlertHistoryRow({
    super.key,
    required this.alert,
    required this.received,
    required this.onTap,
    this.separator = true,
  });

  final AlertDto alert;
  final bool received;
  final VoidCallback onTap;
  final bool separator;

  String get _title {
    final String type = alertLabelForType(alert.type);
    if (!received) return type;
    return alert.ownerName == null ? type : '${alert.ownerName} · $type';
  }

  @override
  Widget build(BuildContext context) {
    final String direction = received ? 'Received' : 'Sent';
    final String status = alertLabelForStatus(alert.status);
    final String when = formatAlertDate(alert.createdAt);
    final bool stacked = MediaQuery.textScalerOf(context).scale(1) > 1.4;
    final Widget time = Text(
      when,
      style: neuText(
        context,
        13,
        weight: FontWeight.w600,
        color: context.neuMuted,
      ),
    );
    return NeuRowButton(
      tile: false,
      separator: separator,
      minHeight: 64,
      semanticsLabel: '$direction: $_title, $when, $status',
      onTap: onTap,
      child: Row(
        children: <Widget>[
          SizedBox.square(
            dimension: 44,
            child: NeuInset(
              circle: true,
              child: Center(
                child: Icon(
                  alertIconForType(alert.type),
                  size: 20,
                  color: alert.type == AlertType.sos
                      ? context.neuSosInk
                      : context.neuFg,
                ),
              ),
            ),
          ),
          const SizedBox(width: Dimensions.twelve),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: Dimensions.two,
              children: <Widget>[
                Text(
                  _title,
                  style: neuText(context, 15, weight: FontWeight.w700),
                ),
                Text(
                  '$direction · $status',
                  style: neuText(context, 13, color: context.neuMuted),
                ),
                if (stacked) time,
              ],
            ),
          ),
          if (!stacked) ...<Widget>[
            const SizedBox(width: Dimensions.twelve),
            time,
          ],
        ],
      ),
    );
  }
}
