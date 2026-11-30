import 'package:seizure_app/core/themes/app_palette.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:seizure_app/core/constants/dimensions.dart';
import 'package:seizure_app/core/enums/generic_screen_states.dart';
import 'package:seizure_app/features/alert_history/view_models/alert_history_view_model.dart';
import 'package:seizure_app/features/alert_history/widgets/alert_detail_sheet.dart';
import 'package:seizure_app/features/alert_history/widgets/alert_history_card.dart';
import 'package:seizure_app/features/circle/widgets/watched_person_card.dart';

/// Alert history, opened from the SOS tab (and from notifications that
/// point at it): alerts this user sent and alerts received from people they
/// look out for, in one list, each marked Sent or Received. A received alert
/// opens its full alert screen; a sent one opens its details.
class AlertHistoryView extends GetView<AlertHistoryViewModel> {
  const AlertHistoryView({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: context.paper,
    appBar: AppBar(
      title: Text(
        'Alert history',
        style: Theme.of(context).textTheme.titleMedium,
      ),
      backgroundColor: context.paper,
      elevation: 0,
      foregroundColor: context.ink,
      centerTitle: false,
    ),
    body: Obx(() {
      final GenericScreenStates state = controller.screenState.value;

      if (state == GenericScreenStates.loading ||
          state == GenericScreenStates.initial) {
        return Center(child: CircularProgressIndicator(color: context.ink));
      }

      if (state == GenericScreenStates.error) {
        return _Message(
          icon: Icons.error_outline,
          text: 'Could not load alert history',
          action: OutlinedButton(
            onPressed: controller.reload,
            child: const Text('Try again'),
          ),
        );
      }

      if (state == GenericScreenStates.empty) {
        return _Message(
          icon: Icons.notifications_none_outlined,
          text: 'No alerts sent or received yet',
          action: TextButton(
            onPressed: controller.reload,
            child: const Text('Refresh'),
          ),
        );
      }

      final List<AlertHistoryEntry> entries = controller.entries.toList();
      final bool partial = controller.partial.value;
      return RefreshIndicator(
        onRefresh: controller.reload,
        child: ListView.separated(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(Dimensions.twentyFour),
          itemCount: entries.length + (partial ? 1 : 0),
          separatorBuilder: (_, _) => const SizedBox(height: Dimensions.twelve),
          itemBuilder: (BuildContext context, int index) {
            if (partial && index == 0) {
              return Text(
                'Some alerts could not be loaded. Pull down to try again.',
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(color: context.secondaryInk),
              );
            }
            final AlertHistoryEntry entry = entries[index - (partial ? 1 : 0)];
            return AlertHistoryCard(
              alert: entry.alert,
              received: entry.received,
              onTap: () => entry.received
                  ? openIncomingAlert(entry.alert.id)
                  : AlertDetailSheet.show(entry.alert),
            );
          },
        ),
      );
    }),
  );
}

class _Message extends StatelessWidget {
  const _Message({required this.icon, required this.text, this.action});

  final IconData icon;
  final String text;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(Dimensions.twentyFour),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: Dimensions.twelve,
        children: <Widget>[
          Icon(icon, size: 48, color: context.ink.withValues(alpha: 0.26)),
          Text(
            text,
            textAlign: TextAlign.center,
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(color: context.secondaryInk),
          ),
          ?action,
        ],
      ),
    ),
  );
}
