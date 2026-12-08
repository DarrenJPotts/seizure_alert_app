part of 'add_seizure_log_bottom_sheet.dart';

/// The Neumorphic log sheet (board `NeuDailyLog`, Log a seizure): title and
/// Close pill, the SOS note in an inset panel, Started with the time in an
/// inset field, two inset duration wells with round − / + buttons, type
/// tiles, the rescue switch row, "+ Triggers and notes", then Save and
/// Remove as raised pills. Same state, saving and deleting as Dot matrix.
extension _NeuLogSheet on _AddSeizureLogBottomSheetState {
  Widget _buildNeu(BuildContext context, List<String> typeOptions) {
    final MaterialLocalizations l = MaterialLocalizations.of(context);
    final String time = l.formatTimeOfDay(
      TimeOfDay.fromDateTime(_occurredAt),
      alwaysUse24HourFormat: true,
    );
    final String date = l.formatMediumDate(_occurredAt);
    return AppBottomSheetContent(
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: Dimensions.eighteen,
          children: [
            NeuSheetHeader(
              title: _isEditing ? 'Edit seizure' : 'Log a seizure',
              onClose: _isSaving
                  ? null
                  : () => Navigator.of(context).maybePop(),
            ),
            if (_fromSos)
              NeuInset(
                radius: Dimensions.eighteen,
                padding: const EdgeInsets.symmetric(
                  horizontal: Dimensions.sixteen,
                  vertical: Dimensions.fourteen,
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: Dimensions.twelve,
                  children: [
                    const Padding(
                      padding: EdgeInsets.only(top: Dimensions.six),
                      child: SosDiamond(size: Dimensions.eight),
                    ),
                    Expanded(
                      child: Text(
                        widget.sosDraftSeconds != null &&
                                (widget.existingLog!.durationSeconds ?? 0) <= 0
                            ? 'Started from your SOS. Time and length came from the SOS timer. Add what you remember, or remove it if it was not a seizure.'
                            : 'Started from your SOS. Add what you remember, or remove it if it was not a seizure.',
                        style: neuText(context, 14, height: 1.45),
                      ),
                    ),
                  ],
                ),
              ),
            Semantics(
              button: true,
              label: 'Started, $date, $time. Change',
              excludeSemantics: true,
              onTap: _isSaving ? null : _pickDateTime,
              child: GestureDetector(
                key: const ValueKey('entry-started'),
                behavior: HitTestBehavior.opaque,
                onTap: _isSaving ? null : _pickDateTime,
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: Dimensions.twelve,
                  runSpacing: Dimensions.eight,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      spacing: Dimensions.two,
                      children: [
                        Text(
                          'Started',
                          style: neuText(context, 15, weight: FontWeight.w700),
                        ),
                        Text(
                          date,
                          style: neuText(context, 13, color: context.neuMuted),
                        ),
                      ],
                    ),
                    NeuWell(
                      radius: Dimensions.eighteen,
                      depth: 4,
                      child: Container(
                        constraints: const BoxConstraints(minHeight: 52),
                        padding: const EdgeInsets.symmetric(
                          horizontal: Dimensions.fourteen,
                        ),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(
                            Dimensions.eighteen,
                          ),
                          border: Border.all(
                            color: context.neuField,
                            width: 1.5,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          spacing: Dimensions.ten,
                          children: [
                            Text(
                              time,
                              style: neuText(
                                context,
                                17,
                                weight: FontWeight.w700,
                                tabular: true,
                              ),
                            ),
                            Icon(
                              Icons.schedule,
                              size: 18,
                              color: context.neuMuted,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: Dimensions.ten,
              children: [
                Text(
                  'How long it lasted',
                  style: neuText(context, 15, weight: FontWeight.w700),
                ),
                LayoutBuilder(
                  builder: (BuildContext context, BoxConstraints c) {
                    final Widget minutes = NeuDurationStepper(
                      key: const ValueKey('entry-duration-minutes'),
                      label: 'Minutes',
                      unit: 'min',
                      value: _minutes,
                      text: '$_minutes',
                      max: _maxMinutes,
                      onChanged: (int v) => _set(() => _minutes = v),
                    );
                    final Widget seconds = NeuDurationStepper(
                      key: const ValueKey('entry-duration-seconds'),
                      label: 'Seconds',
                      unit: 'sec',
                      value: _seconds,
                      text: _seconds.toString().padLeft(2, '0'),
                      max: 59,
                      onChanged: (int v) => _set(() => _seconds = v),
                    );
                    // Two wells side by side need room for four buttons.
                    if (c.maxWidth < 300 ||
                        MediaQuery.textScalerOf(context).scale(1) > 1.5) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: Dimensions.twelve,
                        children: [minutes, seconds],
                      );
                    }
                    return Row(
                      spacing: Dimensions.twelve,
                      children: [
                        Expanded(child: minutes),
                        Expanded(child: seconds),
                      ],
                    );
                  },
                ),
              ],
            ),
            Semantics(
              container: true,
              label: 'Type',
              explicitChildNodes: true,
              child: Column(
                key: const ValueKey('entry-type'),
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: Dimensions.ten,
                children: [
                  ExcludeSemantics(
                    child: Text.rich(
                      TextSpan(
                        text: 'Type',
                        children: [
                          TextSpan(
                            text: ' · optional',
                            style: neuText(
                              context,
                              15,
                              weight: FontWeight.w500,
                              color: context.neuMuted,
                            ),
                          ),
                        ],
                      ),
                      style: neuText(context, 15, weight: FontWeight.w700),
                    ),
                  ),
                  for (int i = 0; i < typeOptions.length; i += 2)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: Dimensions.twelve,
                      children: [
                        for (int j = i; j < i + 2; j++)
                          Expanded(
                            child: j < typeOptions.length
                                ? NeuChoiceTile(
                                    label: typeOptions[j],
                                    selected: _type == typeOptions[j],
                                    onTap: _isSaving
                                        ? null
                                        : () => _set(
                                            () =>
                                                _type = _type == typeOptions[j]
                                                ? null
                                                : typeOptions[j],
                                          ),
                                  )
                                : const SizedBox.shrink(),
                          ),
                      ],
                    ),
                ],
              ),
            ),
            NeuSwitchRow(
              title: 'Rescue medication used',
              value: _rescue,
              onChanged: _isSaving
                  ? null
                  : (bool value) => _set(() => _rescue = value),
            ),
            if (!_more)
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: NeuActionPill(
                  label: '+ Triggers and notes',
                  primary: false,
                  onPressed: () => _set(() => _more = true),
                ),
              )
            else
              ..._neuMoreFields(context),
            NeuActionPill(
              label: _isEditing ? 'Save changes' : 'Save seizure',
              primary: true,
              semanticLabel: _isSaving ? 'Saving' : null,
              minHeight: 56,
              fontSize: 17,
              weight: FontWeight.w700,
              onPressed: _isSaving ? null : _save,
              child: _isSaving
                  ? SizedBox.square(
                      dimension: 20,
                      child: AppLoader(strokeWidth: 2, color: context.neuFg),
                    )
                  : null,
            ),
            if (_isEditing && widget.onDelete != null)
              NeuActionPill(
                label: 'Remove entry',
                primary: false,
                color: context.neuDanger,
                minHeight: 52,
                onPressed: _isSaving ? null : _delete,
              ),
          ],
        ),
      ),
    );
  }

  List<Widget> _neuMoreFields(BuildContext context) => <Widget>[
    Semantics(
      container: true,
      label: 'Possible triggers',
      explicitChildNodes: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: Dimensions.ten,
        children: [
          ExcludeSemantics(
            child: Text(
              'Possible triggers',
              style: neuText(context, 15, weight: FontWeight.w700),
            ),
          ),
          Wrap(
            spacing: Dimensions.twelve,
            runSpacing: Dimensions.twelve,
            children: [
              for (final String t in AddSeizureLogBottomSheet.triggers)
                NeuChoiceTile(
                  label: t,
                  pill: true,
                  radio: false,
                  selected: _triggers.contains(t),
                  onTap: () => _set(
                    () => _triggers.contains(t)
                        ? _triggers.remove(t)
                        : _triggers.add(t),
                  ),
                ),
            ],
          ),
        ],
      ),
    ),
    NeuTextField(label: 'Other triggers', controller: _otherTrigger),
    NeuTextField(
      label: 'Notes',
      controller: _notes,
      hint: 'Aura, injuries, recovery time…',
      minLines: 3,
      maxLines: 6,
    ),
    if (_kept.isNotEmpty)
      Text(
        'Also recorded',
        style: neuText(
          context,
          13,
          weight: FontWeight.w600,
          color: context.neuMuted,
        ),
      ),
    if (_kept.contains('severity'))
      _ClinicalChoice(
        label: 'Severity',
        value: _severity,
        options: const <String>['Mild', 'Moderate', 'Severe'],
        onChanged: (String? value) => _set(() => _severity = value),
      ),
    if (_kept.contains('awareness'))
      _ClinicalChoice(
        label: 'Awareness',
        value: _awareness,
        options: const <String>['Aware', 'Impaired', 'Unconscious', 'Unknown'],
        onChanged: (String? value) => _set(() => _awareness = value),
      ),
    if (_kept.contains('aura'))
      NeuTextField(label: 'Aura or warning signs', controller: _aura),
    if (_kept.contains('injuries'))
      NeuTextField(label: 'Injuries or complications', controller: _injuries),
    if (_kept.contains('recovery'))
      NeuTextField(
        label: 'Recovery time in minutes',
        controller: _recovery,
        keyboardType: TextInputType.number,
        inputFormatters: <TextInputFormatter>[
          FilteringTextInputFormatter.digitsOnly,
          const _MaxValueFormatter(1440),
        ],
      ),
    if (_kept.contains('location'))
      NeuTextField(
        label: 'Location',
        controller: _location,
        textCapitalization: TextCapitalization.words,
      ),
  ];
}

/// Board duration well: inset, radius 24, − value + with the unit under
/// the number.
class NeuDurationStepper extends StatelessWidget {
  const NeuDurationStepper({
    super.key,
    required this.label,
    required this.unit,
    required this.value,
    required this.text,
    required this.max,
    required this.onChanged,
  });

  final String label;
  final String unit;
  final int value;
  final String text;
  final int max;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) => NeuWellBehind(
    child: Row(
      spacing: Dimensions.four,
      children: [
        NeuStepButton(
          increase: false,
          tooltip: 'Decrease ${label.toLowerCase()}',
          onPressed: value > 0 ? () => onChanged(value - 1) : null,
        ),
        Expanded(
          child: Semantics(
            label: label,
            value: '$value',
            excludeSemantics: true,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    text,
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
                Text(
                  unit,
                  style: neuText(
                    context,
                    11,
                    weight: FontWeight.w600,
                    color: context.neuMuted,
                  ),
                ),
              ],
            ),
          ),
        ),
        NeuStepButton(
          increase: true,
          tooltip: 'Increase ${label.toLowerCase()}',
          onPressed: value < max ? () => onChanged(value + 1) : null,
        ),
      ],
    ),
  );
}
