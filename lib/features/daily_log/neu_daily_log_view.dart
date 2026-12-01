part of 'daily_log_view.dart';

/// The Neumorphic Daily log (board `NeuDailyLog.dc.html`): title and a
/// raised Report pill, the flat Week / Month switch, the calendar card, the
/// day's title, the Seizures card and the Check-in card. Same data, view
/// models and sheets as the Dot matrix layout.
extension _NeuDailyLog on _DailyLogViewState {
  Widget _neuBody(
    BuildContext context, {
    required DateTime day,
    required List<SeizureLogDto> logs,
    required List<SeizureLogDto> events,
    required GenericScreenStates state,
    required bool known,
    required Set<DateTime> checkIns,
    required Map<DateTime, int> counts,
    required Map<DateTime, int> sosCounts,
  }) {
    const Widget gap = SizedBox(height: Dimensions.eighteen);
    return ListView(
      padding: const EdgeInsets.fromLTRB(
        Dimensions.twenty,
        Dimensions.eight,
        Dimensions.twenty,
        Dimensions.twentyFour,
      ),
      children: [
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: Dimensions.fortyEight),
          child: Row(
            spacing: Dimensions.twelve,
            children: [
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(
                    'Daily log',
                    style: neuText(
                      context,
                      24,
                      weight: FontWeight.w700,
                      letterSpacing: -0.24,
                    ),
                  ),
                ),
              ),
              Tooltip(
                message: 'Share clinical report',
                excludeFromSemantics: true,
                child: NeuActionPill(
                  key: const ValueKey('daily-report'),
                  label: 'Report',
                  icon: Icons.ios_share_outlined,
                  weight: FontWeight.w700,
                  onPressed: seizures.exporting.value
                      ? null
                      : () => shareClinicalReport(context, seizures),
                ),
              ),
            ],
          ),
        ),
        gap,
        NeuFlatSegments<bool>(
          key: const ValueKey('daily-view-switch'),
          semanticsLabel: 'Calendar view',
          options: const [(false, 'Week'), (true, 'Month')],
          selected: daily.showMonth.value,
          onChanged: daily.setMonthView,
        ),
        gap,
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
            sosCount: (date) => sosCounts[date] ?? 0,
            checkInSaved: checkIns.contains,
          ),
        const SizedBox(height: Dimensions.twentyTwo),
        Semantics(
          header: true,
          child: Text(
            _dayTitle(context, day),
            key: const ValueKey('daily-day-title'),
            style: neuText(context, 20, weight: FontWeight.w700),
          ),
        ),
        gap,
        _NeuSeizuresCard(
          state: state,
          events: events,
          draftSeconds: seizures.sosDraftSeconds,
          onRetry: seizures.retry,
          onEdit: _edit,
          onAdd: _add,
        ),
        gap,
        if (daily.loading.value)
          NeuCard(
            child: SizedBox(
              height: Dimensions.fortyEight,
              child: Center(
                child: CircularProgressIndicator(color: context.neuFg),
              ),
            ),
          )
        else if (daily.loadFailed.value)
          NeuCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: Dimensions.twelve,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    'Check-in',
                    style: neuText(context, 17, weight: FontWeight.w700),
                  ),
                ),
                Text(
                  daily.error.value ?? 'Your check-in could not be loaded.',
                  style: neuText(context, 14, color: context.neuMuted),
                ),
                NeuActionPill(label: 'Try again', onPressed: daily.load),
              ],
            ),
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
              padding: const EdgeInsets.only(top: Dimensions.eighteen),
              child: NeuCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: Dimensions.twelve,
                  children: [
                    Semantics(
                      header: true,
                      child: Text(
                        'Cycle',
                        style: neuText(context, 17, weight: FontWeight.w700),
                      ),
                    ),
                    Text(
                      cycle.error.value != null
                          ? 'Cycle data could not be refreshed.'
                          : entries.isEmpty
                          ? 'No period or spotting recorded for this day.'
                          : 'Period or spotting recorded for this day.',
                      style: neuText(context, 14, color: context.neuMuted),
                    ),
                    NeuActionPill(
                      label: entries.isEmpty
                          ? 'Add period / spotting'
                          : 'Edit period entry',
                      onPressed: cycle.busy.value
                          ? null
                          : () => AppBottomSheet.show(
                              context: context,
                              builder: (_) => CycleEntryEditor(
                                controller: cycle,
                                existing: entries.firstOrNull,
                                initialDate: day,
                              ),
                            ),
                    ),
                  ],
                ),
              ),
            );
          }),
      ],
    );
  }
}

/// Board: a raised card; "SEIZURES" with the day's count in an inset pill,
/// the entries (raised tiles, or flat rows past four), then "+ Log a
/// seizure".
class _NeuSeizuresCard extends StatelessWidget {
  const _NeuSeizuresCard({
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
    final bool loading =
        state == GenericScreenStates.loading ||
        state == GenericScreenStates.initial;
    final bool failed = state == GenericScreenStates.error;
    final bool tiles = events.length <= 4;
    return NeuCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: Dimensions.twelve,
        children: [
          Semantics(
            header: true,
            label: loading || failed
                ? 'Seizures'
                : 'Seizures, ${events.length} logged',
            excludeSemantics: true,
            child: Row(
              spacing: Dimensions.twelve,
              children: [
                Expanded(
                  child: Text(
                    'SEIZURES',
                    style: neuText(
                      context,
                      12,
                      weight: FontWeight.w700,
                      letterSpacing: 0.72,
                      color: context.neuFaint,
                    ),
                  ),
                ),
                if (!loading && !failed)
                  NeuInset(
                    radius: Dimensions.circular,
                    padding: const EdgeInsets.symmetric(
                      horizontal: Dimensions.twelve,
                      vertical: Dimensions.six,
                    ),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minWidth: 12),
                      child: Text(
                        '${events.length}',
                        key: const ValueKey('daily-seizure-count'),
                        textAlign: TextAlign.center,
                        textScaler: MediaQuery.textScalerOf(
                          context,
                        ).clamp(maxScaleFactor: 1.5),
                        style: neuText(
                          context,
                          15,
                          weight: FontWeight.w700,
                          tabular: true,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          if (loading)
            LinearProgressIndicator(
              color: context.neuFg,
              backgroundColor: context.neuTrack,
            )
          else if (failed)
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: Dimensions.twelve,
              children: [
                Text(
                  'Could not load seizure entries.',
                  style: neuText(context, 14, color: context.neuMuted),
                ),
                NeuActionPill(label: 'Try again', onPressed: onRetry),
              ],
            )
          else if (events.isEmpty)
            Text(
              'No seizure logged for this day.',
              style: neuText(context, 14, color: context.neuMuted),
            )
          else
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: tiles ? Dimensions.twelve : 0,
              children: [
                for (int i = 0; i < events.length; i++)
                  NeuSeizureLogRow(
                    log: events[i],
                    sosDraftSeconds: draftSeconds(events[i]),
                    tile: tiles,
                    divider: !tiles && i < events.length - 1,
                    onTap: () => onEdit(events[i]),
                  ),
              ],
            ),
          NeuActionPill(
            key: const ValueKey('daily-log-seizure'),
            label: '+ Log a seizure',
            minHeight: 52,
            fontSize: 16,
            weight: FontWeight.w700,
            onPressed: onAdd,
          ),
        ],
      ),
    );
  }
}
