import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/constants/dimensions.dart';
import '../../../core/dtos/daily_log_dto.dart';
import '../../../core/themes/app_palette.dart';
import '../../../core/widgets/neu/neu.dart';
import '../../../core/widgets/neu_well.dart';
import '../../seizure_log/widgets/neu_log_parts.dart';
import '../view_models/daily_log_view_model.dart';
import 'day_markers.dart';

DateTime dailyWeekStart(DateTime date) => weekStartOf(date);

/// Each page contains one Monday–Sunday week, including across month
/// boundaries. A cell shows the weekday, the date and two markers: a filled
/// dot when a seizure is logged and a ring when a check-in is saved.
class DailyWeekSelector extends StatefulWidget {
  const DailyWeekSelector({
    super.key,
    required this.selectedDate,
    required this.today,
    required this.onSelect,
    this.seizureCount = _none,
    this.checkInSaved = _no,
    this.sosCount = _none,
    this.enabled = true,
  });
  final DateTime selectedDate, today;
  final Future<bool> Function(DateTime) onSelect;
  final int Function(DateTime) seizureCount;

  /// Seizures logged from SOS on a day, for the Neumorphic diamond marker.
  final int Function(DateTime) sosCount;
  final bool Function(DateTime) checkInSaved;
  final bool enabled;

  static int _none(DateTime _) => 0;
  static bool _no(DateTime _) => false;

  @override
  State<DailyWeekSelector> createState() => _DailyWeekSelectorState();
}

class _DailyWeekSelectorState extends State<DailyWeekSelector> {
  static final _epoch = DateTime.utc(1900);
  late final PageController _pages;
  bool _changing = false;
  int _index(DateTime date) {
    final start = dailyWeekStart(date);
    return DateTime.utc(
          start.year,
          start.month,
          start.day,
        ).difference(_epoch).inDays ~/
        7;
  }

  DateTime _start(int index) {
    final utc = _epoch.add(Duration(days: index * 7));
    return DateTime(utc.year, utc.month, utc.day);
  }

  @override
  void initState() {
    super.initState();
    _pages = PageController(initialPage: _index(widget.selectedDate));
  }

  @override
  void didUpdateWidget(covariant DailyWeekSelector oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_index(oldWidget.selectedDate) != _index(widget.selectedDate)) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _sync());
    }
  }

  void _sync() {
    if (!mounted || !_pages.hasClients) {
      return;
    }
    final index = _index(widget.selectedDate);
    if ((_pages.page ?? index).round() != index) {
      _pages.jumpToPage(index);
    }
  }

  Future<void> _selectWeek(int index) async {
    if (index == _index(widget.selectedDate)) {
      return;
    }
    if (_changing || !widget.enabled) {
      _sync();
      return;
    }
    final start = _start(index);
    var date = DateTime(
      start.year,
      start.month,
      start.day + widget.selectedDate.weekday - 1,
    );
    if (date.isAfter(dailyDate(widget.today))) {
      date = dailyDate(widget.today);
    }
    HapticFeedback.selectionClick();
    setState(() => _changing = true);
    try {
      await widget.onSelect(date);
    } finally {
      if (mounted) {
        setState(() => _changing = false);
        _sync();
      }
    }
  }

  Future<void> _selectDay(DateTime date) async {
    if (_changing || !widget.enabled) {
      return;
    }
    HapticFeedback.selectionClick();
    setState(() => _changing = true);
    try {
      await widget.onSelect(date);
    } finally {
      if (mounted) {
        setState(() => _changing = false);
        _sync();
      }
    }
  }

  void _move(int offset) {
    final page = _index(widget.selectedDate) + offset;
    if (MediaQuery.disableAnimationsOf(context)) {
      _pages.jumpToPage(page);
    } else {
      _pages.animateToPage(
        page,
        duration: const Duration(milliseconds: 150),
        curve: Curves.easeInOut,
      );
    }
  }

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (context.design.neumorphic) return _buildNeu(context);
    final localizations = MaterialLocalizations.of(context);
    final start = dailyWeekStart(widget.selectedDate);
    final end = DateTime(start.year, start.month, start.day + 6);
    final active = widget.enabled && !_changing;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            IconButton(
              tooltip: 'Previous week',
              onPressed: active && _index(start) > 0 ? () => _move(-1) : null,
              icon: const Icon(Icons.chevron_left),
            ),
            Expanded(
              child: Text(
                '${localizations.formatShortMonthDay(start)} – ${localizations.formatShortMonthDay(end)}'
                    .toUpperCase(),
                textAlign: TextAlign.center,
                style: Theme.of(
                  context,
                ).textTheme.labelSmall?.copyWith(color: context.secondaryInk),
              ),
            ),
            IconButton(
              tooltip: 'Next week',
              onPressed: active && _index(start) < _index(widget.today)
                  ? () => _move(1)
                  : null,
              icon: const Icon(Icons.chevron_right),
            ),
          ],
        ),
        const SizedBox(height: Dimensions.eight),
        LayoutBuilder(
          builder: (context, constraints) {
            final scaler = MediaQuery.textScalerOf(context);
            final labelStyle = Theme.of(context).textTheme.labelSmall!;
            final numberStyle = Theme.of(context).textTheme.bodyLarge!.copyWith(
              fontWeight: FontWeight.w700,
              height: 1,
            );
            Size measure(String value, TextStyle style) {
              final painter = TextPainter(
                text: TextSpan(text: value, style: style),
                textDirection: Directionality.of(context),
                textScaler: scaler,
              )..layout();
              final size = painter.size;
              painter.dispose();
              return size;
            }

            const gap = Dimensions.four;
            final minWidth = math.max(
              DayMarkers.minCellWidth,
              math.max(
                    measure('W', labelStyle).width,
                    measure('28', numberStyle).width,
                  ) +
                  Dimensions.eight,
            );
            final width = math.max(
              minWidth,
              (constraints.maxWidth - gap * 6) / 7,
            );
            final height = math.max(
              Dimensions.fortyEight + Dimensions.twelve,
              measure('M', labelStyle).height +
                  measure('28', numberStyle).height +
                  DayMarkers.size +
                  Dimensions.four * 2 +
                  Dimensions.sixteen,
            );
            return SizedBox(
              height: height,
              child: PageView.builder(
                key: const ValueKey('daily-week-pages'),
                controller: _pages,
                itemCount: _index(widget.today) + 1,
                physics: active
                    ? const PageScrollPhysics()
                    : const NeverScrollableScrollPhysics(),
                onPageChanged: _selectWeek,
                itemBuilder: (context, index) {
                  final week = _start(index);
                  return SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    physics: width * 7 + gap * 6 > constraints.maxWidth + 0.01
                        ? const ClampingScrollPhysics()
                        : const NeverScrollableScrollPhysics(),
                    child: Row(
                      spacing: gap,
                      children: [
                        for (var offset = 0; offset < 7; offset++)
                          _WeekCell(
                            date: DateTime(
                              week.year,
                              week.month,
                              week.day + offset,
                            ),
                            width: width,
                            height: height,
                            selected:
                                dailyDate(widget.selectedDate) ==
                                DateTime(
                                  week.year,
                                  week.month,
                                  week.day + offset,
                                ),
                            today: widget.today,
                            active: active,
                            seizures: widget.seizureCount(
                              DateTime(
                                week.year,
                                week.month,
                                week.day + offset,
                              ),
                            ),
                            checkIn: widget.checkInSaved(
                              DateTime(
                                week.year,
                                week.month,
                                week.day + offset,
                              ),
                            ),
                            labelStyle: labelStyle,
                            numberStyle: numberStyle,
                            onTap: _selectDay,
                          ),
                      ],
                    ),
                  );
                },
              ),
            );
          },
        ),
      ],
    );
  }

  /// Neumorphic (board `NeuDailyLog`, Week): a raised card with round
  /// previous / next buttons around the range, then seven pill cells; the
  /// chosen day sits inset. The week still swipes.
  Widget _buildNeu(BuildContext context) {
    final localizations = MaterialLocalizations.of(context);
    final start = dailyWeekStart(widget.selectedDate);
    final end = DateTime(start.year, start.month, start.day + 6);
    final active = widget.enabled && !_changing;
    final String range = start.month == end.month
        ? '${localizations.formatShortMonthDay(start)}–${end.day}'
        : '${localizations.formatShortMonthDay(start)} – ${localizations.formatShortMonthDay(end)}';
    return Semantics(
      container: true,
      label: 'Week',
      explicitChildNodes: true,
      child: NeuCard(
        padding: const EdgeInsets.symmetric(
          horizontal: Dimensions.twelve,
          vertical: Dimensions.sixteen,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: Dimensions.twelve,
          children: [
            Row(
              spacing: Dimensions.eight,
              children: [
                NeuIconButton(
                  icon: Icons.chevron_left,
                  tooltip: 'Previous week',
                  onPressed: active && _index(start) > 0
                      ? () => _move(-1)
                      : null,
                ),
                Expanded(
                  child: Text(
                    range,
                    textAlign: TextAlign.center,
                    style: neuText(
                      context,
                      14,
                      weight: FontWeight.w700,
                      color: context.neuMuted,
                    ),
                  ),
                ),
                NeuIconButton(
                  icon: Icons.chevron_right,
                  tooltip: 'Next week',
                  onPressed: active && _index(start) < _index(widget.today)
                      ? () => _move(1)
                      : null,
                ),
              ],
            ),
            LayoutBuilder(
              builder: (context, constraints) {
                final scaler = MediaQuery.textScalerOf(context);
                final labelStyle = neuText(
                  context,
                  12,
                  weight: FontWeight.w600,
                );
                final numberStyle = neuText(
                  context,
                  18,
                  weight: FontWeight.w700,
                  height: 1,
                );
                Size measure(String value, TextStyle style) {
                  final painter = TextPainter(
                    text: TextSpan(text: value, style: style),
                    textDirection: Directionality.of(context),
                    textScaler: scaler,
                  )..layout();
                  final size = painter.size;
                  painter.dispose();
                  return size;
                }

                const gap = Dimensions.four;
                final minWidth =
                    math.max(
                      measure('W', labelStyle).width,
                      measure('28', numberStyle).width,
                    ) +
                    Dimensions.eight;
                final width = math.max(
                  minWidth,
                  (constraints.maxWidth - gap * 6) / 7,
                );
                final height = math.max(
                  84.0,
                  measure('M', labelStyle).height +
                      measure('28', numberStyle).height +
                      9 +
                      Dimensions.four * 2 +
                      Dimensions.sixteen,
                );
                return SizedBox(
                  height: height,
                  child: PageView.builder(
                    key: const ValueKey('daily-week-pages'),
                    controller: _pages,
                    itemCount: _index(widget.today) + 1,
                    physics: active
                        ? const PageScrollPhysics()
                        : const NeverScrollableScrollPhysics(),
                    onPageChanged: _selectWeek,
                    itemBuilder: (context, index) {
                      final week = _start(index);
                      DateTime at(int offset) =>
                          DateTime(week.year, week.month, week.day + offset);
                      return SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        physics:
                            width * 7 + gap * 6 > constraints.maxWidth + 0.01
                            ? const ClampingScrollPhysics()
                            : const NeverScrollableScrollPhysics(),
                        child: Row(
                          spacing: gap,
                          children: [
                            for (var offset = 0; offset < 7; offset++)
                              _NeuWeekCell(
                                date: at(offset),
                                width: width,
                                height: height,
                                selected:
                                    dailyDate(widget.selectedDate) ==
                                    at(offset),
                                today: widget.today,
                                active: active,
                                seizures: widget.seizureCount(at(offset)),
                                sos: widget.sosCount(at(offset)),
                                checkIn: widget.checkInSaved(at(offset)),
                                labelStyle: labelStyle,
                                numberStyle: numberStyle,
                                onTap: _selectDay,
                              ),
                          ],
                        ),
                      );
                    },
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _NeuWeekCell extends StatelessWidget {
  const _NeuWeekCell({
    required this.date,
    required this.width,
    required this.height,
    required this.selected,
    required this.today,
    required this.active,
    required this.seizures,
    required this.sos,
    required this.checkIn,
    required this.labelStyle,
    required this.numberStyle,
    required this.onTap,
  });
  final DateTime date, today;
  final double width, height;
  final bool selected, active, checkIn;
  final int seizures, sos;
  final TextStyle labelStyle, numberStyle;
  final ValueChanged<DateTime> onTap;

  static const _letters = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

  @override
  Widget build(BuildContext context) {
    final future = date.isAfter(dailyDate(today));
    final allowed = active && !future;
    final Color ink = future ? context.neuFaint : context.neuFg;
    final Widget content = SizedBox(
      width: width,
      height: height,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: Dimensions.four,
          children: [
            Text(
              _letters[date.weekday - 1],
              style: labelStyle.copyWith(color: ink),
            ),
            Text('${date.day}', style: numberStyle.copyWith(color: ink)),
            NeuDayMarkers(
              seizure: seizures - sos > 0,
              sos: sos > 0,
              checkIn: checkIn,
              color: ink,
              large: true,
            ),
          ],
        ),
      ),
    );
    return Semantics(
      button: true,
      selected: selected,
      enabled: allowed,
      label: dayCellLabel(
        MaterialLocalizations.of(context).formatFullDate(date),
        seizures: seizures,
        checkIn: checkIn,
        sos: sos,
      ),
      excludeSemantics: true,
      onTap: allowed ? () => onTap(date) : null,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: allowed ? () => onTap(date) : null,
        child: selected
            ? NeuWell(radius: Dimensions.circular, depth: 4, child: content)
            : content,
      ),
    );
  }
}

class _WeekCell extends StatelessWidget {
  const _WeekCell({
    required this.date,
    required this.width,
    required this.height,
    required this.selected,
    required this.today,
    required this.active,
    required this.seizures,
    required this.checkIn,
    required this.labelStyle,
    required this.numberStyle,
    required this.onTap,
  });
  final DateTime date, today;
  final double width, height;
  final bool selected, active, checkIn;
  final int seizures;
  final TextStyle labelStyle, numberStyle;
  final ValueChanged<DateTime> onTap;

  static const _letters = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

  @override
  Widget build(BuildContext context) {
    final future = date.isAfter(dailyDate(today));
    final allowed = active && !future;
    final foreground = selected
        ? context.paper
        : context.ink.withValues(alpha: future ? 0.38 : 1);
    final radius = BorderRadius.circular(Dimensions.eighteen);
    return Semantics(
      button: true,
      selected: selected,
      enabled: allowed,
      label: dayCellLabel(
        MaterialLocalizations.of(context).formatFullDate(date),
        seizures: seizures,
        checkIn: checkIn,
      ),
      excludeSemantics: true,
      onTap: allowed ? () => onTap(date) : null,
      child: SizedBox(
        width: width,
        height: height,
        child: AnimatedContainer(
          duration: MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : const Duration(milliseconds: 150),
          curve: Curves.easeInOut,
          decoration: BoxDecoration(
            color: selected ? context.ink : Colors.transparent,
            borderRadius: radius,
            border: Border.all(
              color: selected
                  ? context.ink
                  : context.ink.withValues(alpha: future ? 0.12 : 0.24),
            ),
          ),
          child: Material(
            color: Colors.transparent,
            borderRadius: radius,
            child: InkWell(
              borderRadius: radius,
              onTap: allowed ? () => onTap(date) : null,
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  spacing: Dimensions.four,
                  children: [
                    Text(
                      _letters[date.weekday - 1],
                      style: labelStyle.copyWith(
                        color: selected ? context.paper : context.secondaryInk,
                      ),
                    ),
                    Text(
                      '${date.day}',
                      style: numberStyle.copyWith(color: foreground),
                    ),
                    DayMarkers(
                      seizure: seizures > 0,
                      checkIn: checkIn,
                      color: foreground,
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
