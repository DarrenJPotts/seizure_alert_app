import 'package:seizure_app/core/routes/app_routes.dart';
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

/// Circle with one primary add action and a secondary join action in the header.
class NeuCircleView extends StatelessWidget {
  const NeuCircleView({
    super.key,
    this.caregiverOnly = false,
    required this.onRefresh,
    required this.onAdd,
    required this.onEnterCode,
  });

  final bool caregiverOnly;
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
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            const Expanded(child: NeuPageTitle(title: 'Circle')),
            const SizedBox(width: Dimensions.twelve),
            NeuPressable(
              onTap: onEnterCode,
              radius: Dimensions.circular,
              tooltip: 'Enter an invite code',
              semanticLabel: 'Join a Circle, enter an invite code',
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Icon(
                    Icons.confirmation_number_outlined,
                    size: 20,
                    color: context.neuFg,
                  ),
                  const SizedBox(width: Dimensions.eight),
                  Text(
                    'Join',
                    style: neuText(context, 14, weight: FontWeight.w700),
                  ),
                ],
              ),
            ),
          ],
        ),
        Text(
          caregiverOnly
              ? 'The people you look out for.'
              : 'Who gets your alerts, and who you look out for.',
          style: neuText(context, 14, color: context.neuMuted, height: 1.45),
        ),
        const SizedBox(height: Dimensions.twenty),
        if (!caregiverOnly) ...[
          _YourAlerts(onAdd: onAdd),
          const SizedBox(height: Dimensions.twenty),
        ],
        const _LookOutFor(),
        if (caregiverOnly)
          NeuQuietAction(
            label: 'Alert history',
            icon: Icons.history,
            onPressed: () => Get.toNamed<dynamic>(AppRoutes.alertHistory),
          ),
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

/// Count stays with its section rather than competing with the actions.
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
      child: NeuSectionLabel(
        count == null ? title : '$title · $count',
        header: false,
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
        body = NeuPanel(
          padding: const EdgeInsets.all(Dimensions.twenty),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Text(
                'Build your support Circle',
                style: neuText(context, 18, weight: FontWeight.w700),
              ),
              const SizedBox(height: Dimensions.eight),
              Text(
                'Add someone to receive your SOS alerts.',
                style: neuText(
                  context,
                  15,
                  color: context.neuMuted,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: Dimensions.twenty),
              NeuActionPill(
                label: 'Add someone',
                icon: Icons.add,
                onPressed: onAdd,
              ),
              const SizedBox(height: Dimensions.sixteen),
              Text(
                'Until someone joins, an SOS is only recorded on this phone.',
                style: neuText(
                  context,
                  13,
                  color: context.neuMuted,
                  height: 1.45,
                ),
              ),
            ],
          ),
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
          if (!loading && !failed && list.isNotEmpty) ...<Widget>[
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
  const _LookOutFor();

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
              return NeuPanel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'Couldn’t load this list',
                      style: neuText(context, 15, weight: FontWeight.w700),
                    ),
                    const SizedBox(height: Dimensions.four),
                    Text(
                      'Their alerts still reach this phone. Check your connection.',
                      style: neuText(
                        context,
                        14,
                        color: context.neuMuted,
                        height: 1.45,
                      ),
                    ),
                    TextButton.icon(
                      onPressed: () =>
                          caregiver.loadPeopleIWatch(forceRefresh: true),
                      style: TextButton.styleFrom(
                        foregroundColor: context.neuFg,
                        minimumSize: const Size(48, 48),
                      ),
                      icon: const Icon(Icons.refresh, size: 18),
                      label: const Text('Retry'),
                    ),
                  ],
                ),
              );
            }
            final List<WatchedPersonDto> people = caregiver.sortedPeople;
            if (people.isEmpty) {
              return NeuPanel(
                padding: const EdgeInsets.all(Dimensions.twenty),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Icon(
                      Icons.people_outline,
                      size: 28,
                      color: context.neuMuted,
                    ),
                    const SizedBox(height: Dimensions.twelve),
                    Text(
                      'No one here yet',
                      style: neuText(context, 16, weight: FontWeight.w700),
                    ),
                    const SizedBox(height: Dimensions.six),
                    Text(
                      'When someone invites you to their Circle, tap Join and enter their code to receive their alerts.',
                      style: neuText(
                        context,
                        14,
                        color: context.neuMuted,
                        height: 1.45,
                      ),
                    ),
                  ],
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
        ],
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
      WatchedPersonStatus.unknown => ('Not refreshed', NeuMark.hollow),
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
