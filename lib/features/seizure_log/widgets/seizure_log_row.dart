import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:seizure_app/core/constants/dimensions.dart';
import 'package:seizure_app/core/dtos/seizure_log_dto.dart';
import 'package:seizure_app/core/themes/app_palette.dart';
import 'package:seizure_app/core/widgets/neu/neu.dart';
import 'package:seizure_app/features/seizure_log/widgets/neu_log_parts.dart';

/// One seizure in the Daily log day section: time, type (or "Add details"
/// for an SOS entry not yet completed), length, rescue medication and
/// triggers. Tapping it opens the entry to edit.
class SeizureLogRow extends StatelessWidget {
  const SeizureLogRow({
    super.key,
    required this.log,
    required this.onTap,
    this.sosDraftSeconds,
  });

  final SeizureLogDto log;
  final VoidCallback onTap;

  /// The SOS timer's length when the entry has none of its own yet.
  final int? sosDraftSeconds;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    final String time = MaterialLocalizations.of(context).formatTimeOfDay(
      TimeOfDay.fromDateTime(log.occurredAt.toLocal()),
      alwaysUse24HourFormat: true,
    );
    final String title = logTitle(log);
    final String details = logDetails(log, sosDraftSeconds: sosDraftSeconds);
    final bool stacked = MediaQuery.textScalerOf(context).scale(1) > 1.5;
    return Semantics(
      button: true,
      label:
          'Seizure at $time, ${logSpokenDetails(log, sosDraftSeconds: sosDraftSeconds)}. Edit',
      excludeSemantics: true,
      onTap: onTap,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () {
            HapticFeedback.selectionClick();
            onTap();
          },
          child: Container(
            constraints: const BoxConstraints(minHeight: 64),
            padding: const EdgeInsets.symmetric(
              horizontal: Dimensions.sixteen,
              vertical: Dimensions.ten,
            ),
            decoration: BoxDecoration(
              border: Border(
                top: BorderSide(color: context.ink.withValues(alpha: 0.12)),
              ),
            ),
            child: Builder(
              builder: (BuildContext context) {
                final Widget timeText = Text(
                  time,
                  style: text.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    fontFeatures: const <FontFeature>[
                      FontFeature.tabularFigures(),
                    ],
                  ),
                );
                final Widget body = Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: Dimensions.two,
                  children: <Widget>[
                    // Large text: the time sits above the title.
                    if (stacked) timeText,
                    Wrap(
                      spacing: Dimensions.eight,
                      runSpacing: Dimensions.four,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: <Widget>[
                        Text(
                          title,
                          style: text.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        if (log.alertFired) const FromSosBadge(),
                      ],
                    ),
                    Text(
                      details,
                      style: text.bodySmall?.copyWith(
                        color: context.secondaryInk,
                      ),
                    ),
                  ],
                );
                return Row(
                  spacing: Dimensions.twelve,
                  children: <Widget>[
                    if (!stacked) timeText,
                    Expanded(child: body),
                    Icon(Icons.chevron_right, color: context.secondaryInk),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

/// Neumorphic seizure row (board `NeuDailyLog`): time, type with a From SOS
/// tag, length and details, a chevron. Up to four entries are raised tiles;
/// more are flat rows with soft dividers ([tile] false).
class NeuSeizureLogRow extends StatelessWidget {
  const NeuSeizureLogRow({
    super.key,
    required this.log,
    required this.onTap,
    this.sosDraftSeconds,
    this.tile = true,
    this.divider = false,
  });

  final SeizureLogDto log;
  final VoidCallback onTap;
  final int? sosDraftSeconds;
  final bool tile;

  /// A divider under a flat row.
  final bool divider;

  @override
  Widget build(BuildContext context) {
    final String time = MaterialLocalizations.of(context).formatTimeOfDay(
      TimeOfDay.fromDateTime(log.occurredAt.toLocal()),
      alwaysUse24HourFormat: true,
    );
    final bool stacked = MediaQuery.textScalerOf(context).scale(1) > 1.5;
    final String spoken =
        'Seizure at $time, ${logSpokenDetails(log, sosDraftSeconds: sosDraftSeconds)}. Edit';
    final Widget timeText = Text(
      time,
      style: neuText(context, 15, weight: FontWeight.w700, tabular: true),
    );
    final Widget body = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: Dimensions.three,
      children: <Widget>[
        if (stacked) timeText,
        Wrap(
          spacing: Dimensions.eight,
          runSpacing: Dimensions.four,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: <Widget>[
            Text(
              logTitle(log),
              style: neuText(context, 15, weight: FontWeight.w700),
            ),
            if (log.alertFired) const FromSosBadge(),
          ],
        ),
        Text(
          logDetails(log, sosDraftSeconds: sosDraftSeconds),
          style: neuText(context, 13, color: context.neuMuted),
        ),
      ],
    );
    final Widget row = ExcludeSemantics(
      child: Row(
        spacing: Dimensions.twelve,
        children: <Widget>[
          if (!stacked) timeText,
          Expanded(child: body),
          Icon(Icons.chevron_right, size: 18, color: context.neuFg),
        ],
      ),
    );
    if (tile) {
      return NeuPressable(
        radius: Dimensions.sixteen,
        minHeight: 64,
        semanticLabel: spoken,
        padding: const EdgeInsets.symmetric(
          horizontal: Dimensions.fourteen,
          vertical: Dimensions.ten,
        ),
        onTap: onTap,
        child: Align(alignment: AlignmentDirectional.centerStart, child: row),
      );
    }
    return Semantics(
      button: true,
      label: spoken,
      excludeSemantics: true,
      onTap: onTap,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        child: Container(
          constraints: const BoxConstraints(minHeight: 64),
          padding: const EdgeInsets.symmetric(
            horizontal: Dimensions.four,
            vertical: Dimensions.ten,
          ),
          decoration: divider
              ? BoxDecoration(
                  border: Border(bottom: BorderSide(color: context.neuTrack)),
                )
              : null,
          child: row,
        ),
      ),
    );
  }
}

/// Marks an entry the SOS wrote.
class FromSosBadge extends StatelessWidget {
  const FromSosBadge({super.key});

  @override
  Widget build(BuildContext context) => context.design.neumorphic
      // Board: an inset pill with the SOS diamond.
      ? NeuInset(
          radius: Dimensions.circular,
          depth: 2,
          padding: const EdgeInsets.symmetric(
            horizontal: Dimensions.ten,
            vertical: Dimensions.three,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: Dimensions.six,
            children: <Widget>[
              const SosDiamond(),
              Text(
                'From SOS',
                style: neuText(
                  context,
                  11,
                  weight: FontWeight.w700,
                  letterSpacing: 0.44,
                ),
              ),
            ],
          ),
        )
      : Container(
          padding: const EdgeInsets.symmetric(
            horizontal: Dimensions.eight,
            vertical: Dimensions.two,
          ),
          decoration: BoxDecoration(
            border: Border.all(color: context.ink),
            borderRadius: BorderRadius.circular(Dimensions.circular),
          ),
          child: Text(
            'FROM SOS',
            style: Theme.of(
              context,
            ).textTheme.labelSmall?.copyWith(fontWeight: FontWeight.w700),
          ),
        );
}

/// The entry's type; "Add details" for an SOS entry with nothing added yet.
String logTitle(SeizureLogDto log) {
  final String? type = log.seizureType?.trim();
  if (type != null && type.isNotEmpty) return type;
  return log.alertFired ? 'Add details' : 'Seizure';
}

/// 102 seconds as "1:42".
String formatLogClock(int seconds) =>
    '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';

/// "1:42 · rescue med · Stress" under the entry's title.
String logDetails(SeizureLogDto log, {int? sosDraftSeconds}) {
  final int? seconds = log.durationSeconds;
  final String? trigger = log.trigger?.trim();
  return <String>[
    if (seconds != null && seconds > 0)
      formatLogClock(seconds)
    else if (sosDraftSeconds != null)
      'SOS timer ${formatLogClock(sosDraftSeconds)}'
    else
      'Length not recorded',
    if (log.rescueMedicationUsed) 'rescue med',
    if (trigger != null && trigger.isNotEmpty) trigger,
  ].join(' · ');
}

String logSpokenDetails(SeizureLogDto log, {int? sosDraftSeconds}) {
  final int? seconds = log.durationSeconds;
  String spoken(int s) =>
      '${s ~/ 60} ${s ~/ 60 == 1 ? 'minute' : 'minutes'} ${s % 60} seconds';
  final String? type = log.seizureType?.trim();
  final String? trigger = log.trigger?.trim();
  return <String>[
    if (seconds != null && seconds > 0)
      spoken(seconds)
    else if (sosDraftSeconds != null)
      'SOS timer ${spoken(sosDraftSeconds)}'
    else
      'length not recorded',
    if (type != null && type.isNotEmpty) type,
    if (log.rescueMedicationUsed) 'rescue medication used',
    if (trigger != null && trigger.isNotEmpty) 'triggers $trigger',
    if (log.alertFired) 'from SOS',
  ].join(', ');
}

String formatLogDate(DateTime at, {DateTime? now}) {
  final DateTime reference = now ?? DateTime.now();
  final DateTime today = DateTime(
    reference.year,
    reference.month,
    reference.day,
  );
  final DateTime date = DateTime(at.year, at.month, at.day);
  final int days = today.difference(date).inDays;
  final String time = _formatTime(at);

  if (days == 0) return 'Today, $time';
  if (days == 1) return 'Yesterday, $time';
  return '${_monthAbbreviations[at.month - 1]} ${at.day}, $time';
}

String logSubtitle(SeizureLogDto log) {
  final List<String> parts = <String>[];

  final int? seconds = log.durationSeconds;
  if (seconds != null && seconds > 0) {
    parts.add(formatLogDuration(seconds));
  }

  final String? location = log.location;
  if (location != null && location.trim().isNotEmpty) {
    parts.add(location.trim());
  }

  final String? type = log.seizureType;
  if (type != null && type.trim().isNotEmpty) {
    parts.add(type.trim());
  }

  final String? severity = log.severity;
  if (severity != null && severity.trim().isNotEmpty) {
    parts.add(severity.trim());
  }

  return parts.isEmpty ? 'No details recorded' : parts.join(' · ');
}

String formatLogDuration(int totalSeconds) {
  final int minutes = totalSeconds ~/ 60;
  final int seconds = totalSeconds % 60;
  if (minutes == 0) return '~${seconds}s';
  if (seconds == 0) return '~${minutes}m';
  return '~${minutes}m ${seconds}s';
}

String formatLogMonth(DateTime at, {DateTime? now}) {
  final DateTime reference = now ?? DateTime.now();
  if (at.year == reference.year && at.month == reference.month) {
    return 'This month';
  }
  if (at.year == reference.year) return _monthNames[at.month - 1];
  return '${_monthNames[at.month - 1]} ${at.year}';
}

String _formatTime(DateTime at) {
  final int raw = at.hour % 12;
  final int hour = raw == 0 ? 12 : raw;
  final String minute = at.minute.toString().padLeft(2, '0');
  return '$hour:$minute ${at.hour >= 12 ? 'PM' : 'AM'}';
}

const List<String> _monthAbbreviations = <String>[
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

const List<String> _monthNames = <String>[
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];
