import 'package:seizure_app/core/widgets/app_loader.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import '../../core/constants/dimensions.dart';
import '../../core/dtos/cycle_tracking_dto.dart';
import '../../core/dtos/daily_log_dto.dart';
import '../../core/dtos/seizure_log_dto.dart';
import '../../core/enums/generic_screen_states.dart';
import '../../core/themes/app_palette.dart';
import '../../core/widgets/bottom_sheet/app_bottom_sheet.dart';
import '../../core/widgets/choice_segments.dart';
import '../../core/widgets/neu/neu.dart';
import '../cycle/view_models/cycle_view_model.dart';
import '../cycle/widgets/cycle_entry_editor.dart';
import '../seizure_log/view_models/seizure_log_view_model.dart';
import '../seizure_log/widgets/add_seizure_log_bottom_sheet.dart';
import '../seizure_log/widgets/clinical_report_action.dart';
import '../seizure_log/widgets/neu_log_parts.dart';
import '../seizure_log/widgets/seizure_log_row.dart';
import 'view_models/daily_log_view_model.dart';
import 'widgets/daily_check_in_card.dart';
import 'widgets/daily_month_calendar.dart';
import 'widgets/daily_week_selector.dart';

part 'neu_daily_log_view.dart';

/// Daily log: a Week or Month calendar, then the selected day's seizures and
/// check-in. The Report button shares the clinical report.
class DailyLogView extends StatefulWidget {
  const DailyLogView({super.key});
  @override
  State<DailyLogView> createState() => _DailyLogViewState();
}

class _DailyLogViewState extends State<DailyLogView> {
  final card = GlobalKey<DailyCheckInCardState>();
  final _historyWorkers = <Worker>[];
  late final DailyLogViewModel daily = Get.find<DailyLogViewModel>();
  late final SeizureLogViewModel seizures = Get.find<SeizureLogViewModel>();
  @override
  void initState() {
    super.initState();
    daily.confirmDateChange = _confirm;
    void updateWindow() => seizures.showLogMonth(
      daily.showMonth.value
          ? daily.visibleMonth.value
          : daily.selectedDate.value,
    );
    _historyWorkers.addAll([
      ever(daily.selectedDate, (_) => updateWindow()),
      ever(daily.visibleMonth, (_) => updateWindow()),
      ever(daily.showMonth, (_) => updateWindow()),
    ]);
    updateWindow();
  }

  @override
  void dispose() {
    for (final worker in _historyWorkers) {
      worker.dispose();
    }
    daily.confirmDateChange = null;
    super.dispose();
  }

  /// Saves the check-in before the day changes. Only a save that failed
  /// (offline, say) asks before its change is dropped.
  Future<bool> _confirm() async {
    final DailyCheckInCardState? state = card.currentState;
    if (state == null || !state.dirty) return true;
    if (await state.flush()) return true;
    if (!mounted) return false;
    final bool discard = context.design.neumorphic
        ? await showNeuConfirm(
            context,
            title: 'Discard daily changes?',
            message:
                'Your check-in for this day could not be saved. Go to another day without it?',
            confirmLabel: 'Discard',
          )
        : await showDialog<bool>(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: const Text('Discard daily changes?'),
                  content: const Text(
                    'Your check-in for this day could not be saved. Go to another day without it?',
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(ctx, false),
                      child: const Text('Cancel'),
                    ),
                    TextButton(
                      onPressed: () => Navigator.pop(ctx, true),
                      child: const Text('Discard'),
                    ),
                  ],
                ),
              ) ==
              true;
    if (discard) card.currentState?.discard();
    return discard;
  }

  void _afterSave(DateTime occurredAt) {
    daily.clearNoSeizuresReport(occurredAt.toLocal());
  }

  void _add() {
    HapticFeedback.selectionClick();
    final day = daily.selectedDate.value;
    final now = DateTime.now();
    final DateTime start = day == daily.today
        ? now
        : DateTime(day.year, day.month, day.day, 12);
    AddSeizureLogBottomSheet.show(
      onAdd: seizures.addEntry,
      onUpdate: seizures.updateEntry,
      onSaved: _afterSave,
      initialOccurredAt: DateTime(
        day.year,
        day.month,
        day.day,
        start.hour,
        start.minute,
      ),
    );
  }

  void _edit(SeizureLogDto log) {
    AddSeizureLogBottomSheet.show(
      onAdd: seizures.addEntry,
      onUpdate: seizures.updateEntry,
      onSaved: _afterSave,
      existingLog: log,
      sosDraftSeconds: seizures.sosDraftSeconds(log),
      onDelete: () => seizures.deleteEntry(log.id),
    );
  }

  String _dayTitle(BuildContext context, DateTime day) {
    final MaterialLocalizations l = MaterialLocalizations.of(context);
    final String date = day.year == daily.today.year
        ? l.formatMediumDate(day)
        : l.formatFullDate(day);
    final int ago = DateTime.utc(
      daily.today.year,
      daily.today.month,
      daily.today.day,
    ).difference(DateTime.utc(day.year, day.month, day.day)).inDays;
    if (ago == 0) return 'Today, $date';
    if (ago == 1) return 'Yesterday, $date';
    return date;
  }

  @override
  Widget build(BuildContext context) => Obx(() {
    final day = daily.selectedDate.value;
    final List<SeizureLogDto> logs = seizures.logs.toList();
    final events =
        logs.where((e) => dailyDate(e.occurredAt.toLocal()) == day).toList()
          ..sort((a, b) => a.occurredAt.compareTo(b.occurredAt));
    final state = seizures.historyLoading.value
        ? GenericScreenStates.loading
        : seizures.historyError.value != null
        ? GenericScreenStates.error
        : seizures.screenState.value;
    final bool known = state == GenericScreenStates.loaded;
    final Set<DateTime> checkIns = daily.checkInDates.toSet();
    final Map<DateTime, int> counts = <DateTime, int>{};
    final Map<DateTime, int> sosCounts = <DateTime, int>{};
    for (final SeizureLogDto log in logs) {
      counts.update(
        dailyDate(log.occurredAt.toLocal()),
        (n) => n + 1,
        ifAbsent: () => 1,
      );
      if (log.alertFired) {
        sosCounts.update(
          dailyDate(log.occurredAt.toLocal()),
          (n) => n + 1,
          ifAbsent: () => 1,
        );
      }
    }
    // A logged seizure makes an earlier "No seizures this day" untrue.
    if (known &&
        events.isNotEmpty &&
        daily.entry.value?.noSeizuresReported == true &&
        !daily.loading.value) {
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => daily.clearNoSeizuresReport(day),
      );
    }
    if (context.design.neumorphic) {
      return _neuBody(
        context,
        day: day,
        logs: logs,
        events: events,
        state: state,
        known: known,
        checkIns: checkIns,
        counts: counts,
        sosCounts: sosCounts,
      );
    }
    final TextTheme text = Theme.of(context).textTheme;
    return ListView(
      padding: const EdgeInsets.fromLTRB(
        Dimensions.sixteen,
        Dimensions.twentyFour,
        Dimensions.sixteen,
        Dimensions.twentyFour,
      ),
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: Dimensions.eight,
          runSpacing: Dimensions.eight,
          children: [
            Semantics(
              header: true,
              child: Text(
                'Daily log',
                style: text.titleLarge?.copyWith(fontWeight: FontWeight.w700),
              ),
            ),
            Tooltip(
              message: 'Share clinical report',
              excludeFromSemantics: true,
              child: OutlinedButton.icon(
                key: const ValueKey('daily-report'),
                onPressed: seizures.exporting.value
                    ? null
                    : () => shareClinicalReport(context, seizures),
                icon: const Icon(Icons.ios_share_outlined),
                label: const Text('Report'),
                style: OutlinedButton.styleFrom(
                  shape: const StadiumBorder(),
                  minimumSize: const Size(0, Dimensions.fortyEight),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: Dimensions.sixteen),
        ChoiceSegments<bool>(
          key: const ValueKey('daily-view-switch'),
          pill: true,
          allowClear: false,
          semanticsLabel: 'Calendar view',
          options: const [
            ChoiceOption(false, 'Week'),
            ChoiceOption(true, 'Month'),
          ],
          selected: daily.showMonth.value,
          onChanged: (bool? month) => daily.setMonthView(month ?? false),
        ),
        const SizedBox(height: Dimensions.twelve),
        if (daily.showMonth.value)
          DailyMonthCalendar(
            month: daily.visibleMonth.value,
            selectedDate: day,
            today: daily.today,
            logs: logs,
            checkInDates: checkIns,
            cycleEntries: _cycleEntries(),
            onSelect: daily.selectDate,
            onPrevious: daily.canShowPreviousMonth
                ? () => daily.moveMonth(-1)
                : null,
            onNext: daily.canShowNextMonth ? () => daily.moveMonth(1) : null,
          )
        else
          DailyWeekSelector(
            selectedDate: day,
            today: daily.today,
            onSelect: daily.selectDate,
            seizureCount: (date) => counts[date] ?? 0,
            checkInSaved: checkIns.contains,
          ),
        const SizedBox(height: Dimensions.twentyFour),
        Semantics(
          header: true,
          child: Text(
            _dayTitle(context, day),
            key: const ValueKey('daily-day-title'),
            style: text.titleLarge?.copyWith(fontWeight: FontWeight.w700),
          ),
        ),
        const SizedBox(height: Dimensions.twelve),
        _SeizuresSection(
          state: state,
          events: events,
          draftSeconds: seizures.sosDraftSeconds,
          onRetry: seizures.retry,
          onEdit: _edit,
          onAdd: _add,
        ),
        const SizedBox(height: Dimensions.sixteen),
        if (daily.loading.value)
          const Center(child: AppLoader())
        else if (daily.loadFailed.value)
          _Panel(
            children: [
              Text('Check-in', style: text.titleMedium),
              Text(daily.error.value ?? 'Your check-in could not be loaded.'),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton(
                  onPressed: daily.load,
                  child: const Text('Try again'),
                ),
              ),
            ],
          )
        else
          DailyCheckInCard(
            key: card,
            controller: daily,
            date: day,
            entry: daily.entry.value,
            hasSeizures: events.isNotEmpty,
            seizuresKnown: known,
          ),
        if (Get.isRegistered<CycleViewModel>())
          Obx(() {
            final cycle = Get.find<CycleViewModel>();
            if (cycle.loading.value || !cycle.data.value.enabled) {
              return const SizedBox.shrink();
            }
            final entries = cycle.data.value.entries
                .where((e) => e.contains(day, daily.today))
                .toList();
            return Padding(
              padding: const EdgeInsets.only(top: Dimensions.sixteen),
              child: _Panel(
                children: [
                  Text('Cycle', style: text.titleMedium),
                  Text(
                    cycle.error.value != null
                        ? 'Cycle data could not be refreshed.'
                        : entries.isEmpty
                        ? 'No period or spotting recorded for this day.'
                        : 'Period or spotting recorded for this day.',
                  ),
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: TextButton.icon(
                      onPressed: cycle.busy.value
                          ? null
                          : () {
                              HapticFeedback.selectionClick();
                              AppBottomSheet.show(
                                context: context,
                                builder: (_) => CycleEntryEditor(
                                  controller: cycle,
                                  existing: entries.firstOrNull,
                                  initialDate: day,
                                ),
                              );
                            },
                      icon: const Icon(Icons.edit_outlined),
                      label: Text(
                        entries.isEmpty
                            ? 'Add period / spotting'
                            : 'Edit period entry',
                      ),
                    ),
                  ),
                ],
              ),
            );
          }),
      ],
    );
  });

  List<CycleEntryDto> _cycleEntries() {
    if (!Get.isRegistered<CycleViewModel>()) return const [];
    final cycle = Get.find<CycleViewModel>();
    if (!cycle.data.value.enabled || cycle.error.value != null) {
      return const [];
    }
    return cycle.data.value.entries;
  }
}

class _SeizuresSection extends StatelessWidget {
  const _SeizuresSection({
    required this.state,
    required this.events,
    required this.draftSeconds,
    required this.onRetry,
    required this.onEdit,
    required this.onAdd,
  });
  final GenericScreenStates state;
  final List<SeizureLogDto> events;
  final int? Function(SeizureLogDto) draftSeconds;
  final VoidCallback onRetry;
  final ValueChanged<SeizureLogDto> onEdit;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    final bool loading =
        state == GenericScreenStates.loading ||
        state == GenericScreenStates.initial;
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: context.cardSurface,
        border: context.designBorder,
        boxShadow: context.designShadows,
        borderRadius: BorderRadius.circular(context.design.cardRadius),
      ),
      child: Material(
        color: Colors.transparent,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                Dimensions.sixteen,
                Dimensions.fourteen,
                Dimensions.sixteen,
                Dimensions.six,
              ),
              child: Semantics(
                header: true,
                label: loading || state == GenericScreenStates.error
                    ? 'Seizures'
                    : 'Seizures, ${events.length} logged',
                excludeSemantics: true,
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'SEIZURES',
                        style: text.labelSmall?.copyWith(
                          color: context.secondaryInk,
                        ),
                      ),
                    ),
                    if (!loading && state != GenericScreenStates.error)
                      Text(
                        events.length.toString().padLeft(2, '0'),
                        key: const ValueKey('daily-seizure-count'),
                        textScaler: MediaQuery.textScalerOf(
                          context,
                        ).clamp(maxScaleFactor: 1.5),
                        style: context.design.displayFace(
                          TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w700,
                            height: 1,
                            color: context.ink,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            if (loading)
              const Padding(
                padding: EdgeInsets.all(Dimensions.sixteen),
                child: LinearProgressIndicator(),
              )
            else if (state == GenericScreenStates.error)
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: Dimensions.sixteen,
                ),
                child: Row(
                  children: [
                    const Expanded(
                      child: Text('Could not load seizure entries.'),
                    ),
                    TextButton(
                      onPressed: onRetry,
                      child: const Text('Try again'),
                    ),
                  ],
                ),
              )
            else if (events.isEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  Dimensions.sixteen,
                  Dimensions.four,
                  Dimensions.sixteen,
                  Dimensions.twelve,
                ),
                child: Text(
                  'No seizure logged for this day.',
                  style: text.bodyMedium?.copyWith(color: context.secondaryInk),
                ),
              ),
            for (final SeizureLogDto event in events)
              SeizureLogRow(
                log: event,
                sosDraftSeconds: draftSeconds(event),
                onTap: () => onEdit(event),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                Dimensions.twelve,
                Dimensions.eight,
                Dimensions.twelve,
                Dimensions.twelve,
              ),
              child: SizedBox(
                height: 52,
                child: OutlinedButton(
                  key: const ValueKey('daily-log-seizure'),
                  onPressed: onAdd,
                  style: OutlinedButton.styleFrom(
                    shape: const StadiumBorder(),
                    side: BorderSide(color: context.ink, width: 1.5),
                  ),
                  child: const Text('+ Log a seizure'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Panel extends StatelessWidget {
  const _Panel({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(Dimensions.sixteen),
    decoration: BoxDecoration(
      color: context.cardSurface,
      border: context.designBorder,
      boxShadow: context.designShadows,
      borderRadius: BorderRadius.circular(context.design.cardRadius),
    ),
    child: Material(
      color: Colors.transparent,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: Dimensions.eight,
        children: children,
      ),
    ),
  );
}
