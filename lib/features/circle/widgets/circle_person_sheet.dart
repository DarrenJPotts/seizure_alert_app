import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:seizure_app/core/constants/dimensions.dart';
import 'package:seizure_app/core/dtos/contact_dto.dart';
import 'package:seizure_app/core/helpers/app_snackbar.dart';
import 'package:seizure_app/core/themes/app_palette.dart';
import 'package:seizure_app/core/widgets/bottom_sheet/app_bottom_sheet.dart';
import 'package:seizure_app/core/widgets/neu/neu.dart';
import 'package:seizure_app/core/widgets/settings/settings_group.dart';
import 'package:seizure_app/features/circle/models/circle_status.dart';
import 'package:seizure_app/features/circle/widgets/circle_sheet_parts.dart';
import 'package:seizure_app/features/circle/widgets/neu_circle_parts.dart';
import 'package:seizure_app/features/contacts/view_models/contacts_view_model.dart';
import 'package:seizure_app/features/contacts/widgets/add_contact_bottom_sheet.dart';
import 'package:seizure_app/features/contacts/widgets/invite_picker_sheet.dart';

/// Opens the sheet for someone in "Your alerts go to".
Future<void> showCirclePersonSheet(
  BuildContext context,
  ContactsViewModel contacts,
  ContactDto contact,
) => AppBottomSheet.show<void>(
  context: context,
  builder: (_) => CirclePersonSheet(contacts: contacts, contactId: contact.id),
);

/// One person who gets this user's alerts: how alerts reach them, their
/// alert setting, the invite if they have not joined, and removing them.
class CirclePersonSheet extends StatefulWidget {
  const CirclePersonSheet({
    super.key,
    required this.contacts,
    required this.contactId,
  });

  final ContactsViewModel contacts;
  final String contactId;

  @override
  State<CirclePersonSheet> createState() => _CirclePersonSheetState();
}

class _CirclePersonSheetState extends State<CirclePersonSheet> {
  bool _saving = false;

  ContactDto? get _contact => widget.contacts.contacts.firstWhereOrNull(
    (ContactDto c) => c.id == widget.contactId,
  );

  Future<void> _setAlerts(ContactDto contact, bool on) async {
    if (_saving) return;
    setState(() => _saving = true);
    final bool saved = await widget.contacts.updateContact(
      existing: contact,
      name: contact.name,
      phone: contact.phone,
      relation: contact.relation,
      notifyViaPush: on,
    );
    if (!mounted) return;
    setState(() => _saving = false);
    if (!saved) {
      showAppSnackbar('Not saved', 'Check your connection and try again.');
    }
  }

  void _shareInvite(ContactDto contact) {
    final BuildContext? root = Get.context;
    Navigator.of(context).pop();
    if (root == null) return;
    AppBottomSheet.show<void>(
      context: root,
      builder: (_) => InvitePickerSheet(
        phone: contact.phone,
        contactName: contact.name,
        loadCode: () =>
            widget.contacts.createCircleInvite(contactId: contact.id),
        onRegenerate: () => widget.contacts.createCircleInvite(
          contactId: contact.id,
          regenerate: true,
        ),
      ),
    );
  }

  void _edit(ContactDto contact) {
    Navigator.of(context).pop();
    AddContactBottomSheet.show(
      onAdd: widget.contacts.addContact,
      onUpdate: widget.contacts.updateContact,
      onSendInvite: widget.contacts.createCircleInvite,
      existingContact: contact,
    );
  }

  Future<void> _remove(ContactDto contact) async {
    final bool confirmed = context.design.neumorphic
        ? await showNeuConfirmDialog(
            context,
            title: 'Remove ${contact.name} from your Circle?',
            message:
                '${contact.name} will stop getting your SOS alerts and Heads '
                'Ups.',
            cancelLabel: 'Cancel',
            confirmLabel: 'Remove',
          )
        : await showDialog<bool>(
                context: context,
                builder: (BuildContext ctx) => AlertDialog(
                  title: Text('Remove ${contact.name} from your Circle?'),
                  content: Text(
                    '${contact.name} will stop getting your SOS alerts and Heads '
                    'Ups.',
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
              ) ??
              false;
    if (!confirmed || !mounted) return;
    HapticFeedback.selectionClick();
    final bool removed = await widget.contacts.deleteContact(contact.id);
    if (!mounted) return;
    if (removed) {
      Navigator.of(context).pop();
      showAppSnackbar('${contact.name} removed', "They won't get your alerts.");
    } else {
      showAppSnackbar('Not removed', 'Check your connection and try again.');
    }
  }

  @override
  Widget build(BuildContext context) => AppBottomSheetContent(
    child: context.design.neumorphic ? _buildNeu(context) : _buildDotMatrix(),
  );

  /// Neumorphic (board person sheet): the name, an inset panel with the
  /// number and status, the invite panel while they have not joined, the
  /// alerts switch, one primary invite action, and quiet management actions.
  Widget _buildNeu(BuildContext context) => Obx(() {
    final ContactDto? contact = _contact;
    if (contact == null) {
      return const NeuSheetTitle('Removed from your Circle');
    }
    final CircleContactState state = circleStateOf(contact);
    final bool linked = contact.linkedUid?.isNotEmpty == true;
    final String? relation = contact.relation?.trim();
    final String? invite = state.inviteAction;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: Dimensions.sixteen,
      children: <Widget>[
        Row(
          children: [
            Expanded(child: NeuSheetTitle(contact.name)),
            const SizedBox(width: Dimensions.twelve),
            NeuPressable(
              radius: Dimensions.circular,
              offset: 0,
              blur: 0,
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
              onTap: () => Navigator.of(context).pop(),
              child: Text(
                'Done',
                style: neuText(context, 14, weight: FontWeight.w600),
              ),
            ),
          ],
        ),
        NeuPanel(
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: Dimensions.twelve,
            runSpacing: Dimensions.eight,
            children: <Widget>[
              NeuFact(
                label: relation == null || relation.isEmpty
                    ? 'Mobile'
                    : 'Mobile · $relation',
                value: contact.phone,
                tabular: true,
              ),
              NeuStatusMark(
                label: state.label,
                mark: state.ready ? NeuMark.ok : NeuMark.hollow,
              ),
            ],
          ),
        ),
        if (invite != null)
          NeuPanel(
            radius: Dimensions.twentyFour,
            padding: const EdgeInsets.all(Dimensions.sixteen),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: Dimensions.twelve,
              children: <Widget>[
                Text(state.detail, style: neuText(context, 14, height: 1.45)),
                NeuActionPill(
                  label: invite,
                  primary: true,
                  size: 17,
                  minHeight: 56,
                  icon: Icons.send_outlined,
                  onPressed:
                      widget.contacts.invitingContactId.value == contact.id
                      ? null
                      : () => _shareInvite(contact),
                ),
              ],
            ),
          )
        else
          Text(state.detail, style: neuText(context, 15, height: 1.5)),
        NeuPanel(
          padding: const EdgeInsets.fromLTRB(
            Dimensions.sixteen,
            Dimensions.six,
            Dimensions.eight,
            Dimensions.six,
          ),
          child: NeuSwitchRow(
            title: 'App alerts',
            subtitle: linked
                ? 'SOS and Heads Ups, with your location'
                : 'Starts once they join',
            value: contact.notifyViaPush,
            loading: _saving,
            onChanged: (bool on) => _setAlerts(contact, on),
          ),
        ),
        NeuQuietAction(
          label: 'Edit name or number',
          icon: Icons.edit_outlined,
          onPressed: () => _edit(contact),
        ),
        NeuQuietAction(
          label: 'Remove from Circle',
          icon: Icons.person_remove_outlined,
          color: context.neuSosInk,
          onPressed: () => _remove(contact),
        ),
      ],
    );
  });

  Widget _buildDotMatrix() => Obx(() {
    final ContactDto? contact = _contact;
    if (contact == null) {
      return const CircleSheetTitle('Removed from your Circle');
    }
    final CircleContactState state = circleStateOf(contact);
    final bool linked = contact.linkedUid?.isNotEmpty == true;
    final TextTheme text = Theme.of(context).textTheme;
    final String? relation = contact.relation?.trim();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        CircleSheetTitle(contact.name),
        const SizedBox(height: Dimensions.four),
        Text(
          relation == null || relation.isEmpty
              ? contact.phone
              : '$relation · ${contact.phone}',
          style: text.bodyMedium?.copyWith(color: context.secondaryInk),
        ),
        const SizedBox(height: Dimensions.sixteen),
        CircleStatusPill(label: state.label, glyph: state.glyph),
        const SizedBox(height: Dimensions.twelve),
        Text(state.detail, style: text.bodyMedium?.copyWith(height: 1.45)),
        if (state.inviteAction != null) ...<Widget>[
          const SizedBox(height: Dimensions.sixteen),
          ElevatedButton(
            style: circlePrimaryButton(),
            onPressed: widget.contacts.invitingContactId.value == contact.id
                ? null
                : () => _shareInvite(contact),
            child: Text(state.inviteAction!),
          ),
        ],
        const SizedBox(height: Dimensions.twenty),
        SettingsGroup(
          children: <Widget>[
            SettingsSwitchRow(
              icon: Icons.notifications_outlined,
              title: 'App alerts',
              subtitle: linked
                  ? 'SOS and Heads Ups, with your location'
                  : 'Starts once they join',
              value: contact.notifyViaPush,
              loading: _saving,
              onChanged: (bool on) => _setAlerts(contact, on),
            ),
          ],
        ),
        const SizedBox(height: Dimensions.sixteen),
        OutlinedButton(
          style: circleSecondaryButton(),
          onPressed: () => _edit(contact),
          child: const Text('Edit name or number'),
        ),
        const SizedBox(height: Dimensions.eight),
        TextButton(
          style: TextButton.styleFrom(
            minimumSize: const Size.fromHeight(Dimensions.fortyEight),
            foregroundColor: Theme.of(context).colorScheme.error,
          ),
          onPressed: () => _remove(contact),
          child: const Text('Remove from Circle'),
        ),
      ],
    );
  });
}
