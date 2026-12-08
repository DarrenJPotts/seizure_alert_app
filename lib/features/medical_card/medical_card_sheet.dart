import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import 'package:seizure_app/core/constants/dimensions.dart';
import 'package:seizure_app/core/dtos/user_dto.dart';
import 'package:seizure_app/core/themes/app_palette.dart';
import 'package:seizure_app/core/widgets/bottom_sheet/app_bottom_sheet.dart';
import 'package:seizure_app/core/widgets/settings/neu_settings.dart';
import 'models/medical_card_data.dart';
import 'widgets/medical_card_preview.dart';
import 'widgets/neu_medical_card_preview.dart';

typedef SaveMedicalCardCallback =
    Future<bool> Function({
      String? bloodType,
      String? seizureType,
      String? emergencyNote,
    });

/// The medical card in one sheet: the fields it is made from, a live
/// preview, what to include when sharing, and Share. Medications come from
/// the Medications list and the rescue medication, plan and call guidance
/// from the seizure plan; they show in the preview but are edited there.
///
/// Sharing keeps its rules: an explicit allowlist ([MedicalCardData]), only
/// the details ticked under "Include when sharing", plain text, and a
/// confirmation that says recipients can keep or forward a copy.
class MedicalCardSheet extends StatefulWidget {
  const MedicalCardSheet({
    super.key,
    required this.user,
    required this.onSave,
    this.share,
  });

  final UserDto user;
  final SaveMedicalCardCallback onSave;
  final Future<ShareResult> Function(ShareParams)? share;

  static Future<void> show(
    BuildContext context, {
    required UserDto user,
    required SaveMedicalCardCallback onSave,
  }) => AppBottomSheet.show<void>(
    context: context,
    builder: (_) => MedicalCardSheet(user: user, onSave: onSave),
  );

  @override
  State<MedicalCardSheet> createState() => _MedicalCardSheetState();
}

class _MedicalCardSheetState extends State<MedicalCardSheet> {
  static const List<String> _bloodTypes = <String>[
    'A+',
    'A-',
    'B+',
    'B-',
    'O+',
    'O-',
    'AB+',
    'AB-',
  ];

  late final TextEditingController _seizureType = TextEditingController(
    text: widget.user.seizureType ?? '',
  );
  late final TextEditingController _note = TextEditingController(
    text: widget.user.emergencyNote ?? '',
  );
  late String? _bloodType = _bloodTypes.contains(widget.user.bloodType)
      ? widget.user.bloodType
      : null;

  final Set<MedicalCardField> _fields = MedicalCardField.values.toSet();
  bool _saving = false;
  bool _sharing = false;

  @override
  void initState() {
    super.initState();
    _seizureType.addListener(_changed);
    _note.addListener(_changed);
  }

  @override
  void dispose() {
    _seizureType.dispose();
    _note.dispose();
    super.dispose();
  }

  void _changed() => setState(() {});

  String? _clean(String value) => value.trim().isEmpty ? null : value.trim();

  /// The card as it would read with the edits so far.
  MedicalCardData get _data => MedicalCardData(
    UserDto.fromMap(<String, dynamic>{
      ...widget.user.toMap(),
      'bloodType': _bloodType,
      'seizureType': _clean(_seizureType.text),
      'emergencyNote': _clean(_note.text),
    }),
  );

  Future<void> _save() async {
    if (_saving) return;
    HapticFeedback.selectionClick();
    setState(() => _saving = true);
    bool saved;
    try {
      saved = await widget.onSave(
        bloodType: _bloodType,
        seizureType: _clean(_seizureType.text),
        emergencyNote: _clean(_note.text),
      );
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
          content: Text('Your medical card could not be saved. Try again.'),
        ),
      );
    }
  }

  Future<void> _share() async {
    final MedicalCardData data = _data;
    if (_sharing || data.selected(_fields).isEmpty) return;
    HapticFeedback.selectionClick();
    setState(() => _sharing = true);
    try {
      final bool? confirmed = await showDialog<bool>(
        context: context,
        builder: (BuildContext dialogContext) => AlertDialog(
          scrollable: true,
          title: const Text('Share medical information?'),
          content: const Text(
            'Only the details shown on this card will be shared as text. '
            'Choose a trusted recipient. They can keep or forward a copy, and '
            'deleting your account will not remove their copy. The app you '
            'choose may process information outside South Africa.',
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Share'),
            ),
          ],
        ),
      );
      if (confirmed != true || !mounted) return;
      final RenderBox? box = context.findRenderObject() as RenderBox?;
      final ShareParams params = ShareParams(
        subject: 'Medical card',
        text: data.shareText(_fields),
        sharePositionOrigin: box == null
            ? null
            : box.localToGlobal(Offset.zero) & box.size,
      );
      await (widget.share ?? SharePlus.instance.share)(params);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('The medical card could not be shared. Try again.'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
  }

  /// Neumorphic (board Medical card sheet): the inverted preview, the
  /// fields in inset wells, Save card, what to include, Share a copy.
  Widget _neu(
    BuildContext context,
    MedicalCardData data,
    Map<MedicalCardField, String> shown,
  ) => NeuSheetContent(
    children: <Widget>[
      NeuSheetHeader(title: 'Medical card', busy: _saving),
      Semantics(
        label: 'Card preview',
        container: true,
        child: NeuMedicalCardPreview(details: shown),
      ),
      const NeuNote(
        'Shown to bystanders during an SOS. Every field is optional. '
        'Medications come from your Medications list; rescue medication '
        'and when to call for help come from your seizure plan.',
      ),
      NeuTextField(
        label: 'Seizure type',
        controller: _seizureType,
        hint: 'e.g. Focal, tonic-clonic',
        textCapitalization: TextCapitalization.sentences,
      ),
      NeuDropdown<String?>(
        label: 'Blood type',
        value: _bloodType,
        items: <DropdownMenuItem<String?>>[
          const DropdownMenuItem<String?>(
            child: Text('Not set', overflow: TextOverflow.ellipsis),
          ),
          for (final String type in _bloodTypes)
            DropdownMenuItem<String?>(value: type, child: Text(type)),
        ],
        onChanged: (String? value) => setState(() => _bloodType = value),
      ),
      NeuTextField(
        label: 'Emergency note',
        controller: _note,
        hint: 'Information for first responders',
        maxLines: 4,
        minLines: 3,
        maxLength: 240,
        textCapitalization: TextCapitalization.sentences,
      ),
      NeuActionButton(
        label: _saving ? 'Saving…' : 'Save card',
        primary: true,
        onPressed: _saving ? null : _save,
      ),
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: Dimensions.six,
        children: const <Widget>[
          NeuSectionTitle('Include when sharing'),
          NeuNote(
            'Only chosen details appear on the card above and in the shared '
            'text.',
          ),
        ],
      ),
      Wrap(
        spacing: Dimensions.ten,
        runSpacing: Dimensions.twelve,
        children: <Widget>[
          for (final MedicalCardField field in MedicalCardField.values)
            NeuToggleChip(
              label: data.values[field]!.isEmpty
                  ? '${field.label} · Not filled in'
                  : field.label,
              value: _fields.contains(field) && data.values[field]!.isNotEmpty,
              onChanged: data.values[field]!.isEmpty
                  ? null
                  : (bool value) => setState(() {
                      value ? _fields.add(field) : _fields.remove(field);
                    }),
            ),
        ],
      ),
      NeuActionButton(
        label: _sharing ? 'Preparing share…' : 'Share a copy',
        icon: Icons.ios_share,
        onPressed: _sharing || shown.isEmpty ? null : _share,
      ),
      const NeuNote(
        'Shared as text through an app you choose. Recipients can keep or '
        'forward a copy.',
      ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    final MedicalCardData data = _data;
    final Map<MedicalCardField, String> shown = data.selected(_fields);
    if (context.design.neumorphic) return _neu(context, data, shown);
    return AppBottomSheetContent(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Semantics(
            header: true,
            child: Text(
              'Medical card',
              style: text.titleLarge?.copyWith(fontWeight: FontWeight.w700),
            ),
          ),
          const SizedBox(height: Dimensions.eight),
          Text(
            'Shown to bystanders during an SOS. Every field is optional. '
            'Medications come from your Medications list; rescue medication '
            'and when to call for help come from your seizure plan.',
            style: text.bodySmall?.copyWith(color: context.secondaryInk),
          ),
          const SizedBox(height: Dimensions.sixteen),
          Semantics(
            label: 'Card preview',
            container: true,
            child: MedicalCardPreview(details: shown),
          ),
          const SizedBox(height: Dimensions.twenty),
          TextField(
            controller: _seizureType,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              labelText: 'Seizure type',
              hintText: 'e.g. Focal, tonic-clonic',
            ),
          ),
          const SizedBox(height: Dimensions.sixteen),
          DropdownButtonFormField<String?>(
            initialValue: _bloodType,
            // Ellipsises instead of overflowing at large text sizes.
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Blood type'),
            dropdownColor: context.paper,
            borderRadius: BorderRadius.circular(context.design.cardRadius),
            items: <DropdownMenuItem<String?>>[
              const DropdownMenuItem<String?>(
                child: Text('Not set', overflow: TextOverflow.ellipsis),
              ),
              for (final String type in _bloodTypes)
                DropdownMenuItem<String?>(value: type, child: Text(type)),
            ],
            onChanged: (String? value) => setState(() => _bloodType = value),
          ),
          const SizedBox(height: Dimensions.sixteen),
          TextField(
            controller: _note,
            maxLines: 4,
            maxLength: 240,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              labelText: 'Emergency note',
              hintText: 'Information for first responders',
            ),
          ),
          const SizedBox(height: Dimensions.eight),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              minimumSize: const Size.fromHeight(52),
            ),
            onPressed: _saving ? null : _save,
            child: Text(_saving ? 'Saving…' : 'Save card'),
          ),
          const SizedBox(height: Dimensions.twentyFour),
          Semantics(
            header: true,
            child: Text(
              'Include when sharing',
              style: text.titleSmall?.copyWith(fontWeight: FontWeight.w700),
            ),
          ),
          const SizedBox(height: Dimensions.four),
          Text(
            'Only ticked details appear on the card above and in the shared '
            'text.',
            style: text.bodySmall?.copyWith(color: context.secondaryInk),
          ),
          for (final MedicalCardField field in MedicalCardField.values)
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(field.label),
              subtitle: data.values[field]!.isEmpty
                  ? const Text('Not filled in')
                  : null,
              value: _fields.contains(field) && data.values[field]!.isNotEmpty,
              onChanged: data.values[field]!.isEmpty
                  ? null
                  : (bool? value) {
                      HapticFeedback.selectionClick();
                      setState(() {
                        value == true
                            ? _fields.add(field)
                            : _fields.remove(field);
                      });
                    },
            ),
          const SizedBox(height: Dimensions.twelve),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(52),
            ),
            onPressed: _sharing || shown.isEmpty ? null : _share,
            icon: const Icon(Icons.ios_share),
            label: Text(_sharing ? 'Preparing share…' : 'Share a copy'),
          ),
          const SizedBox(height: Dimensions.twelve),
          Text(
            'Shared as text through an app you choose. Recipients can keep or '
            'forward a copy.',
            style: text.bodySmall?.copyWith(color: context.secondaryInk),
          ),
        ],
      ),
    );
  }
}
