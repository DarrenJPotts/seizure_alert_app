import 'package:seizure_app/core/dtos/contact_dto.dart';
import 'package:seizure_app/core/dtos/watched_person_dto.dart';

/// Where someone in "Your alerts go to" stands. Alerts reach a contact only
/// through the app (push notifications), once they have accepted the invite
/// and their alerts are on; nobody gets a text message.
enum CircleContactState {
  ready,
  alertsOff,
  invited,
  inviteExpired,
  declined,
  notInvited,
}

CircleContactState circleStateOf(ContactDto contact, {DateTime? now}) {
  final bool linked = contact.linkedUid?.isNotEmpty == true;
  if (linked) {
    return contact.isPushReady
        ? CircleContactState.ready
        : CircleContactState.alertsOff;
  }
  if (contact.inviteStatus == 'pending') {
    final DateTime? expires = contact.inviteExpiresAt;
    if (expires != null && !expires.isAfter(now ?? DateTime.now())) {
      return CircleContactState.inviteExpired;
    }
    return CircleContactState.invited;
  }
  if (contact.inviteStatus == 'declined') return CircleContactState.declined;
  return CircleContactState.notInvited;
}

extension CircleContactStateText on CircleContactState {
  /// Short status shown at the end of the row.
  String get label => switch (this) {
    CircleContactState.ready => 'Connected',
    CircleContactState.alertsOff => 'Alerts off',
    CircleContactState.invited => 'Invited',
    CircleContactState.inviteExpired => 'Invite expired',
    CircleContactState.declined => 'Declined',
    CircleContactState.notInvited => 'Not invited',
  };

  /// A glyph before the status; text carries the meaning too.
  String get glyph => switch (this) {
    CircleContactState.ready => '✓',
    CircleContactState.invited => '…',
    _ => '!',
  };

  bool get ready => this == CircleContactState.ready;

  /// The line under the name: how alerts reach them.
  String get via => switch (this) {
    CircleContactState.ready => 'App · live location and replies',
    CircleContactState.alertsOff => 'App · alerts turned off',
    _ => 'Gets alerts once they join with your code',
  };

  /// One plain sentence for the person sheet.
  String get detail => switch (this) {
    CircleContactState.ready =>
      'They have joined your Circle and app alerts are enabled. Their phone '
          'needs notifications and a connection. Send a test alert to check delivery.',
    CircleContactState.alertsOff =>
      'They have joined, but app alerts are turned off for them, so they will '
          'not be told if you send an SOS.',
    CircleContactState.invited =>
      "They haven't joined yet. Until they enter your invite code in the app, "
          'they will not get your alerts.',
    CircleContactState.inviteExpired =>
      'Their invite code has expired. Share a new one so they can join.',
    CircleContactState.declined =>
      'They declined your invite. You can invite them again.',
    CircleContactState.notInvited =>
      'They need the app and your invite code before they can get your '
          'alerts.',
  };

  /// The invite action in the person sheet, or null once they have joined.
  String? get inviteAction => switch (this) {
    CircleContactState.ready || CircleContactState.alertsOff => null,
    CircleContactState.invited => 'Share invite again',
    CircleContactState.inviteExpired => 'Share a new code',
    CircleContactState.declined => 'Invite again',
    CircleContactState.notInvited => 'Send invite',
  };
}

/// "Mom" -> "M", "Jordan Smith" -> "JS".
String initialsOf(String? name) {
  final List<String> parts = (name ?? '')
      .trim()
      .split(RegExp(r'\s+'))
      .where((String p) => p.isNotEmpty)
      .toList();
  if (parts.isEmpty) return '?';
  if (parts.length == 1) return parts.first[0].toUpperCase();
  return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
}

extension WatchedPersonStatusText on WatchedPersonDto {
  String get firstName {
    final String first = ownerName.trim().split(RegExp(r'\s+')).first;
    return first.isEmpty ? 'They' : first;
  }

  /// Short status for rows and the Home card.
  String get statusLabel => switch (status) {
    WatchedPersonStatus.sos => 'SOS sent',
    WatchedPersonStatus.headsUp => 'Heads Up sent',
    WatchedPersonStatus.monitoring => 'Ready · no alerts',
    WatchedPersonStatus.unknown => 'Status not refreshed',
  };
}

/// "just now", "4 min ago", "3 h ago", "2 d ago".
String relativeTime(DateTime at, {DateTime? now}) {
  final Duration since = (now ?? DateTime.now()).difference(at);
  if (since.inMinutes < 1) return 'just now';
  if (since.inMinutes < 60) return '${since.inMinutes} min ago';
  if (since.inHours < 24) return '${since.inHours} h ago';
  return '${since.inDays} d ago';
}
