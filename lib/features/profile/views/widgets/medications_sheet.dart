import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:seizure_app/core/constants/dimensions.dart';
import 'package:seizure_app/core/dtos/medication_reminder_dto.dart';
import 'package:seizure_app/core/dtos/user_dto.dart';
import 'package:seizure_app/core/helpers/reminder_schedule.dart';
import 'package:seizure_app/core/routes/app_routes.dart';
import 'package:seizure_app/core/themes/app_palette.dart';
import 'package:seizure_app/core/widgets/bottom_sheet/app_bottom_sheet.dart';

typedef SaveMedicationsCallback = Future<bool> Function(List<String> names);

/// Profile › Medications: both medication lists in one place.
///
/// The app keeps two lists and this sheet does not merge them: the names on
/// the medical card (`users/{uid}.medications`) and the reminder schedule
/// (`medicationReminders`, managed in Reminders). The card list is edited
/// here; reminders open their own screen.
class MedicationsSheet extends StatefulWidget {
  const MedicationsSheet({
    super.key,
    required this.user,
    required this.onSave,
    this.onOpenReminders,
  });

  final UserDto user;
  final SaveMedicationsCallback onSave;

  /// Opens Reminders; defaults to the reminders route.
  final VoidCallback? onOpenReminders;

  static Future<void> show(
    BuildContext context, {
    required UserDto user,
    required SaveMedicationsCallback onSave,
    VoidCallback? onOpenReminders,
  }) => AppBottomSheet.show<void>(
    context: context,
    builder: (_) => MedicationsSheet(
      user: user,
      onSave: onSave,
      onOpenReminders: onOpenReminders,
    ),
  );

  @override
  State<MedicationsSheet> createState() => _MedicationsSheetState();
}

class _MedicationsSheetState extends State<MedicationsSheet> {
  late final List<String> _names = <String>[
    ...?widget.user.medications?.where((String m) => m.trim().isNotEmpty),
  ];
  final TextEditingController _add = TextEditingController();
  bool _saving = false;
  bool _changed = false;

  @override
  void initState() {
    super.initState();
    // "Save list" is enabled by a typed name too.
    _add.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _add.dispose();
    super.dispose();
  }

  void _addName() {
    final String name = _add.text.trim();
    if (name.isEmpty) return;
    HapticFeedback.selectionClick();
    setState(() {
      _names.add(name);
      _changed = true;
      _add.clear();
    });
  }

  Future<void> _remove(String name) async {
    final bool confirmed =
        await showDialog<bool>(
          context: context,
          builder: (BuildContext ctx) => AlertDialog(
            title: Text('Remove $name?'),
            content: const Text(
              'It will no longer show on your medical card. Reminders for it '
              'are not changed.',
            ),
            actions: <Widget>[
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(false),
                child: const Text('Cancel'),
              ),
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(true),
                child: const Text('Remove'),
              ),
            ],
          ),
        ) ??
        false;
    if (!confirmed || !mounted) return;
    setState(() {
      _names.remove(name);
      _changed = true;
    });
  }

  Future<void> _save() async {
    if (_saving) return;
    HapticFeedback.selectionClick();
    final String pending = _add.text.trim();
    final List<String> names = <String>[
      ..._names,
      if (pending.isNotEmpty) pending,
    ];
    setState(() => _saving = true);
    bool saved;
    try {
      saved = await widget.onSave(names);
    } catch (_) {
      saved = false;
    }
    if (!mounted) return;
    setState(() => _saving = false);
    if (saved) {
      Navigator.of(context).pop();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Your medications could not be saved. Try again.'),
        ),
      );
    }
  }

  void _openReminders() {
    Navigator.of(context).pop();
    final VoidCallback? open = widget.onOpenReminders;
    if (open != null) {
      open();
    } else {
      Get.toNamed<void>(AppRoutes.reminders);
    }
  }

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    final List<MedicationReminderDto> reminders = widget
        .user
        .medicationReminders
        .where((MedicationReminderDto r) => r.isMedicine)
        .toList();
    return AppBottomSheetContent(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Semantics(
            header: true,
            child: Text(
              'Medications',
              style: text.titleLarge?.copyWith(fontWeight: FontWeight.w700),
            ),
          ),
          const SizedBox(height: Dimensions.twenty),
          _Heading('On your medical card'),
          const SizedBox(height: Dimensions.four),
          Text(
            'Bystanders see these during an SOS.',
            style: text.bodySmall?.copyWith(color: context.secondaryInk),
          ),
          const SizedBox(height: Dimensions.eight),
          if (_names.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: Dimensions.eight),
              child: Text(
                'None added yet.',
                style: text.bodyMedium?.copyWith(color: context.secondaryInk),
              ),
            )
          else
            for (final String name in _names)
              Row(
                children: <Widget>[
                  Expanded(child: Text(name, style: text.bodyLarge)),
                  IconButton(
                    tooltip: 'Remove $name',
                    onPressed: _saving ? null : () => _remove(name),
                    icon: Icon(Icons.close, color: context.secondaryInk),
                  ),
                ],
              ),
          const SizedBox(height: Dimensions.eight),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(
                child: TextField(
                  controller: _add,
                  textCapitalization: TextCapitalization.sentences,
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => _addName(),
                  decoration: const InputDecoration(
                    labelText: 'Add a medication',
                    hintText: 'Name and dose',
                  ),
                ),
              ),
              const SizedBox(width: Dimensions.eight),
              Padding(
                padding: const EdgeInsets.only(top: Dimensions.four),
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(64, 52),
                  ),
                  onPressed: _saving ? null : _addName,
                  child: const Text('Add'),
                ),
              ),
            ],
          ),
          const SizedBox(height: Dimensions.sixteen),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              minimumSize: const Size.fromHeight(52),
            ),
            onPressed: _saving || (!_changed && _add.text.trim().isEmpty)
                ? null
                : _save,
            child: Text(_saving ? 'Saving…' : 'Save list'),
          ),
          const SizedBox(height: Dimensions.twentyFour),
          _Heading('Reminders'),
          const SizedBox(height: Dimensions.four),
          Text(
            reminders.isEmpty
                ? 'No medication reminders yet.'
                : '${reminders.length} '
                      '${reminders.length == 1 ? 'reminder' : 'reminders'}, '
                      'kept in their own list.',
            style: text.bodySmall?.copyWith(color: context.secondaryInk),
          ),
          const SizedBox(height: Dimensions.eight),
          for (final MedicationReminderDto reminder in reminders)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: Dimensions.four),
              child: Text(
                '${reminder.name}${reminder.dose == null || reminder.dose!.trim().isEmpty ? '' : ' ${reminder.dose}'}'
                ' · ${reminder.enabled ? reminderScheduleLabel(reminder) : 'Off'}',
                style: text.bodyMedium,
              ),
            ),
          const SizedBox(height: Dimensions.eight),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(52),
            ),
            onPressed: _openReminders,
            icon: const Icon(Icons.notifications_active_outlined),
            label: const Text('Manage reminders'),
          ),
        ],
      ),
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: Text(
      text,
      style: Theme.of(
        context,
      ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
    ),
  );
}
