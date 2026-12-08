import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:seizure_app/core/constants/dimensions.dart';
import 'package:seizure_app/core/dtos/watched_person_dto.dart';
import 'package:seizure_app/core/extensions/typed_extensions.dart';
import 'package:seizure_app/core/routes/app_routes.dart';
import 'package:seizure_app/core/services/call_service.dart';
import 'package:seizure_app/core/themes/app_palette.dart';
import 'package:seizure_app/core/widgets/live_indicator.dart';
import 'package:seizure_app/features/caregiver/widgets/caregiver_avatar.dart';
import 'package:seizure_app/features/circle/models/circle_status.dart';

/// Someone this user looks out for, as a card: their status, a call button
/// and, during an SOS, "Open alert". Inverted while an SOS is active so it
/// stands out. Was the watch list's person card; Home shows it with SOS off.
class WatchedPersonCard extends StatelessWidget {
  const WatchedPersonCard({super.key, required this.person, this.onTap});

  final WatchedPersonDto person;

  /// Opens more detail (Home opens Circle). The call and alert buttons keep
  /// their own actions.
  final VoidCallback? onTap;

  bool get _isSos => person.status == WatchedPersonStatus.sos;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final bool inverted = _isSos;
    final Color ink = inverted ? scheme.onInverseSurface : scheme.onSurface;
    final BorderRadius radius = BorderRadius.circular(
      context.design.raisedSurfaces ? context.design.featureRadius : 16,
    );

    return Container(
      decoration: BoxDecoration(
        color: inverted
            ? scheme.inverseSurface
            : context.design.raisedSurfaces
            ? context.cardSurface
            : scheme.surface,
        boxShadow: context.designShadows,
        border: inverted || context.design.neumorphic
            ? null
            : Border.all(color: scheme.outlineVariant),
        borderRadius: radius,
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: radius,
        child: InkWell(
          borderRadius: radius,
          onTap: onTap == null
              ? null
              : () {
                  HapticFeedback.selectionClick();
                  onTap!();
                },
          child: Padding(
            padding: const EdgeInsets.all(Dimensions.eighteen),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    CaregiverAvatar(
                      name: person.ownerName,
                      size: 44,
                      background: inverted
                          ? scheme.onInverseSurface
                          : scheme.inverseSurface,
                      foreground: inverted
                          ? scheme.inverseSurface
                          : scheme.onInverseSurface,
                    ),
                    const SizedBox(width: Dimensions.twelve),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            person.ownerName,
                            style: Theme.of(context).textTheme.titleLarge
                                ?.copyWith(
                                  color: ink,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: -0.2,
                                ),
                          ),
                          const SizedBox(height: Dimensions.three),
                          WatchedStatusLine(person: person, ink: ink),
                        ],
                      ),
                    ),
                    const SizedBox(width: Dimensions.eight),
                    _CallButton(person: person, ink: ink),
                  ],
                ),
                if (_isSos) ...<Widget>[
                  const SizedBox(height: Dimensions.sixteen),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: person.activeAlertId == null
                          ? null
                          : () {
                              HapticFeedback.heavyImpact();
                              openIncomingAlert(person.activeAlertId!);
                            },
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size.fromHeight(52),
                        backgroundColor: scheme.onInverseSurface,
                        disabledBackgroundColor: scheme.onInverseSurface
                            .withValues(alpha: 0.24),
                        foregroundColor: scheme.inverseSurface,
                        disabledForegroundColor: scheme.inverseSurface,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(
                            Dimensions.twelve,
                          ),
                        ),
                      ),
                      child: const Text('Open alert'),
                    ),
                  ),
                ] else if (person.status == WatchedPersonStatus.headsUp &&
                    person.headsUpNote.isNotNullOrEmpty) ...<Widget>[
                  const SizedBox(height: Dimensions.fourteen),
                  HeadsUpNote(note: person.headsUpNote!),
                ] else if (person.daysSinceLastSeizure != null ||
                    person.lastAlertAt != null) ...<Widget>[
                  const SizedBox(height: Dimensions.sixteen),
                  Row(
                    spacing: Dimensions.eight,
                    children: <Widget>[
                      if (person.daysSinceLastSeizure != null)
                        _StatChip(
                          label: 'Since last seizure',
                          value: '${person.daysSinceLastSeizure}d',
                        ),
                      if (person.lastAlertAt != null)
                        _StatChip(
                          label: 'Last alert',
                          value: _relativeShort(person.lastAlertAt!),
                        ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Opens the full-screen alert for someone this user looks out for.
void openIncomingAlert(String alertId) => Get.toNamed<void>(
  AppRoutes.incomingAlert,
  arguments: <String, String>{'alertId': alertId},
);

/// "SOS sent · 2 min ago" (live), "Heads Up sent · 1 h ago", "All clear".
class WatchedStatusLine extends StatelessWidget {
  const WatchedStatusLine({super.key, required this.person, required this.ink});

  final WatchedPersonDto person;
  final Color ink;

  @override
  Widget build(BuildContext context) {
    final TextStyle? style = Theme.of(
      context,
    ).textTheme.bodyMedium?.copyWith(color: ink.withValues(alpha: 0.7));

    if (person.status == WatchedPersonStatus.unknown) {
      return Text('Status not refreshed', style: style);
    }
    switch (person.status) {
      case WatchedPersonStatus.sos:
        return LiveStatusLabel(
          label:
              'SOS sent${person.lastAlertAt == null ? '' : ' · ${relativeTime(person.lastAlertAt!)}'}',
          color: ink,
          indicatorSize: 12,
          gap: Dimensions.six,
          textStyle: style?.copyWith(fontWeight: FontWeight.w600),
        );

      case WatchedPersonStatus.headsUp:
        return Row(
          children: <Widget>[
            Icon(Icons.warning_amber_rounded, size: 15, color: ink),
            const SizedBox(width: Dimensions.six),
            Flexible(
              child: Text(
                'Heads Up sent${person.headsUpAt == null ? '' : ' · ${relativeTime(person.headsUpAt!)}'}',
                style: style,
              ),
            ),
          ],
        );

      case WatchedPersonStatus.unknown:
      case WatchedPersonStatus.monitoring:
        return LiveStatusLabel(
          label: 'All clear',
          color: ink,
          indicatorSize: 12,
          gap: Dimensions.six,
          textStyle: style,
        );
    }
  }
}

/// The note someone wrote with a Heads Up.
class HeadsUpNote extends StatelessWidget {
  const HeadsUpNote({super.key, required this.note});

  final String note;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: Dimensions.fourteen,
        vertical: Dimensions.twelve,
      ),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHigh,
        border: Border(left: BorderSide(color: scheme.onSurface, width: 2)),
        borderRadius: const BorderRadius.horizontal(
          right: Radius.circular(Dimensions.ten),
        ),
      ),
      child: Text(
        '"$note"',
        style: Theme.of(context).textTheme.bodyMedium?.copyWith(height: 1.5),
      ),
    );
  }
}

class _CallButton extends StatelessWidget {
  const _CallButton({required this.person, required this.ink});

  final WatchedPersonDto person;
  final Color ink;

  @override
  Widget build(BuildContext context) {
    final bool canCall = person.ownerPhone != null;
    final Color color = ink.withValues(alpha: canCall ? 1 : 0.25);
    return Semantics(
      button: true,
      enabled: canCall,
      label: 'Call ${person.ownerName}',
      excludeSemantics: true,
      onTap: canCall ? () => CallService.call(person.ownerPhone) : null,
      child: Material(
        color: Colors.transparent,
        shape: CircleBorder(side: BorderSide(color: color, width: 1.5)),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: canCall
              ? () {
                  HapticFeedback.heavyImpact();
                  CallService.call(person.ownerPhone);
                }
              : null,
          child: SizedBox.square(
            dimension: Dimensions.fortyEight,
            child: Icon(Icons.call, size: 20, color: color),
          ),
        ),
      ),
    );
  }
}

class _StatChip extends StatelessWidget {
  const _StatChip({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;

    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(Dimensions.twelve),
        decoration: BoxDecoration(
          color: scheme.surfaceContainerHigh,
          borderRadius: BorderRadius.circular(Dimensions.ten),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              label,
              style: Theme.of(
                context,
              ).textTheme.labelSmall?.copyWith(color: scheme.onSurfaceVariant),
            ),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                value,
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.3,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

String _relativeShort(DateTime at) {
  final Duration since = DateTime.now().difference(at);
  if (since.inHours < 1) return '${since.inMinutes}m';
  if (since.inHours < 24) return '${since.inHours}h';
  return '${since.inDays}d';
}
