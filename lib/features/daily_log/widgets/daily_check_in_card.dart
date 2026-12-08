import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/constants/dimensions.dart';
import '../../../core/dtos/daily_log_dto.dart';
import '../../../core/themes/app_palette.dart';
import '../../../core/widgets/choice_segments.dart';
import '../../../core/widgets/neu/neu.dart';
import '../../seizure_log/widgets/neu_log_parts.dart';
import '../view_models/daily_log_view_model.dart';

part 'neu_daily_check_in_card.dart';

/// The day's check-in: sleep, sleep quality, mood, stress, a note and, on a
/// day with no seizure entries, "No seizures this day". It saves as you go
/// (debounced) and shows a quiet status instead of a Save button. Leaving a
/// scale unselected means not recorded; tapping the chosen option clears it.
class DailyCheckInCard extends StatefulWidget {
  const DailyCheckInCard({
    super.key,
    required this.controller,
    required this.date,
    this.entry,
    required this.hasSeizures,
    this.seizuresKnown = true,
  });
  final DailyLogViewModel controller;
  final DateTime date;
  final DailyLogDto? entry;
  final bool hasSeizures;

  /// False while the day's seizure entries are loading or failed to load.
  final bool seizuresKnown;

  /// How long the card waits after the last change before it saves.
  static const Duration debounce = Duration(milliseconds: 800);

  static const Map<String, String> qualityLabels = {
    'poor': 'Poor',
    'fair': 'Fair',
    'good': 'Good',
  };
  static const Map<String, String> moodLabels = {
    'low': 'Low',
    'neutral': 'Okay',
    'good': 'Good',
  };
  static const Map<String, String> stressLabels = {
    'low': 'Low',
    'moderate': 'Some',
    'high': 'High',
  };

  @override
  State<DailyCheckInCard> createState() => DailyCheckInCardState();
}

class DailyCheckInCardState extends State<DailyCheckInCard> {
  final notes = TextEditingController();
  final effects = TextEditingController();
  int? sleepMinutes;
  String? quality, mood, stress;
  bool none = false;
  bool noteOpen = false;
  DailyLogDto? expected;

  Timer? _timer;
  Future<bool>? _inFlight;
  bool _pending = false;
  bool _failed = false;

  /// Changes not yet stored, or a save that failed.
  bool get dirty => _pending || _failed || (_timer?.isActive ?? false);

  @override
  void initState() {
    super.initState();
    _reset();
  }

  void _reset() {
    expected = widget.entry;
    sleepMinutes = expected?.sleepMinutes;
    quality = expected?.sleepQuality;
    mood = expected?.mood;
    stress = expected?.stress;
    none = expected?.noSeizuresReported ?? false;
    notes.text = expected?.notes ?? '';
    effects.text = expected?.sideEffects ?? '';
    _pending = false;
    _failed = false;
  }

  @override
  void didUpdateWidget(covariant DailyCheckInCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.date != widget.date) {
      // The view flushes before the date changes; this catches anything
      // left so a change is never silently dropped.
      if (_pending) _saveInBackground(oldWidget.date);
      _timer?.cancel();
      noteOpen = false;
      _reset();
    } else if (!dirty && _inFlight == null && oldWidget.entry != widget.entry) {
      _reset();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    if (_pending) _saveInBackground(widget.date);
    notes.dispose();
    effects.dispose();
    super.dispose();
  }

  DailyLogDto _draft(DateTime date) => DailyLogDto(
    date: date,
    sleepMinutes: sleepMinutes,
    sleepQuality: quality,
    mood: mood,
    stress: stress,
    sideEffects: effects.text.trim(),
    notes: notes.text.trim(),
    // Unknown seizures: keep what was saved rather than guess.
    noSeizuresReported: widget.seizuresKnown
        ? !widget.hasSeizures && none
        : none,
  );

  /// Saves without waiting, for when the card is going away. The view model
  /// outlives the card.
  void _saveInBackground(DateTime date) {
    final DailyLogDto draft = _draft(date);
    final DailyLogDto? previous = expected;
    if (draft.hasDetails) {
      unawaited(widget.controller.save(draft, previous));
    } else if (previous != null) {
      unawaited(widget.controller.remove(previous));
    }
    _pending = false;
  }

  void _change(VoidCallback action, {bool haptic = true}) {
    if (haptic) HapticFeedback.selectionClick();
    setState(() {
      action();
      _pending = true;
      _failed = false;
    });
    _timer?.cancel();
    _timer = Timer(DailyCheckInCard.debounce, flush);
  }

  /// Waits for a save already on its way, if any.
  Future<void> _settled() async {
    final Future<bool>? pending = _inFlight;
    if (pending == null) return;
    try {
      await pending;
    } catch (_) {
      // flush reports its own failure.
    }
  }

  /// Stores any pending change now. Returns false when it could not be
  /// saved; the card keeps the change and offers a retry.
  Future<bool> flush() async {
    _timer?.cancel();
    await _settled();
    if (!_pending) return !_failed;
    _pending = false;
    final DateTime date = widget.date;
    final DailyLogDto draft = _draft(date);
    final DailyLogDto? previous = expected;
    if (!draft.hasDetails && previous == null) {
      if (mounted) setState(() => _failed = false);
      return true;
    }
    final Future<bool> write = draft.hasDetails
        ? widget.controller.save(draft, previous)
        : widget.controller.remove(previous!);
    setState(() {
      _inFlight = write;
    });
    bool ok;
    try {
      ok = await write;
    } catch (_) {
      ok = false;
    } finally {
      _inFlight = null;
    }
    if (!mounted) return ok;
    if (widget.date != date) {
      setState(() {});
      return ok;
    }
    setState(() {
      if (ok) {
        expected = widget.controller.entry.value;
        _failed = false;
      } else {
        _failed = true;
        _pending = true;
      }
    });
    if (!ok) _offerRetry();
    return ok;
  }

  /// setState for the Neumorphic build in `neu_daily_check_in_card.dart`.
  void _set(VoidCallback fn) => setState(fn);

  /// Drops unsaved changes, when the person chose to leave the day anyway.
  void discard() {
    _timer?.cancel();
    _pending = false;
    _failed = false;
  }

  void _offerRetry() {
    final ScaffoldMessengerState? messenger = ScaffoldMessenger.maybeOf(
      context,
    );
    messenger?.hideCurrentSnackBar();
    messenger?.showSnackBar(
      SnackBar(
        content: const Text('Check-in not saved. Check your connection.'),
        duration: const Duration(seconds: 8),
        action: SnackBarAction(label: 'Retry', onPressed: retry),
      ),
    );
  }

  /// Saves again against the latest stored revision, so a change made on
  /// another device does not block this one forever.
  Future<bool> retry() async {
    final DateTime date = widget.date;
    final DailyLogDto? latest = await widget.controller.fetch(date);
    if (!mounted || widget.date != date) return false;
    expected = latest;
    _pending = true;
    return flush();
  }

  Future<void> _remove() async {
    HapticFeedback.selectionClick();
    final bool? confirmed = context.design.neumorphic
        ? await showNeuConfirm(
            context,
            title: 'Remove daily check-in?',
            message:
                'This removes the sleep, mood, stress, side effects and notes for this day. Seizure and cycle entries are kept.',
            confirmLabel: 'Remove',
          )
        : await showDialog<bool>(
            context: context,
            builder: (ctx) => AlertDialog(
              title: const Text('Remove daily check-in?'),
              content: const Text(
                'This removes the sleep, mood, stress, side effects and notes for this day. Seizure and cycle entries are kept.',
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx, false),
                  child: const Text('Cancel'),
                ),
                TextButton(
                  onPressed: () => Navigator.pop(ctx, true),
                  child: const Text('Remove'),
                ),
              ],
            ),
          );
    if (confirmed != true || !mounted) return;
    _timer?.cancel();
    await _settled();
    final DailyLogDto? previous = expected;
    if (previous == null) {
      setState(_reset);
      return;
    }
    final bool removed = await widget.controller.remove(previous);
    if (!mounted) return;
    if (removed) {
      setState(() {
        expected = null;
        _reset();
        noteOpen = false;
      });
    } else {
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        const SnackBar(content: Text('Could not remove. Try again.')),
      );
    }
  }

  String get _status {
    if (_inFlight != null || (_timer?.isActive ?? false)) return 'Saving…';
    if (_failed) return 'Not saved';
    if (expected != null) return 'Saved ✓';
    return 'Optional';
  }

  static String _hours(int minutes) => (minutes / 60)
      .toStringAsFixed(2)
      .replaceFirst(RegExp(r'0+$'), '')
      .replaceFirst(RegExp(r'\.$'), '');

  void _stepSleep(int delta) {
    _change(() {
      final int? current = sleepMinutes;
      if (current == null) {
        sleepMinutes = 7 * 60;
        return;
      }
      // Step to the next half hour, so an odd stored value lines up.
      final int next = delta > 0
          ? (current ~/ 30 + 1) * 30
          : ((current - 1) ~/ 30) * 30;
      sleepMinutes = next.clamp(0, 24 * 60);
    });
  }

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    final String status = _status;
    final bool showNote =
        noteOpen || notes.text.isNotEmpty || effects.text.isNotEmpty;
    if (context.design.neumorphic) return _buildNeu(context, status, showNote);
    return Container(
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
          spacing: Dimensions.sixteen,
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: Dimensions.twelve,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    'Check-in',
                    style: text.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Semantics(
                  liveRegion: true,
                  label: status.replaceAll(' ✓', ''),
                  excludeSemantics: true,
                  child: Text(
                    status,
                    key: const ValueKey('check-in-status'),
                    style: text.bodySmall?.copyWith(
                      color: context.secondaryInk,
                    ),
                  ),
                ),
              ],
            ),
            if (!widget.seizuresKnown)
              Text(
                'Checking seizure entries for this day…',
                style: text.bodySmall?.copyWith(color: context.secondaryInk),
              )
            else if (!widget.hasSeizures)
              SwitchListTile.adaptive(
                key: const ValueKey('no-seizures-switch'),
                contentPadding: EdgeInsets.zero,
                activeTrackColor: context.ink,
                title: Text(
                  'No seizures this day',
                  style: text.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
                ),
                subtitle: Text(
                  'Confirms none happened, not just that none were logged.',
                  style: text.bodySmall?.copyWith(color: context.secondaryInk),
                ),
                value: none,
                onChanged: (bool v) => _change(() => none = v),
              ),
            _SleepStepper(
              minutes: sleepMinutes,
              text: sleepMinutes == null ? '–' : _hours(sleepMinutes!),
              onLess: sleepMinutes == 0 ? null : () => _stepSleep(-30),
              onMore: sleepMinutes == 24 * 60 ? null : () => _stepSleep(30),
              onClear: sleepMinutes == null
                  ? null
                  : () => _change(() => sleepMinutes = null),
            ),
            _Scale(
              label: 'Sleep quality',
              labels: DailyCheckInCard.qualityLabels,
              selected: quality,
              onChanged: (String? v) =>
                  _change(() => quality = v, haptic: false),
            ),
            _Scale(
              label: 'Mood',
              labels: DailyCheckInCard.moodLabels,
              selected: mood,
              onChanged: (String? v) => _change(() => mood = v, haptic: false),
            ),
            _Scale(
              label: 'Stress',
              labels: DailyCheckInCard.stressLabels,
              selected: stress,
              onChanged: (String? v) =>
                  _change(() => stress = v, haptic: false),
            ),
            if (showNote) ...[
              TextField(
                controller: notes,
                autofocus: noteOpen && notes.text.isEmpty,
                maxLength: 500,
                minLines: 2,
                maxLines: 6,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Note',
                  hintText: 'Side effects, missed doses, anything else',
                ),
                onChanged: (_) => _change(() {}, haptic: false),
              ),
              if (effects.text.isNotEmpty ||
                  (expected?.sideEffects ?? '').isNotEmpty)
                TextField(
                  controller: effects,
                  maxLength: 200,
                  minLines: 1,
                  maxLines: 4,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(labelText: 'Side effects'),
                  onChanged: (_) => _change(() {}, haptic: false),
                ),
            ] else
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton(
                  onPressed: () {
                    HapticFeedback.selectionClick();
                    setState(() => noteOpen = true);
                  },
                  child: const Text('+ Add a note'),
                ),
              ),
            Text(
              'Saves as you go. Check-ins are private: they never appear on your Medical card or reports.',
              style: text.bodySmall?.copyWith(color: context.secondaryInk),
            ),
            if (expected != null)
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton(
                  onPressed: _inFlight != null ? null : _remove,
                  child: const Text('Remove check-in'),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _SleepStepper extends StatelessWidget {
  const _SleepStepper({
    required this.minutes,
    required this.text,
    required this.onLess,
    required this.onMore,
    required this.onClear,
  });
  final int? minutes;
  final String text;
  final VoidCallback? onLess, onMore, onClear;

  @override
  Widget build(BuildContext context) {
    final TextTheme theme = Theme.of(context).textTheme;
    final Widget label = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: Dimensions.two,
      children: [
        Text(
          'Sleep last night',
          style: theme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
        ),
        Text(
          minutes == null ? 'Hours · not recorded' : 'Hours',
          style: theme.bodySmall?.copyWith(color: context.secondaryInk),
        ),
        if (onClear != null)
          TextButton(
            onPressed: onClear,
            style: TextButton.styleFrom(
              padding: EdgeInsets.zero,
              alignment: AlignmentDirectional.centerStart,
            ),
            child: const Text('Clear'),
          ),
      ],
    );
    final Widget stepper = Row(
      mainAxisSize: MainAxisSize.min,
      spacing: Dimensions.four,
      children: [
        IconButton.outlined(
          tooltip: 'Less sleep',
          onPressed: onLess,
          icon: const Icon(Icons.remove),
        ),
        Flexible(
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 56),
            child: Semantics(
              label: 'Sleep hours',
              value: minutes == null ? 'not recorded' : '$text hours',
              liveRegion: true,
              excludeSemantics: true,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  text,
                  key: const ValueKey('sleep-hours'),
                  textAlign: TextAlign.center,
                  textScaler: MediaQuery.textScalerOf(
                    context,
                  ).clamp(maxScaleFactor: 1.5),
                  style: context.design.displayFace(
                    TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w700,
                      height: 1,
                      color: context.ink,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        IconButton.outlined(
          tooltip: 'More sleep',
          onPressed: onMore,
          icon: const Icon(Icons.add),
        ),
      ],
    );
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: Dimensions.twelve,
      runSpacing: Dimensions.eight,
      children: [label, stepper],
    );
  }
}

class _Scale extends StatelessWidget {
  const _Scale({
    required this.label,
    required this.labels,
    required this.selected,
    required this.onChanged,
  });
  final String label;
  final Map<String, String> labels;
  final String? selected;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: Dimensions.eight,
    children: [
      Text(
        label,
        style: Theme.of(
          context,
        ).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
      ),
      ChoiceSegments<String>(
        key: ValueKey('scale-$label'),
        semanticsLabel: label,
        options: [
          for (final MapEntry<String, String> e in labels.entries)
            ChoiceOption(e.key, e.value),
        ],
        selected: selected,
        onChanged: onChanged,
      ),
    ],
  );
}
