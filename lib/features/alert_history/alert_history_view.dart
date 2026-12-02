import 'package:seizure_app/core/widgets/app_loader.dart';
import 'package:seizure_app/core/themes/app_palette.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:seizure_app/core/constants/dimensions.dart';
import 'package:seizure_app/core/enums/generic_screen_states.dart';
import 'package:seizure_app/features/alert_history/view_models/alert_history_view_model.dart';
import 'package:seizure_app/features/alert_history/widgets/alert_detail_sheet.dart';
import 'package:seizure_app/features/alert_history/widgets/alert_history_card.dart';
import 'package:seizure_app/features/alert_history/widgets/neu_alert_history_row.dart';
import 'package:seizure_app/core/widgets/neu/neu.dart';
import 'package:seizure_app/features/circle/widgets/neu_circle_parts.dart';
import 'package:seizure_app/features/circle/widgets/watched_person_card.dart';

/// Alert history, opened from the SOS tab (and from notifications that
/// point at it): alerts this user sent and alerts received from people they
/// look out for, in one list, each marked Sent or Received. A received alert
/// opens its full alert screen; a sent one opens its details.
class AlertHistoryView extends GetView<AlertHistoryViewModel> {
  const AlertHistoryView({super.key});

  @override
  Widget build(BuildContext context) =>
      context.design.neumorphic ? _buildNeu(context) : _buildDotMatrix(context);

  void _open(AlertHistoryEntry entry) => entry.received
      ? openIncomingAlert(entry.alert.id)
      : AlertDetailSheet.show(entry.alert);

  /// Neumorphic (board alert history): a round back button and the title,
  /// then the alerts as flat rows in one raised card; empty and failed
  /// states as raised message cards with a way forward.
  Widget _buildNeu(BuildContext context) => Scaffold(
    backgroundColor: context.neuBg,
    body: SafeArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          const Padding(
            padding: EdgeInsets.fromLTRB(
              Dimensions.twenty,
              Dimensions.eight,
              Dimensions.twenty,
              Dimensions.twelve,
            ),
            child: NeuBackHeader(title: 'Alert history'),
          ),
          Expanded(
            child: Obx(() {
              final GenericScreenStates state = controller.screenState.value;
              if (state == GenericScreenStates.loading ||
                  state == GenericScreenStates.initial) {
                return const NeuLoading();
              }
              final List<AlertHistoryEntry> entries = controller.entries
                  .toList();
              final bool partial = controller.partial.value;
              return RefreshIndicator(
                onRefresh: controller.reload,
                color: context.neuFg,
                backgroundColor: context.neuBg,
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(
                    Dimensions.twenty,
                    Dimensions.eight,
                    Dimensions.twenty,
                    Dimensions.twentyFour,
                  ),
                  children: <Widget>[
                    if (state == GenericScreenStates.error)
                      NeuMessageCard(
                        title: 'Could not load alert history',
                        detail: 'Check your connection and try again.',
                        action: NeuActionPill(
                          label: 'Try again',
                          weight: FontWeight.w600,
                          onPressed: controller.reload,
                        ),
                      )
                    else if (state == GenericScreenStates.empty)
                      NeuMessageCard(
                        title: 'No alerts sent or received yet',
                        detail: null,
                        action: NeuActionPill(
                          label: 'Refresh',
                          weight: FontWeight.w600,
                          onPressed: controller.reload,
                        ),
                      )
                    else ...<Widget>[
                      if (partial) ...<Widget>[
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: Dimensions.four,
                          ),
                          child: Text(
                            'Some alerts could not be loaded. Pull down to '
                            'try again.',
                            style: neuText(
                              context,
                              13,
                              color: context.neuMuted,
                              height: 1.45,
                            ),
                          ),
                        ),
                        const SizedBox(height: Dimensions.sixteen),
                      ],
                      NeuCard(
                        padding: const EdgeInsets.symmetric(
                          horizontal: Dimensions.sixteen,
                          vertical: Dimensions.four,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: <Widget>[
                            for (int i = 0; i < entries.length; i++)
                              NeuAlertHistoryRow(
                                alert: entries[i].alert,
                                received: entries[i].received,
                                separator: i < entries.length - 1,
                                onTap: () => _open(entries[i]),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              );
            }),
          ),
        ],
      ),
    ),
  );

  Widget _buildDotMatrix(BuildContext context) => Scaffold(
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
    body: SafeArea(
      top: false,
      child: Obx(() {
        final GenericScreenStates state = controller.screenState.value;

        if (state == GenericScreenStates.loading ||
            state == GenericScreenStates.initial) {
          return Center(child: AppLoader());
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
            separatorBuilder: (_, _) =>
                const SizedBox(height: Dimensions.twelve),
            itemBuilder: (BuildContext context, int index) {
              if (partial && index == 0) {
                return Text(
                  'Some alerts could not be loaded. Pull down to try again.',
                  style: Theme.of(
                    context,
                  ).textTheme.bodySmall?.copyWith(color: context.secondaryInk),
                );
              }
              final AlertHistoryEntry entry =
                  entries[index - (partial ? 1 : 0)];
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
    ),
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
