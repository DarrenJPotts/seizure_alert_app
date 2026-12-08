part of 'daily_check_in_card.dart';

/// The Neumorphic check-in card (board `NeuDailyLog`, Check-in): a raised
/// card with the save status, "No seizures this day" as a switch row, the
/// sleep stepper with round − / + buttons, three scales of raised tiles
/// (the chosen one inset), the note, and the privacy line. Same state and
/// autosave as the Dot matrix card.
extension _NeuCheckIn on DailyCheckInCardState {
  Widget _buildNeu(
    BuildContext context,
    String status,
    bool showNote,
  ) => NeuCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: Dimensions.eighteen,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.end,
          spacing: Dimensions.twelve,
          runSpacing: Dimensions.four,
          children: [
            Semantics(
              header: true,
              child: Text(
                'Check-in',
                style: neuText(context, 17, weight: FontWeight.w700),
              ),
            ),
            Semantics(
              liveRegion: true,
              label: status.replaceAll(' ✓', ''),
              excludeSemantics: true,
              // DM Sans has no ✓, so "Saved" gets a drawn tick.
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Text(
                    status.replaceAll(' ✓', ''),
                    key: const ValueKey('check-in-status'),
                    style: neuText(
                      context,
                      13,
                      weight: FontWeight.w600,
                      color: context.neuMuted,
                    ),
                  ),
                  if (status.endsWith('✓')) ...<Widget>[
                    const SizedBox(width: Dimensions.four),
                    Icon(Icons.check, size: 14, color: context.neuMuted),
                  ],
                ],
              ),
            ),
          ],
        ),
        if (!widget.seizuresKnown)
          Text(
            'Checking seizure entries for this day…',
            style: neuText(context, 13, color: context.neuMuted),
          )
        else if (!widget.hasSeizures)
          NeuSwitchRow(
            key: const ValueKey('no-seizures-switch'),
            title: 'No seizures this day',
            subtitle: 'Confirms none happened, not just that none were logged.',
            value: none,
            onChanged: (bool v) => _change(() => none = v, haptic: false),
          ),
        _neuSleep(context),
        _neuScale(
          context,
          'Sleep quality',
          DailyCheckInCard.qualityLabels,
          quality,
          (String? v) => _change(() => quality = v, haptic: false),
        ),
        _neuScale(
          context,
          'Mood',
          DailyCheckInCard.moodLabels,
          mood,
          (String? v) => _change(() => mood = v, haptic: false),
        ),
        _neuScale(
          context,
          'Stress',
          DailyCheckInCard.stressLabels,
          stress,
          (String? v) => _change(() => stress = v, haptic: false),
        ),
        if (showNote) ...[
          NeuTextField(
            label: 'Note',
            controller: notes,
            autofocus: noteOpen && notes.text.isEmpty,
            maxLength: 500,
            minLines: 3,
            maxLines: 6,
            hint: 'Side effects, missed doses, anything else',
            onChanged: (_) => _change(() {}, haptic: false),
          ),
          if (effects.text.isNotEmpty ||
              (expected?.sideEffects ?? '').isNotEmpty)
            NeuTextField(
              label: 'Side effects',
              controller: effects,
              maxLength: 200,
              maxLines: 4,
              onChanged: (_) => _change(() {}, haptic: false),
            ),
        ] else
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: NeuActionPill(
              label: '+ Add a note',
              onPressed: () => _set(() => noteOpen = true),
            ),
          ),
        Text(
          'Saves as you go. Check-ins are private: they never appear on your Medical card or reports.',
          style: neuText(context, 12, color: context.neuMuted, height: 1.5),
        ),
        if (expected != null)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: NeuActionPill(
              label: 'Remove check-in',
              onPressed: _inFlight != null ? null : _remove,
            ),
          ),
      ],
    ),
  );

  /// Board: "Sleep last night / Hours" on the left, − value + on the right.
  Widget _neuSleep(BuildContext context) {
    final int? minutes = sleepMinutes;
    final String value = minutes == null
        ? '–'
        : DailyCheckInCardState._hours(minutes);
    final Widget label = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      spacing: Dimensions.two,
      children: [
        Text(
          'Sleep last night',
          style: neuText(context, 15, weight: FontWeight.w700),
        ),
        Text(
          minutes == null ? 'Hours · not recorded' : 'Hours',
          style: neuText(context, 13, color: context.neuMuted),
        ),
      ],
    );
    final Widget stepper = Row(
      mainAxisSize: MainAxisSize.min,
      spacing: Dimensions.eight,
      children: [
        NeuStepButton(
          increase: false,
          tooltip: 'Less sleep',
          onPressed: minutes == 0 ? null : () => _stepSleep(-30),
        ),
        ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 44),
          child: Semantics(
            label: 'Sleep hours',
            value: minutes == null ? 'not recorded' : '$value hours',
            liveRegion: true,
            excludeSemantics: true,
            child: Text(
              value,
              key: const ValueKey('sleep-hours'),
              textAlign: TextAlign.center,
              textScaler: MediaQuery.textScalerOf(
                context,
              ).clamp(maxScaleFactor: 1.5),
              style: neuText(
                context,
                22,
                weight: FontWeight.w700,
                height: 1,
                tabular: true,
              ),
            ),
          ),
        ),
        NeuStepButton(
          increase: true,
          tooltip: 'More sleep',
          onPressed: minutes == 24 * 60 ? null : () => _stepSleep(30),
        ),
      ],
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: Dimensions.eight,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: Dimensions.twelve,
          runSpacing: Dimensions.eight,
          children: [label, stepper],
        ),
        if (minutes != null)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: NeuActionPill(
              label: 'Clear',
              fontSize: 14,
              horizontalPadding: Dimensions.sixteen,
              onPressed: () => _change(() => sleepMinutes = null),
            ),
          ),
      ],
    );
  }

  /// Board: the scale's name, then three raised tiles; the chosen one is
  /// inset. Tapping it again clears it.
  Widget _neuScale(
    BuildContext context,
    String label,
    Map<String, String> labels,
    String? selected,
    ValueChanged<String?> onChanged,
  ) => Semantics(
    container: true,
    label: label,
    explicitChildNodes: true,
    child: Column(
      key: ValueKey('scale-$label'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: Dimensions.ten,
      children: [
        ExcludeSemantics(
          child: Text(
            label,
            style: neuText(context, 15, weight: FontWeight.w700),
          ),
        ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: Dimensions.twelve,
          children: [
            for (final MapEntry<String, String> e in labels.entries)
              Expanded(
                child: NeuChoiceTile(
                  label: e.value,
                  selected: selected == e.key,
                  onTap: () => onChanged(selected == e.key ? null : e.key),
                ),
              ),
          ],
        ),
      ],
    ),
  );
}
