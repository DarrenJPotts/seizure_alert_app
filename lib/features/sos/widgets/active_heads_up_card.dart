import 'package:seizure_app/core/themes/app_palette.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:seizure_app/core/constants/dimensions.dart';
import 'package:seizure_app/core/widgets/neu/neu.dart';
import 'package:seizure_app/features/sos/widgets/neu_sos.dart';
import 'package:seizure_app/features/heads_up/view_models/heads_up_view_model.dart';

class ActiveHeadsUpCard extends StatelessWidget {
  const ActiveHeadsUpCard({super.key, required this.vm});

  final HeadsUpViewModel vm;

  /// Neumorphic: a raised card where the board has its "Heads Up" pill,
  /// with the time left, the delivery state and a raised Cancel pill.
  Widget _buildNeu(BuildContext context) => NeuCard(
    padding: const EdgeInsets.fromLTRB(
      Dimensions.twenty,
      Dimensions.eighteen,
      Dimensions.twenty,
      Dimensions.twenty,
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Row(
          children: <Widget>[
            Icon(
              Icons.timer_outlined,
              size: Dimensions.twenty,
              color: context.neuFg,
            ),
            const SizedBox(width: Dimensions.ten),
            Expanded(
              child: Text(
                'Heads Up active',
                style: neuSosText(context, 15, weight: FontWeight.w700),
              ),
            ),
          ],
        ),
        const SizedBox(height: Dimensions.six),
        Obx(
          () => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: Dimensions.four,
            children: <Widget>[
              Text(
                'Expires in ${vm.formattedRemaining()}',
                style: neuSosText(context, 14, weight: FontWeight.w600),
              ),
              Text(
                _deliveryText(vm.delivery.value),
                style: neuSosText(
                  context,
                  13,
                  height: 1.4,
                  color: context.neuMuted,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: Dimensions.fourteen),
        NeuSosPill(
          label: 'Cancel',
          minHeight: 52,
          fontSize: 15,
          onPressed: vm.cancelHeadsUp,
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    if (context.design.neumorphic) return _buildNeu(context);
    return Container(
      padding: const EdgeInsets.all(Dimensions.sixteen),
      decoration: BoxDecoration(
        border: context.designBorder,
        boxShadow: context.designShadows,
        borderRadius: BorderRadius.circular(context.design.cardRadius),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: Dimensions.four,
              children: [
                Text(
                  'Heads Up active',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                Obx(
                  () => Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: Dimensions.four,
                    children: [
                      Text(
                        'Expires in ${vm.formattedRemaining()}',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: context.secondaryInk,
                        ),
                      ),
                      Text(
                        _deliveryText(vm.delivery.value),
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: context.secondaryInk,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: Dimensions.twelve),
          OutlinedButton(
            onPressed: vm.cancelHeadsUp,
            style: OutlinedButton.styleFrom(
              foregroundColor: context.ink,
              side: BorderSide(color: context.ink.withValues(alpha: 0.26)),
              padding: const EdgeInsets.symmetric(
                horizontal: Dimensions.sixteen,
                vertical: Dimensions.eight,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
  }
}

String _deliveryText(HeadsUpDelivery delivery) => switch (delivery) {
  HeadsUpDelivery.unknown =>
    'Delivery could not be confirmed after restart. Check with your circle.',
  HeadsUpDelivery.sending => 'Sending alert…',
  HeadsUpDelivery.delivered =>
    'Alert sent to server. Push notifications may take a moment.',
  HeadsUpDelivery.queued =>
    'Not confirmed by the server yet. This will keep trying; check with your circle after reconnecting.',
  HeadsUpDelivery.failed =>
    'At least one part did not save. Check with your circle before relying on this alert.',
};
