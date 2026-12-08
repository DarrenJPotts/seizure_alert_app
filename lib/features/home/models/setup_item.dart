import 'package:seizure_app/core/dtos/contact_dto.dart';

enum SetupItemId {
  account,
  circle,
  connected,
  location,
  notifications,
  homeWidget,
  watch,
  card,
}

/// One row of Home's Finish setup card.
class SetupItem {
  const SetupItem({
    required this.id,
    required this.title,
    required this.detail,
    required this.done,
    this.mostImportant = false,
    this.locked = false,
    this.optional = false,
  });

  final SetupItemId id;
  final String title;

  /// Under the title: why it matters, or the result once done.
  final String detail;
  final bool done;

  /// Flagged until done: the item the rest depends on.
  final bool mostImportant;

  /// Not tappable (a fact, such as "Account created").
  final bool locked;

  /// Can be left undone: "You're all set" does not wait for it. Pairing a
  /// watch is optional, since not everyone has a Garmin.
  final bool optional;

  /// Counted in the "done of total" figure: everything except an optional
  /// item nobody has done.
  bool get counted => !optional || done;
}

/// True when every required item is done. An untouched optional item (the
/// watch) does not hold up "You're all set"; it can still be done later.
bool setupComplete(List<SetupItem> items) =>
    items.every((SetupItem item) => item.done || item.optional);

/// What the checklist is built from. Plain values, so it can be tested
/// without services.
class SetupInputs {
  const SetupInputs({
    required this.sosOff,
    this.contacts = const <ContactDto>[],
    this.watchedNames = const <String>[],
    this.notificationsOn = false,
    this.locationOn = false,
    this.watchPaired = false,
    this.homeWidgetAdded = false,
    this.medicalCardFilled = false,
  });

  /// SOS is off on this phone: the person looks out for others.
  final bool sosOff;
  final List<ContactDto> contacts;

  /// People this user looks out for (from the caregiver watch list).
  final List<String> watchedNames;
  final bool notificationsOn;
  final bool locationOn;
  final bool watchPaired;

  /// The SOS widget is on the home screen: the fastest way to start an SOS.
  final bool homeWidgetAdded;
  final bool medicalCardFilled;
}

/// The checklist. With SOS on: Circle, location, notifications, watch and
/// medical card. With SOS off: being connected to someone and
/// notifications, which is all a caregiver needs.
List<SetupItem> buildSetupItems(SetupInputs inputs) {
  const SetupItem account = SetupItem(
    id: SetupItemId.account,
    title: 'Account created',
    detail: 'Your setup is saved.',
    done: true,
    locked: true,
  );

  if (inputs.sosOff) {
    final List<String> names = inputs.watchedNames;
    final bool connected = names.isNotEmpty;
    final String alertsOf = !connected
        ? 'alerts'
        : names.length == 1
        ? "${names.first}'s alerts"
        : 'their alerts';
    return <SetupItem>[
      account,
      SetupItem(
        id: SetupItemId.connected,
        title: connected
            ? (names.length == 1
                  ? 'Connected to ${names.first}'
                  : 'Connected to ${names.length} people')
            : "Join someone's Circle",
        detail: connected
            ? (names.length == 1
                  ? "You'll get ${names.first}'s alerts."
                  : "You'll get their alerts.")
            : 'Enter the invite code they sent you.',
        done: connected,
        locked: connected,
      ),
      SetupItem(
        id: SetupItemId.notifications,
        title: 'Turn on notifications',
        detail: inputs.notificationsOn
            ? 'On'
            : "Without this, $alertsOf can't reach you.",
        done: inputs.notificationsOn,
        mostImportant: true,
      ),
    ];
  }

  final List<ContactDto> ready = inputs.contacts
      .where((ContactDto c) => c.isPushReady)
      .toList();
  final String circleDetail;
  if (ready.length == 1) {
    circleDetail = '${ready.first.name} will get your alerts';
  } else if (ready.isNotEmpty) {
    circleDetail = '${ready.length} people will get your alerts';
  } else if (inputs.contacts.isNotEmpty) {
    circleDetail = inputs.contacts.length == 1
        ? 'Waiting for ${inputs.contacts.first.name} to accept your invite.'
        : 'Waiting for someone to accept your invite.';
  } else {
    circleDetail = 'Until then, SOS is only recorded.';
  }

  return <SetupItem>[
    account,
    SetupItem(
      id: SetupItemId.circle,
      title: 'Add someone to your Circle',
      detail: circleDetail,
      done: ready.isNotEmpty,
      mostImportant: true,
    ),
    SetupItem(
      id: SetupItemId.location,
      title: 'Allow location for alerts',
      detail: inputs.locationOn
          ? 'On · only when alerting'
          : 'Shared only when you send an alert.',
      done: inputs.locationOn,
    ),
    SetupItem(
      id: SetupItemId.notifications,
      title: 'Turn on notifications',
      detail: inputs.notificationsOn
          ? 'On'
          : 'For Heads Up check-ins and reminders.',
      done: inputs.notificationsOn,
    ),
    SetupItem(
      id: SetupItemId.homeWidget,
      title: 'Add SOS to your home screen',
      detail: inputs.homeWidgetAdded
          ? 'Added'
          : 'Start an SOS without opening the app.',
      done: inputs.homeWidgetAdded,
      optional: true,
    ),
    SetupItem(
      id: SetupItemId.watch,
      title: 'Pair your watch',
      detail: inputs.watchPaired ? 'Paired' : 'Send SOS from a Garmin watch.',
      done: inputs.watchPaired,
      optional: true,
    ),
    SetupItem(
      id: SetupItemId.card,
      title: 'Fill in your medical card',
      detail: inputs.medicalCardFilled
          ? 'Saved · tap to edit'
          : 'Shown during an alert.',
      done: inputs.medicalCardFilled,
    ),
  ];
}
