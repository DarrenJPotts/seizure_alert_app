import 'package:seizure_app/core/widgets/app_loader.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:seizure_app/core/constants/dimensions.dart';
import 'package:seizure_app/core/dtos/seizure_log_dto.dart';
import 'package:seizure_app/core/themes/app_palette.dart';
import 'package:seizure_app/core/widgets/bottom_sheet/app_bottom_sheet.dart';
import 'package:seizure_app/core/widgets/choice_segments.dart';
import 'package:seizure_app/core/widgets/duration_stepper_field.dart';
import 'package:seizure_app/core/widgets/neu/neu.dart';
import 'package:seizure_app/core/widgets/neu_well.dart';
import 'package:seizure_app/features/seizure_log/widgets/neu_log_parts.dart';

part 'neu_add_seizure_log_sheet.dart';

typedef AddSeizureLogCallback =
    Future<bool> Function({
      required DateTime occurredAt,
      int? durationSeconds,
      String? location,
      String? trigger,
      String? notes,
      String? seizureType,
      String? aura,
      String? severity,
      String? awareness,
      String? injuries,
      int? recoveryMinutes,
      bool rescueMedicationUsed,
      bool alertFired,
    });

typedef UpdateSeizureLogCallback =
    Future<bool> Function({
      required String id,
      required DateTime occurredAt,
      int? durationSeconds,
      String? location,
      String? trigger,
      String? notes,
      String? seizureType,
      String? aura,
      String? severity,
      String? awareness,
      String? injuries,
      int? recoveryMinutes,
      bool rescueMedicationUsed,
      bool alertFired,
    });

/// Log or edit a seizure. Up front: when it started, how long it lasted,
/// the type and whether rescue medication was used. "+ Triggers and notes"
/// opens the rest. Older entries may hold details this sheet no longer asks
/// for (severity, awareness, aura, injuries, recovery, location); those are
/// kept as they are and, when they have a value, shown under the disclosure
/// so they stay editable.
class AddSeizureLogBottomSheet extends StatefulWidget {
  const AddSeizureLogBottomSheet({
    super.key,
    required this.onAdd,
    required this.onUpdate,
    this.existingLog,
    this.initialOccurredAt,
    this.sosDraftSeconds,
    this.onDelete,
    this.onSaved,
  });

  final SeizureLogDto? existingLog;
  final DateTime? initialOccurredAt;
  final AddSeizureLogCallback onAdd;
  final UpdateSeizureLogCallback onUpdate;

  /// The SOS timer's length, offered when an SOS entry has none yet.
  final int? sosDraftSeconds;

  /// Removes [existingLog]. The sheet confirms first.
  final Future<bool> Function()? onDelete;

  /// Called with the saved start time after a successful save.
  final ValueChanged<DateTime>? onSaved;

  static const List<String> types = <String>[
    'Focal aware',
    'Focal impaired',
    'Tonic-clonic',
    'Not sure',
  ];

  static const List<String> triggers = <String>[
    'Missed dose',
    'Poor sleep',
    'Stress',
    'Illness',
    'Alcohol',
    'Flashing lights',
  ];

  static Future<void> show({
    required AddSeizureLogCallback onAdd,
    required UpdateSeizureLogCallback onUpdate,
    SeizureLogDto? existingLog,
    DateTime? initialOccurredAt,
    int? sosDraftSeconds,
    Future<bool> Function()? onDelete,
    ValueChanged<DateTime>? onSaved,
  }) => AppBottomSheet.show(
    context: Get.context!,
    builder: (_) => AddSeizureLogBottomSheet(
      onAdd: onAdd,
      onUpdate: onUpdate,
      existingLog: existingLog,
      initialOccurredAt: initialOccurredAt,
      sosDraftSeconds: sosDraftSeconds,
      onDelete: onDelete,
      onSaved: onSaved,
    ),
  );

  @override
  State<AddSeizureLogBottomSheet> createState() =>
      _AddSeizureLogBottomSheetState();
}

class _AddSeizureLogBottomSheetState extends State<AddSeizureLogBottomSheet> {
  final _formKey = GlobalKey<FormState>();

  late DateTime _occurredAt;
  int _minutes = 0;
  int _seconds = 0;
  int _maxMinutes = 99;
  String? _type;
  bool _rescue = false;
  final Set<String> _triggers = <String>{};
  final _otherTrigger = TextEditingController();
  final _notes = TextEditingController();

  // Details the sheet no longer asks for, kept unchanged.
  String? _severity;
  String? _awareness;
  final _aura = TextEditingController();
  final _injuries = TextEditingController();
  final _recovery = TextEditingController();
  final _location = TextEditingController();
  final Set<String> _kept = <String>{};

  bool _more = false;
  bool _isSaving = false;

  bool get _isEditing => widget.existingLog != null;
  bool get _fromSos => widget.existingLog?.alertFired ?? false;

  @override
  void initState() {
    super.initState();
    final SeizureLogDto? log = widget.existingLog;
    if (log == null) {
      _occurredAt = widget.initialOccurredAt ?? DateTime.now();
      return;
    }
    _occurredAt = log.occurredAt.toLocal();
    final int duration = (log.durationSeconds ?? 0) > 0
        ? log.durationSeconds!
        : widget.sosDraftSeconds ?? 0;
    _minutes = duration ~/ 60;
    _seconds = duration % 60;
    if (_minutes > _maxMinutes) _maxMinutes = _minutes;
    _type = _clean(log.seizureType);
    _rescue = log.rescueMedicationUsed;
    final List<String> unknown = <String>[];
    for (final String part in (log.trigger ?? '').split(',')) {
      final String value = part.trim();
      if (value.isEmpty) continue;
      final String? known = AddSeizureLogBottomSheet.triggers.firstWhereOrNull(
        (String t) => t.toLowerCase() == value.toLowerCase(),
      );
      if (known != null) {
        _triggers.add(known);
      } else {
        unknown.add(value);
      }
    }
    _otherTrigger.text = unknown.join(', ');
    _notes.text = log.notes ?? '';
    _severity = _clean(log.severity);
    _awareness = _clean(log.awareness);
    _aura.text = log.aura ?? '';
    _injuries.text = log.injuries ?? '';
    _recovery.text = log.recoveryMinutes?.toString() ?? '';
    _location.text = log.location ?? '';
    if (_severity != null) _kept.add('severity');
    if (_awareness != null) _kept.add('awareness');
    if (_aura.text.trim().isNotEmpty) _kept.add('aura');
    if (_injuries.text.trim().isNotEmpty) _kept.add('injuries');
    if (log.recoveryMinutes != null) _kept.add('recovery');
    if (_location.text.trim().isNotEmpty) _kept.add('location');
    _more =
        _triggers.isNotEmpty ||
        _otherTrigger.text.isNotEmpty ||
        _notes.text.trim().isNotEmpty ||
        _kept.isNotEmpty;
  }

  static String? _clean(String? value) {
    final String? trimmed = value?.trim();
    return trimmed == null || trimmed.isEmpty ? null : trimmed;
  }

  @override
  void dispose() {
    _otherTrigger.dispose();
    _notes.dispose();
    _aura.dispose();
    _injuries.dispose();
    _recovery.dispose();
    _location.dispose();
    super.dispose();
  }

  Future<void> _pickDateTime() async {
    HapticFeedback.selectionClick();
    final DateTime now = DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: _occurredAt.isAfter(now) ? now : _occurredAt,
      firstDate: DateTime(1900),
      lastDate: now,
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_occurredAt),
    );
    if (time == null) return;
    final DateTime picked = DateTime(
      date.year,
      date.month,
      date.day,
      time.hour,
      time.minute,
    );
    final DateTime latest = DateTime.now();
    setState(() => _occurredAt = picked.isAfter(latest) ? latest : picked);
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    HapticFeedback.selectionClick();
    setState(() => _isSaving = true);

    final int totalSeconds = (_minutes * 60 + _seconds).clamp(0, 99999);
    final int? recoveryMinutes = int.tryParse(_recovery.text.trim());
    final DateTime now = DateTime.now();
    final DateTime occurredAt = _occurredAt.isAfter(now) ? now : _occurredAt;
    final String trigger = <String>[
      for (final String t in AddSeizureLogBottomSheet.triggers)
        if (_triggers.contains(t)) t,
      if (_otherTrigger.text.trim().isNotEmpty) _otherTrigger.text.trim(),
    ].join(', ');

    final bool success;
    if (_isEditing) {
      success = await widget.onUpdate(
        id: widget.existingLog!.id,
        occurredAt: occurredAt,
        durationSeconds: totalSeconds > 0 ? totalSeconds : null,
        location: _location.text,
        trigger: trigger,
        notes: _notes.text,
        seizureType: _type,
        aura: _aura.text,
        severity: _severity,
        awareness: _awareness,
        injuries: _injuries.text,
        recoveryMinutes: recoveryMinutes,
        rescueMedicationUsed: _rescue,
        alertFired: widget.existingLog!.alertFired,
      );
    } else {
      success = await widget.onAdd(
        occurredAt: occurredAt,
        durationSeconds: totalSeconds > 0 ? totalSeconds : null,
        location: _location.text,
        trigger: trigger,
        notes: _notes.text,
        seizureType: _type,
        aura: _aura.text,
        severity: _severity,
        awareness: _awareness,
        injuries: _injuries.text,
        recoveryMinutes: recoveryMinutes,
        rescueMedicationUsed: _rescue,
      );
    }

    if (!mounted) return;
    setState(() => _isSaving = false);

    if (success) {
      widget.onSaved?.call(occurredAt);
      Navigator.of(context).maybePop();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not save. Try again.')),
      );
    }
  }

  Future<void> _delete() async {
    HapticFeedback.selectionClick();
    final bool? confirmed = context.design.neumorphic
        ? await showNeuConfirm(
            context,
            title: 'Remove this entry?',
            message: _fromSos
                ? 'It will be permanently deleted from your seizure log. The SOS stays in your alert history.'
                : 'It will be permanently deleted from your seizure log.',
            confirmLabel: 'Remove',
          )
        : await showDialog<bool>(
            context: context,
            builder: (BuildContext ctx) => AlertDialog(
              title: const Text('Remove this entry?'),
              content: Text(
                _fromSos
                    ? 'It will be permanently deleted from your seizure log. The SOS stays in your alert history.'
                    : 'It will be permanently deleted from your seizure log.',
              ),
              actions: <Widget>[
                TextButton(
                  onPressed: () => Navigator.of(ctx).pop(false),
                  child: const Text('Cancel'),
                ),
                TextButton(
                  onPressed: () => Navigator.of(ctx).pop(true),
                  style: TextButton.styleFrom(
                    foregroundColor: Theme.of(ctx).colorScheme.error,
                  ),
                  child: const Text('Remove'),
                ),
              ],
            ),
          );
    if (confirmed != true || !mounted) return;
    setState(() => _isSaving = true);
    final bool removed = await widget.onDelete!();
    if (!mounted) return;
    setState(() => _isSaving = false);
    if (removed) {
      Navigator.of(context).maybePop();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not remove. Try again.')),
      );
    }
  }

  /// setState for the Neumorphic build in `neu_add_seizure_log_sheet.dart`.
  void _set(VoidCallback fn) => setState(fn);

  String _startedText(BuildContext context) {
    final MaterialLocalizations l = MaterialLocalizations.of(context);
    final String time = l.formatTimeOfDay(
      TimeOfDay.fromDateTime(_occurredAt),
      alwaysUse24HourFormat: true,
    );
    return '${l.formatMediumDate(_occurredAt)} · $time';
  }

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    final List<String> typeOptions = <String>[
      ...AddSeizureLogBottomSheet.types,
      if (_type != null && !AddSeizureLogBottomSheet.types.contains(_type))
        _type!,
    ];
    if (context.design.neumorphic) return _buildNeu(context, typeOptions);
    return AppBottomSheetContent(
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: Dimensions.sixteen,
          children: [
            Row(
              children: <Widget>[
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(
                      _isEditing ? 'Edit seizure' : 'Log a seizure',
                      style: text.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                TextButton(
                  onPressed: _isSaving
                      ? null
                      : () => Navigator.of(context).maybePop(),
                  child: const Text('Close'),
                ),
              ],
            ),
            if (_fromSos)
              Container(
                padding: const EdgeInsets.all(Dimensions.fourteen),
                decoration: BoxDecoration(
                  border: Border.all(color: context.ink),
                  borderRadius: BorderRadius.circular(Dimensions.sixteen),
                ),
                child: Text(
                  widget.sosDraftSeconds != null &&
                          (widget.existingLog!.durationSeconds ?? 0) <= 0
                      ? 'Started from your SOS. Time and length came from the SOS timer. Add what you remember, or remove it if it was not a seizure.'
                      : 'Started from your SOS. Add what you remember, or remove it if it was not a seizure.',
                  style: text.bodyMedium,
                ),
              ),
            _Labelled(
              label: 'Started',
              child: OutlinedButton.icon(
                key: const ValueKey('entry-started'),
                onPressed: _isSaving ? null : _pickDateTime,
                icon: const Icon(Icons.schedule),
                label: Text(
                  _startedText(context),
                  style: text.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    fontFeatures: const <FontFeature>[
                      FontFeature.tabularFigures(),
                    ],
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  alignment: AlignmentDirectional.centerStart,
                  minimumSize: const Size.fromHeight(Dimensions.fortyEight),
                ),
              ),
            ),
            _Labelled(
              label: 'How long it lasted',
              child: Row(
                spacing: Dimensions.eight,
                children: [
                  Expanded(
                    child: DurationStepperField(
                      key: const ValueKey('entry-duration-minutes'),
                      value: _minutes,
                      label: 'Minutes',
                      maxValue: _maxMinutes,
                      onChanged: (int value) {
                        HapticFeedback.selectionClick();
                        setState(() => _minutes = value);
                      },
                    ),
                  ),
                  Expanded(
                    child: DurationStepperField(
                      key: const ValueKey('entry-duration-seconds'),
                      value: _seconds,
                      label: 'Seconds',
                      maxValue: 59,
                      onChanged: (int value) {
                        HapticFeedback.selectionClick();
                        setState(() => _seconds = value);
                      },
                    ),
                  ),
                ],
              ),
            ),
            _Labelled(
              label: 'Type',
              hint: 'optional',
              child: ChoiceSegments<String>(
                key: const ValueKey('entry-type'),
                columns: 2,
                semanticsLabel: 'Type',
                options: <ChoiceOption<String>>[
                  for (final String t in typeOptions) ChoiceOption(t, t),
                ],
                selected: _type,
                onChanged: _isSaving
                    ? null
                    : (String? value) => setState(() => _type = value),
              ),
            ),
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              activeTrackColor: context.ink,
              title: Text(
                'Rescue medication used',
                style: text.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
              ),
              value: _rescue,
              onChanged: _isSaving
                  ? null
                  : (bool value) {
                      HapticFeedback.selectionClick();
                      setState(() => _rescue = value);
                    },
            ),
            if (!_more)
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton(
                  onPressed: () {
                    HapticFeedback.selectionClick();
                    setState(() => _more = true);
                  },
                  child: const Text('+ Triggers and notes'),
                ),
              )
            else
              ..._moreFields(context),
            SizedBox(
              height: 56,
              child: ElevatedButton(
                onPressed: _isSaving ? null : _save,
                style: ElevatedButton.styleFrom(shape: const StadiumBorder()),
                child: _isSaving
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: AppLoader(strokeWidth: 2),
                      )
                    : Text(_isEditing ? 'Save changes' : 'Save seizure'),
              ),
            ),
            if (_isEditing && widget.onDelete != null)
              TextButton(
                onPressed: _isSaving ? null : _delete,
                child: const Text('Remove entry'),
              ),
          ],
        ),
      ),
    );
  }

  List<Widget> _moreFields(BuildContext context) => <Widget>[
    _Labelled(
      label: 'Possible triggers',
      child: Wrap(
        spacing: Dimensions.six,
        runSpacing: Dimensions.six,
        children: <Widget>[
          for (final String t in AddSeizureLogBottomSheet.triggers)
            FilterChip(
              label: Text(t),
              selected: _triggers.contains(t),
              showCheckmark: false,
              selectedColor: context.ink,
              labelStyle: TextStyle(
                color: _triggers.contains(t) ? context.paper : context.ink,
                fontWeight: FontWeight.w600,
              ),
              shape: const StadiumBorder(),
              materialTapTargetSize: MaterialTapTargetSize.padded,
              onSelected: (bool on) {
                HapticFeedback.selectionClick();
                setState(() => on ? _triggers.add(t) : _triggers.remove(t));
              },
            ),
        ],
      ),
    ),
    TextFormField(
      controller: _otherTrigger,
      textCapitalization: TextCapitalization.sentences,
      decoration: const InputDecoration(labelText: 'Other triggers'),
    ),
    TextFormField(
      controller: _notes,
      minLines: 3,
      maxLines: 6,
      textCapitalization: TextCapitalization.sentences,
      decoration: const InputDecoration(
        labelText: 'Notes',
        hintText: 'Aura, injuries, recovery time…',
      ),
    ),
    if (_kept.isNotEmpty)
      Text(
        'Also recorded',
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
          fontWeight: FontWeight.w600,
          color: context.secondaryInk,
        ),
      ),
    if (_kept.contains('severity'))
      _ClinicalChoice(
        label: 'Severity',
        value: _severity,
        options: const <String>['Mild', 'Moderate', 'Severe'],
        onChanged: (String? value) => setState(() => _severity = value),
      ),
    if (_kept.contains('awareness'))
      _ClinicalChoice(
        label: 'Awareness',
        value: _awareness,
        options: const <String>['Aware', 'Impaired', 'Unconscious', 'Unknown'],
        onChanged: (String? value) => setState(() => _awareness = value),
      ),
    if (_kept.contains('aura'))
      TextFormField(
        controller: _aura,
        textCapitalization: TextCapitalization.sentences,
        decoration: const InputDecoration(labelText: 'Aura or warning signs'),
      ),
    if (_kept.contains('injuries'))
      TextFormField(
        controller: _injuries,
        textCapitalization: TextCapitalization.sentences,
        decoration: const InputDecoration(
          labelText: 'Injuries or complications',
        ),
      ),
    if (_kept.contains('recovery'))
      TextFormField(
        controller: _recovery,
        keyboardType: TextInputType.number,
        inputFormatters: <TextInputFormatter>[
          FilteringTextInputFormatter.digitsOnly,
          const _MaxValueFormatter(1440),
        ],
        decoration: const InputDecoration(
          labelText: 'Recovery time in minutes',
        ),
      ),
    if (_kept.contains('location'))
      TextFormField(
        controller: _location,
        textCapitalization: TextCapitalization.words,
        decoration: const InputDecoration(labelText: 'Location'),
      ),
  ];
}

class _Labelled extends StatelessWidget {
  const _Labelled({required this.label, required this.child, this.hint});
  final String label;
  final String? hint;
  final Widget child;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: Dimensions.eight,
    children: <Widget>[
      Text.rich(
        TextSpan(
          text: label,
          children: <InlineSpan>[
            if (hint != null)
              TextSpan(
                text: ' · $hint',
                style: TextStyle(
                  fontWeight: FontWeight.w400,
                  color: context.secondaryInk,
                ),
              ),
          ],
        ),
        style: Theme.of(
          context,
        ).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
      ),
      child,
    ],
  );
}

class _MaxValueFormatter extends TextInputFormatter {
  const _MaxValueFormatter(this.max);
  final int max;

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    if (newValue.text.isEmpty) return newValue;
    final value = int.tryParse(newValue.text) ?? 0;
    return value > max ? oldValue : newValue;
  }
}

class _ClinicalChoice extends StatelessWidget {
  const _ClinicalChoice({
    required this.label,
    required this.value,
    required this.options,
    required this.onChanged,
  });
  final String label;
  final String? value;
  final List<String> options;
  final ValueChanged<String?> onChanged;
  @override
  Widget build(BuildContext context) => DropdownButtonFormField<String>(
    initialValue: value,
    isExpanded: true,
    isDense: false,
    itemHeight: null,
    decoration: InputDecoration(labelText: label),
    items: <String>{...options, ?value}
        .map((option) => DropdownMenuItem(value: option, child: Text(option)))
        .toList(),
    onChanged: onChanged,
  );
}
