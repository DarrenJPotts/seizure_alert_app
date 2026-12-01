import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:seizure_app/core/constants/dimensions.dart';
import 'package:seizure_app/core/dtos/contact_dto.dart';
import 'package:seizure_app/core/dtos/watched_person_dto.dart';
import 'package:seizure_app/core/enums/generic_screen_states.dart';
import 'package:seizure_app/core/widgets/neu/neu.dart';
import 'package:seizure_app/features/caregiver/view_models/caregiver_view_model.dart';
import 'package:seizure_app/features/circle/models/circle_status.dart';
import 'package:seizure_app/features/circle/widgets/circle_person_sheet.dart';
import 'package:seizure_app/features/circle/widgets/neu_circle_parts.dart';
import 'package:seizure_app/features/circle/widgets/watched_person_sheet.dart';
import 'package:seizure_app/features/contacts/view_models/contacts_view_model.dart';
import 'package:seizure_app/features/contacts/widgets/test_alert.dart';

/// The Circle tab in the Neumorphic style (board `NeuCircle.dc.html`):
/// a title block, "Your alerts go to" with an inset count and a raised card
/// of person tiles, "You look out for" with inverted avatars, a raised pill
/// for each way in, and the privacy line at the end.
class NeuCircleView extends StatelessWidget {
  const NeuCircleView({
    super.key,
    required this.onRefresh,
    required this.onAdd,
    required this.onEnterCode,
  });

  final Future<void> Function() onRefresh;
  final VoidCallback onAdd;
  final VoidCallback onEnterCode;

  @override
  Widget build(BuildContext context) => RefreshIndicator(
    onRefresh: onRefresh,
    color: context.neuFg,
    backgroundColor: context.neuBg,
    child: ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(
        Dimensions.twenty,
        Dimensions.eight,
        Dimensions.twenty,
        Dimensions.twentyFour,
      ),
      children: <Widget>[
        const NeuPageTitle(
          title: 'Circle',
          subtitle: 'Who gets your alerts, and who you look out for.',
        ),
        const SizedBox(height: Dimensions.twenty),
        _YourAlerts(onAdd: onAdd),
        const SizedBox(height: Dimensions.twenty),
        _LookOutFor(onEnterCode: onEnterCode),
        const SizedBox(height: Dimensions.twenty),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: Dimensions.four),
          child: Text(
            'People in your Circle see your location only when you send '
            'an alert.',
            style: neuText(context, 12, color: context.neuMuted, height: 1.5),
          ),
        ),
      ],
    ),
  );
}

/// "YOUR ALERTS GO TO" with the count in an inset pill.
class _CountHeader extends StatelessWidget {
  const _CountHeader({required this.title, this.count});

  final String title;
  final int? count;

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    label: count == null
        ? title
        : '$title, $count ${count == 1 ? 'person' : 'people'}',
    excludeSemantics: true,
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: Dimensions.four),
      child: Row(
        children: <Widget>[
          Expanded(child: NeuSectionLabel(title, header: false)),
          if (count != null)
            ConstrainedBox(
              constraints: const BoxConstraints(minWidth: Dimensions.thirtySix),
              child: NeuInset(
                radius: Dimensions.circular,
                padding: const EdgeInsets.symmetric(
                  horizontal: Dimensions.twelve,
                  vertical: Dimensions.six,
                ),
                child: Text(
                  '$count',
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
  );
}

class _YourAlerts extends StatelessWidget {
  const _YourAlerts({required this.onAdd});

  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final ContactsViewModel contacts = Get.find<ContactsViewModel>();
    return Obx(() {
      final GenericScreenStates state = contacts.screenState.value;
      final List<ContactDto> list = contacts.contacts.toList();
      final bool loading =
          state == GenericScreenStates.initial ||
          state == GenericScreenStates.loading;
      final bool failed = state == GenericScreenStates.error;
      final bool canTest = list.any((ContactDto c) => c.isPushReady);

      final Widget body;
      if (loading) {
        body = const NeuCard(child: NeuLoading());
      } else if (failed) {
        body = NeuMessageCard(
          title: 'Could not load your Circle',
          detail: 'Check your connection and try again.',
          action: NeuActionPill(
            label: 'Try again',
            weight: FontWeight.w600,
            onPressed: contacts.retry,
          ),
        );
      } else if (list.isEmpty) {
        body = const NeuMessageCard(
          title: 'No one yet',
          detail:
              'Until someone is here, an SOS is only recorded on this phone.',
        );
      } else {
        body = NeuRowList(
          count: list.length,
          builder: (int i, bool tile, bool separator) {
            final ContactDto contact = list[i];
            final CircleContactState s = circleStateOf(contact);
            return NeuRowButton(
              tile: tile,
              separator: separator,
              semanticsLabel: '${contact.name}, ${s.via}, ${s.label}',
              onTap: () => showCirclePersonSheet(context, contacts, contact),
              child: NeuPersonRowContent(
                avatar: NeuAvatar(initials: initialsOf(contact.name)),
                name: contact.name,
                sub: s.via,
                status: NeuStatusMark(
                  label: s.label,
                  mark: s.ready ? NeuMark.ok : NeuMark.hollow,
                  muted: !s.ready,
                ),
              ),
            );
          },
        );
      }

      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          _CountHeader(
            title: 'Your alerts go to',
            count: loading || failed ? null : list.length,
          ),
          const SizedBox(height: Dimensions.twelve),
          body,
          if (!loading && !failed) ...<Widget>[
            const SizedBox(height: Dimensions.twelve),
            NeuActionPill(label: '+ Add someone', onPressed: onAdd),
          ],
          if (canTest) ...<Widget>[
            const SizedBox(height: Dimensions.four),
            NeuQuietAction(
              icon: Icons.notifications_active_outlined,
              label: contacts.sendingTestAlert.value
                  ? 'Sending test…'
                  : 'Send a test alert',
              onPressed: contacts.sendingTestAlert.value
                  ? null
                  : () => confirmAndSendTestAlert(context, contacts),
            ),
          ],
        ],
      );
    });
  }
}

class _LookOutFor extends StatelessWidget {
  const _LookOutFor({required this.onEnterCode});

  final VoidCallback onEnterCode;

  @override
  Widget build(BuildContext context) {
    final CaregiverViewModel? caregiver = Get.isRegistered<CaregiverViewModel>()
        ? Get.find<CaregiverViewModel>()
        : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: Dimensions.four),
          child: NeuSectionLabel('You look out for'),
        ),
        const SizedBox(height: Dimensions.twelve),
        if (caregiver != null) ...<Widget>[
          Obx(() {
            final GenericScreenStates state = caregiver.screenState.value;
            if (state == GenericScreenStates.loading ||
                state == GenericScreenStates.initial) {
              return const NeuCard(child: NeuLoading());
            }
            if (state == GenericScreenStates.error) {
              return NeuMessageCard(
                title: 'Could not load who you look out for',
                detail:
                    'Their alerts still reach this phone. Check your '
                    'connection and try again.',
                action: NeuActionPill(
                  label: 'Try again',
                  weight: FontWeight.w600,
                  onPressed: () =>
                      caregiver.loadPeopleIWatch(forceRefresh: true),
                ),
              );
            }
            final List<WatchedPersonDto> people = caregiver.sortedPeople;
            if (people.isEmpty) {
              return Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: Dimensions.four,
                ),
                child: Text(
                  'When someone adds you to their Circle, they send you a '
                  'code. Enter it to get their alerts.',
                  style: neuText(
                    context,
                    14,
                    color: context.neuMuted,
                    height: 1.45,
                  ),
                ),
              );
            }
            return NeuRowList(
              count: people.length,
              builder: (int i, bool tile, bool separator) => _WatchedRow(
                person: people[i],
                tile: tile,
                separator: separator,
              ),
            );
          }),
          const SizedBox(height: Dimensions.twelve),
        ],
        NeuActionPill(
          label: 'Enter an invite code',
          weight: FontWeight.w600,
          onPressed: onEnterCode,
        ),
      ],
    );
  }
}

class _WatchedRow extends StatelessWidget {
  const _WatchedRow({
    required this.person,
    required this.tile,
    required this.separator,
  });

  final WatchedPersonDto person;
  final bool tile;
  final bool separator;

  @override
  Widget build(BuildContext context) {
    final bool sos = person.status == WatchedPersonStatus.sos;
    final (String label, NeuMark mark) = switch (person.status) {
      WatchedPersonStatus.sos => ('SOS', NeuMark.sos),
      WatchedPersonStatus.headsUp => ('Heads Up', NeuMark.ink),
      WatchedPersonStatus.monitoring => ('Ready', NeuMark.ok),
    };
    return NeuRowButton(
      tile: tile,
      separator: separator,
      semanticsLabel:
          '${person.ownerName}, you get their alerts, ${person.statusLabel}',
      onTap: () => showWatchedPersonSheet(context, person),
      child: NeuPersonRowContent(
        avatar: NeuAvatar(
          initials: initialsOf(person.ownerName),
          inverted: true,
        ),
        name: person.ownerName,
        sub: sos ? person.statusLabel : 'Their alerts come to you',
        status: NeuStatusMark(label: label, mark: mark),
      ),
    );
  }
}
