import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/constants/dimensions.dart';
import '../../../core/dtos/cycle_tracking_dto.dart';
import '../../../core/dtos/daily_log_dto.dart';
import '../../../core/dtos/seizure_log_dto.dart';
import '../../../core/themes/app_palette.dart';
import '../../../core/widgets/neu/neu.dart';
import '../../../core/widgets/neu_well.dart';
import '../../seizure_log/widgets/neu_log_parts.dart';
import '../../analytics/models/month_summary.dart';
import 'day_markers.dart';

/// The Month view: the month's logged seizures, average length and rescue
/// medication, then a calendar with the same markers as the week strip.
/// The stats are always for the month on screen.
class DailyMonthCalendar extends StatelessWidget {
  const DailyMonthCalendar({
    super.key,
    required this.month,
    required this.selectedDate,
    required this.today,
    required this.logs,
    required this.onSelect,
    this.checkInDates = const <DateTime>{},
    this.cycleEntries = const <CycleEntryDto>[],
    this.onPrevious,
    this.onNext,
  });

  final DateTime month;
  final DateTime selectedDate;
  final DateTime today;
  final List<SeizureLogDto> logs;
  final Set<DateTime> checkInDates;
  final List<CycleEntryDto> cycleEntries;
  final ValueChanged<DateTime> onSelect;
  final VoidCallback? onPrevious;
  final VoidCallback? onNext;

  static const List<String> _months = <String>[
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

  @override
  Widget build(BuildContext context) {
    final MonthSummary summary = MonthSummary(logs, month);
    final String title = '${_months[month.month - 1]} ${month.year}';
    if (context.design.neumorphic) {
      return _NeuMonth(
        calendar: this,
        summary: summary,
        title: title,
        range:
            '1–${summary.end.day} ${_months[month.month - 1].substring(0, 3)}',
      );
    }
    final TextTheme text = Theme.of(context).textTheme;
    return Semantics(
      container: true,
      label: title,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: Dimensions.four,
          vertical: Dimensions.twelve,
        ),
        decoration: BoxDecoration(
          color: context.cardSurface,
          border: context.designBorder,
          boxShadow: context.designShadows,
          borderRadius: BorderRadius.circular(context.design.cardRadius),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: Dimensions.twelve,
          children: <Widget>[
            Row(
              children: <Widget>[
                IconButton(
                  tooltip: 'Previous month',
                  onPressed: onPrevious == null
                      ? null
                      : () {
                          HapticFeedback.selectionClick();
                          onPrevious!();
                        },
                  icon: const Icon(Icons.chevron_left),
                ),
                Expanded(
                  child: Column(
                    children: <Widget>[
                      Semantics(
                        header: true,
                        child: Text(
                          title,
                          textAlign: TextAlign.center,
                          style: text.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      Text(
                        '1–${summary.end.day} ${_months[month.month - 1].substring(0, 3)}'
                            .toUpperCase(),
                        textAlign: TextAlign.center,
                        style: text.labelSmall?.copyWith(
                          color: context.secondaryInk,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Next month',
                  onPressed: onNext == null
                      ? null
                      : () {
                          HapticFeedback.selectionClick();
                          onNext!();
                        },
                  icon: const Icon(Icons.chevron_right),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: Dimensions.twelve,
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: Dimensions.eight,
                children: <Widget>[
                  _Stat(
                    key: const ValueKey('month-stat-seizures'),
                    value: '${summary.count}',
                    label: summary.count == 1 ? 'seizure' : 'seizures',
                  ),
                  _Stat(
                    key: const ValueKey('month-stat-average'),
                    value: summary.averageSeconds == null
                        ? '–'
                        : MonthSummary.clock(summary.averageSeconds!),
                    label: 'avg length',
                    semanticValue: summary.averageSeconds == null
                        ? 'not recorded'
                        : '${summary.averageSeconds! ~/ 60} minutes ${summary.averageSeconds! % 60} seconds',
                  ),
                  _Stat(
                    key: const ValueKey('month-stat-rescue'),
                    value: '${summary.rescueCount}',
                    label: 'rescue med',
                    semanticValue:
                        '${summary.rescueCount} with rescue medication',
                  ),
                ],
              ),
            ),
            _Grid(
              month: month,
              selectedDate: selectedDate,
              today: today,
              counts: summary.countsByDay,
              checkInDates: checkInDates,
              cycleEntries: cycleEntries,
              onSelect: onSelect,
            ),
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: Dimensions.twelve,
              ),
              child: ExcludeSemantics(
                child: Wrap(
                  spacing: Dimensions.sixteen,
                  runSpacing: Dimensions.four,
                  children: <Widget>[
                    _Legend(
                      marker: DayMarkers(
                        seizure: true,
                        checkIn: false,
                        color: context.ink,
                      ),
                      label: 'Seizure',
                    ),
                    _Legend(
                      marker: DayMarkers(
                        seizure: false,
                        checkIn: true,
                        color: context.ink,
                      ),
                      label: 'Check-in',
                    ),
                    if (cycleEntries.isNotEmpty)
                      _Legend(
                        marker: Container(
                          width: Dimensions.twelve,
                          height: Dimensions.three,
                          color: context.ink,
                        ),
                        label: 'Period',
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({
    super.key,
    required this.value,
    required this.label,
    this.semanticValue,
  });
  final String value;
  final String label;
  final String? semanticValue;

  @override
  Widget build(BuildContext context) => Expanded(
    child: Semantics(
      label: '${semanticValue ?? value} $label',
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: Dimensions.two,
        children: <Widget>[
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: Text(
              value,
              textScaler: MediaQuery.textScalerOf(
                context,
              ).clamp(maxScaleFactor: 1.5),
              style: context.design.displayFace(
                TextStyle(
                  fontSize: 30,
                  fontWeight: FontWeight.w700,
                  height: 1,
                  color: context.ink,
                ),
              ),
            ),
          ),
          Text(
            label,
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(color: context.secondaryInk),
          ),
        ],
      ),
    ),
  );
}

class _Legend extends StatelessWidget {
  const _Legend({required this.marker, required this.label});
  final Widget marker;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    spacing: Dimensions.six,
    children: <Widget>[
      marker,
      Flexible(
        child: Text(
          label,
          style: Theme.of(
            context,
          ).textTheme.bodySmall?.copyWith(color: context.secondaryInk),
        ),
      ),
    ],
  );
}

class _Grid extends StatelessWidget {
  const _Grid({
    required this.month,
    required this.selectedDate,
    required this.today,
    required this.counts,
    required this.checkInDates,
    required this.cycleEntries,
    required this.onSelect,
  });
  final DateTime month, selectedDate, today;
  final Map<int, int> counts;
  final Set<DateTime> checkInDates;
  final List<CycleEntryDto> cycleEntries;
  final ValueChanged<DateTime> onSelect;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (BuildContext context, BoxConstraints constraints) {
      final TextScaler scaler = MediaQuery.textScalerOf(context);
      final TextStyle numberStyle = Theme.of(
        context,
      ).textTheme.bodyMedium!.copyWith(fontWeight: FontWeight.w600, height: 1);
      final TextStyle headStyle = Theme.of(context).textTheme.labelSmall!;
      final TextPainter painter = TextPainter(
        text: TextSpan(text: '28', style: numberStyle),
        textDirection: Directionality.of(context),
        textScaler: scaler,
      )..layout();
      final Size number = painter.size;
      painter.dispose();
      final double minWidth = math.max(
        DayMarkers.minCellWidth,
        number.width + Dimensions.twelve,
      );
      final double width = math.max(minWidth, constraints.maxWidth / 7);
      final double height = math.max(
        Dimensions.fortyEight,
        number.height + DayMarkers.size + Dimensions.four + Dimensions.sixteen,
      );
      final int leading = DateTime(month.year, month.month).weekday - 1;
      final int days = DateTime(month.year, month.month + 1, 0).day;
      final int rows = ((leading + days) / 7).ceil();
      final DateTime todayDate = dailyDate(today);
      final DateTime selected = dailyDate(selectedDate);
      final Widget grid = SizedBox(
        width: width * 7,
        child: Column(
          children: <Widget>[
            ExcludeSemantics(
              child: Row(
                children: <Widget>[
                  for (final String d in const <String>[
                    'M',
                    'T',
                    'W',
                    'T',
                    'F',
                    'S',
                    'S',
                  ])
                    SizedBox(
                      width: width,
                      child: Text(
                        d,
                        textAlign: TextAlign.center,
                        style: headStyle.copyWith(color: context.secondaryInk),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: Dimensions.four),
            for (int row = 0; row < rows; row++)
              Row(
                children: <Widget>[
                  for (int col = 0; col < 7; col++)
                    Builder(
                      builder: (BuildContext context) {
                        final int day = row * 7 + col - leading + 1;
                        if (day < 1 || day > days) {
                          return SizedBox(width: width, height: height);
                        }
                        final DateTime date = DateTime(
                          month.year,
                          month.month,
                          day,
                        );
                        return _MonthCell(
                          date: date,
                          width: width,
                          height: height,
                          selected: date == selected,
                          future: date.isAfter(todayDate),
                          seizures: counts[day] ?? 0,
                          checkIn: checkInDates.contains(date),
                          period: cycleEntries.any(
                            (CycleEntryDto e) => e.contains(date, today),
                          ),
                          style: numberStyle,
                          onSelect: onSelect,
                        );
                      },
                    ),
                ],
              ),
          ],
        ),
      );
      if (width * 7 <= constraints.maxWidth + 0.01) return grid;
      return SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: grid,
      );
    },
  );
}

class _MonthCell extends StatelessWidget {
  const _MonthCell({
    required this.date,
    required this.width,
    required this.height,
    required this.selected,
    required this.future,
    required this.seizures,
    required this.checkIn,
    required this.period,
    required this.style,
    required this.onSelect,
  });
  final DateTime date;
  final double width, height;
  final bool selected, future, checkIn, period;
  final int seizures;
  final TextStyle style;
  final ValueChanged<DateTime> onSelect;

  @override
  Widget build(BuildContext context) {
    final Color foreground = selected
        ? context.paper
        : context.ink.withValues(alpha: future ? 0.38 : 1);
    final BorderRadius radius = BorderRadius.circular(Dimensions.fourteen);
    final String label = dayCellLabel(
      MaterialLocalizations.of(context).formatFullDate(date),
      seizures: seizures,
      checkIn: checkIn,
    );
    void tap() {
      HapticFeedback.selectionClick();
      onSelect(date);
    }

    return Semantics(
      button: true,
      selected: selected,
      enabled: !future,
      label: period ? '$label, period or spotting recorded' : label,
      excludeSemantics: true,
      onTap: future ? null : tap,
      child: SizedBox(
        width: width,
        height: height,
        child: Padding(
          padding: const EdgeInsets.all(Dimensions.two),
          child: AnimatedContainer(
            duration: MediaQuery.disableAnimationsOf(context)
                ? Duration.zero
                : const Duration(milliseconds: 150),
            curve: Curves.easeInOut,
            decoration: BoxDecoration(
              color: selected ? context.ink : Colors.transparent,
              borderRadius: radius,
            ),
            child: Material(
              color: Colors.transparent,
              borderRadius: radius,
              child: InkWell(
                borderRadius: radius,
                onTap: future ? null : tap,
                child: Stack(
                  children: <Widget>[
                    Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        spacing: Dimensions.four,
                        children: <Widget>[
                          Text(
                            '${date.day}',
                            style: style.copyWith(color: foreground),
                          ),
                          DayMarkers(
                            seizure: seizures > 0,
                            checkIn: checkIn,
                            color: foreground,
                          ),
                        ],
                      ),
                    ),
                    if (period)
                      Positioned(
                        left: Dimensions.ten,
                        right: Dimensions.ten,
                        bottom: Dimensions.two,
                        child: Container(
                          height: Dimensions.two,
                          color: foreground,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Neumorphic Month (board `NeuDailyLog`, Month): a raised card with the
/// month title and range, previous / next round buttons, the month's three
/// numbers, then a calendar of pill cells; the chosen day sits inset.
class _NeuMonth extends StatelessWidget {
  const _NeuMonth({
    required this.calendar,
    required this.summary,
    required this.title,
    required this.range,
  });

  final DailyMonthCalendar calendar;
  final MonthSummary summary;
  final String title;
  final String range;

  @override
  Widget build(BuildContext context) {
    final Map<int, int> sos = <int, int>{};
    for (final SeizureLogDto log in summary.current) {
      if (!log.alertFired) continue;
      sos.update(log.occurredAt.toLocal().day, (n) => n + 1, ifAbsent: () => 1);
    }
    return Semantics(
      container: true,
      label: title,
      explicitChildNodes: true,
      child: NeuCard(
        padding: const EdgeInsets.symmetric(
          horizontal: Dimensions.twelve,
          vertical: Dimensions.sixteen,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: Dimensions.fourteen,
          children: <Widget>[
            Padding(
              padding: const EdgeInsetsDirectional.only(start: Dimensions.four),
              child: Row(
                spacing: Dimensions.eight,
                children: <Widget>[
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: Dimensions.two,
                      children: <Widget>[
                        Semantics(
                          header: true,
                          child: Text(
                            title,
                            style: neuText(
                              context,
                              17,
                              weight: FontWeight.w700,
                            ),
                          ),
                        ),
                        Text(
                          range,
                          style: neuText(
                            context,
                            12,
                            weight: FontWeight.w600,
                            color: context.neuFaint,
                          ),
                        ),
                      ],
                    ),
                  ),
                  NeuIconButton(
                    icon: Icons.chevron_left,
                    tooltip: 'Previous month',
                    onPressed: calendar.onPrevious,
                  ),
                  NeuIconButton(
                    icon: Icons.chevron_right,
                    tooltip: 'Next month',
                    onPressed: calendar.onNext,
                  ),
                ],
              ),
            ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: Dimensions.ten,
              children: <Widget>[
                _NeuStat(
                  key: const ValueKey('month-stat-seizures'),
                  value: '${summary.count}',
                  label: summary.count == 1 ? 'seizure' : 'seizures',
                ),
                _NeuStat(
                  key: const ValueKey('month-stat-average'),
                  value: summary.averageSeconds == null
                      ? '–'
                      : MonthSummary.clock(summary.averageSeconds!),
                  label: 'avg length',
                  semanticValue: summary.averageSeconds == null
                      ? 'not recorded'
                      : '${summary.averageSeconds! ~/ 60} minutes ${summary.averageSeconds! % 60} seconds',
                ),
                _NeuStat(
                  key: const ValueKey('month-stat-rescue'),
                  value: '${summary.rescueCount}',
                  label: 'rescue med',
                  semanticValue:
                      '${summary.rescueCount} with rescue medication',
                ),
              ],
            ),
            _NeuGrid(calendar: calendar, counts: summary.countsByDay, sos: sos),
            NeuMarkerLegend(period: calendar.cycleEntries.isNotEmpty),
          ],
        ),
      ),
    );
  }
}

class _NeuStat extends StatelessWidget {
  const _NeuStat({
    super.key,
    required this.value,
    required this.label,
    this.semanticValue,
  });
  final String value;
  final String label;
  final String? semanticValue;

  @override
  Widget build(BuildContext context) => Expanded(
    child: Semantics(
      label: '${semanticValue ?? value} $label',
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.all(Dimensions.four),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: Dimensions.four,
          children: <Widget>[
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: AlignmentDirectional.centerStart,
              child: Text(
                value,
                textScaler: MediaQuery.textScalerOf(
                  context,
                ).clamp(maxScaleFactor: 1.5),
                style: neuText(
                  context,
                  26,
                  weight: FontWeight.w700,
                  height: 1,
                  tabular: true,
                ),
              ),
            ),
            Text(label, style: neuText(context, 12, color: context.neuMuted)),
          ],
        ),
      ),
    ),
  );
}

class _NeuGrid extends StatelessWidget {
  const _NeuGrid({
    required this.calendar,
    required this.counts,
    required this.sos,
  });

  final DailyMonthCalendar calendar;
  final Map<int, int> counts;
  final Map<int, int> sos;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (BuildContext context, BoxConstraints constraints) {
      const double gap = Dimensions.two;
      final TextScaler scaler = MediaQuery.textScalerOf(context);
      final TextStyle numberStyle = neuText(
        context,
        14,
        weight: FontWeight.w700,
        height: 1,
      );
      final TextPainter painter = TextPainter(
        text: TextSpan(text: '28', style: numberStyle),
        textDirection: Directionality.of(context),
        textScaler: scaler,
      )..layout();
      final Size number = painter.size;
      painter.dispose();
      final double width = math.max(
        number.width + Dimensions.twelve,
        (constraints.maxWidth - gap * 6) / 7,
      );
      final double height = math.max(
        Dimensions.fortyEight,
        number.height + 7 + Dimensions.three + Dimensions.sixteen,
      );
      final DateTime month = calendar.month;
      final int leading = DateTime(month.year, month.month).weekday - 1;
      final int days = DateTime(month.year, month.month + 1, 0).day;
      final int rows = ((leading + days) / 7).ceil();
      final DateTime todayDate = dailyDate(calendar.today);
      final DateTime selected = dailyDate(calendar.selectedDate);
      final Widget grid = SizedBox(
        width: width * 7 + gap * 6,
        child: Column(
          spacing: gap,
          children: <Widget>[
            ExcludeSemantics(
              child: Row(
                spacing: gap,
                children: <Widget>[
                  for (final String d in const <String>[
                    'M',
                    'T',
                    'W',
                    'T',
                    'F',
                    'S',
                    'S',
                  ])
                    SizedBox(
                      width: width,
                      child: Text(
                        d,
                        textAlign: TextAlign.center,
                        style: neuText(
                          context,
                          11,
                          weight: FontWeight.w700,
                          color: context.neuFaint,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            for (int row = 0; row < rows; row++)
              Row(
                spacing: gap,
                children: <Widget>[
                  for (int col = 0; col < 7; col++)
                    Builder(
                      builder: (BuildContext context) {
                        final int day = row * 7 + col - leading + 1;
                        if (day < 1 || day > days) {
                          return SizedBox(width: width, height: height);
                        }
                        final DateTime date = DateTime(
                          month.year,
                          month.month,
                          day,
                        );
                        return _NeuMonthCell(
                          date: date,
                          width: width,
                          height: height,
                          selected: date == selected,
                          future: date.isAfter(todayDate),
                          seizures: counts[day] ?? 0,
                          sos: sos[day] ?? 0,
                          checkIn: calendar.checkInDates.contains(date),
                          period: calendar.cycleEntries.any(
                            (CycleEntryDto e) =>
                                e.contains(date, calendar.today),
                          ),
                          onSelect: calendar.onSelect,
                        );
                      },
                    ),
                ],
              ),
          ],
        ),
      );
      if (width * 7 + gap * 6 <= constraints.maxWidth + 0.01) return grid;
      return SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: grid,
      );
    },
  );
}

class _NeuMonthCell extends StatelessWidget {
  const _NeuMonthCell({
    required this.date,
    required this.width,
    required this.height,
    required this.selected,
    required this.future,
    required this.seizures,
    required this.sos,
    required this.checkIn,
    required this.period,
    required this.onSelect,
  });
  final DateTime date;
  final double width, height;
  final bool selected, future, checkIn, period;
  final int seizures, sos;
  final ValueChanged<DateTime> onSelect;

  @override
  Widget build(BuildContext context) {
    final Color ink = future ? context.neuFaint : context.neuFg;
    final String label = dayCellLabel(
      MaterialLocalizations.of(context).formatFullDate(date),
      seizures: seizures,
      checkIn: checkIn,
      sos: sos,
    );
    void tap() {
      HapticFeedback.selectionClick();
      onSelect(date);
    }

    final Widget content = SizedBox(
      width: width,
      height: height,
      child: Stack(
        children: <Widget>[
          Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              spacing: Dimensions.three,
              children: <Widget>[
                Text(
                  '${date.day}',
                  style: neuText(
                    context,
                    14,
                    weight: selected ? FontWeight.w700 : FontWeight.w500,
                    height: 1,
                    color: ink,
                  ),
                ),
                NeuDayMarkers(
                  seizure: seizures - sos > 0,
                  sos: sos > 0,
                  checkIn: checkIn,
                  color: ink,
                ),
              ],
            ),
          ),
          if (period)
            Positioned(
              left: Dimensions.twelve,
              right: Dimensions.twelve,
              bottom: Dimensions.four,
              child: Container(height: Dimensions.two, color: ink),
            ),
        ],
      ),
    );
    return Semantics(
      button: true,
      selected: selected,
      enabled: !future,
      label: period ? '$label, period or spotting recorded' : label,
      excludeSemantics: true,
      onTap: future ? null : tap,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: future ? null : tap,
        child: selected
            ? NeuWell(radius: Dimensions.circular, depth: 4, child: content)
            : content,
      ),
    );
  }
}
