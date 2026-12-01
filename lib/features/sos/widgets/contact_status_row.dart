import 'package:seizure_app/core/themes/app_palette.dart';
import 'package:flutter/material.dart';
import 'package:seizure_app/core/constants/dimensions.dart';
import 'package:seizure_app/core/services/call_service.dart';
import 'package:seizure_app/core/widgets/neu/neu.dart';
import 'package:seizure_app/features/sos/widgets/neu_sos.dart';

class ContactStatusRow extends StatelessWidget {
  const ContactStatusRow({
    super.key,
    required this.name,
    required this.phone,
    required this.seen,
    required this.responding,
    this.deliveryStatus,
    this.escalationStage = 0,
  });

  final String name;
  final String phone;
  final bool seen;
  final bool responding;
  final String? deliveryStatus;
  final int escalationStage;

  /// Neumorphic: an inset initials circle that fills with ink once the
  /// contact has seen the alert, the name and status, and a round raised
  /// call button.
  Widget _buildNeu(BuildContext context) {
    final bool active = seen || responding;
    final Widget initials = Center(
      child: Text(
        _initials(name),
        textScaler: TextScaler.noScaling,
        style: neuSosText(
          context,
          13,
          weight: FontWeight.w700,
          color: active ? context.neuBg : context.neuMuted,
        ),
      ),
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: Dimensions.six),
      child: Row(
        children: <Widget>[
          ExcludeSemantics(
            child: SizedBox.square(
              dimension: 40,
              child: active
                  ? DecoratedBox(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: context.neuFg,
                      ),
                      child: initials,
                    )
                  : NeuInset(circle: true, depth: 3, child: initials),
            ),
          ),
          const SizedBox(width: Dimensions.twelve),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  name,
                  style: neuSosText(context, 15, weight: FontWeight.w700),
                ),
                Text(
                  _statusLabel(),
                  style: neuSosText(
                    context,
                    13,
                    weight: responding ? FontWeight.w700 : FontWeight.w400,
                    color: responding ? context.neuFg : context.neuMuted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: Dimensions.eight),
          NeuIconButton(
            icon: Icons.call_outlined,
            tooltip: 'Call $name',
            onPressed: () => CallService.call(phone),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (context.design.neumorphic) return _buildNeu(context);
    final active = seen || responding;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: Dimensions.eight),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: active ? context.ink : context.ink.withValues(alpha: 0.06),
              border: active ? null : context.designBorder,
            ),
            child: Center(
              child: Text(
                _initials(name),
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: active ? context.paper : context.secondaryInk,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
          const SizedBox(width: Dimensions.twelve),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name, style: Theme.of(context).textTheme.bodyMedium),
                Text(
                  _statusLabel(),
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: responding
                        ? context.ink.withValues(alpha: 0.87)
                        : context.secondaryInk,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: () => CallService.call(phone),
            tooltip: 'Call $name',
            icon: Icon(Icons.call_outlined, color: context.ink),
          ),
        ],
      ),
    );
  }

  String _initials(String value) {
    final parts = value.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return '?';
    if (parts.length == 1) return parts[0][0].toUpperCase();
    return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
  }

  String _statusLabel() {
    if (responding) return 'Responding';
    if (seen) return 'Seen';
    if (deliveryStatus == 'deviceOffline') return 'Device unavailable';
    if (deliveryStatus == 'failed') return 'Delivery failed';
    if (deliveryStatus == 'sent' && escalationStage > 0) {
      return 'Reminder sent';
    }
    if (deliveryStatus == 'sent') return 'Alert sent';
    return 'Sending';
  }
}
