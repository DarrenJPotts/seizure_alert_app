/// One check in Safety setup, as counted on Profile's "Safety setup" row.
class SafetyCheck {
  const SafetyCheck(this.label, {required this.ready});

  final String label;
  final bool ready;
}

/// What Safety setup checks. With SOS on: someone in the Circle can get
/// alerts, location for alerts, and notifications. With SOS off only what
/// receiving alerts needs: notifications, and someone to look out for.
/// Pairing a watch is optional, so it is not counted.
List<SafetyCheck> safetyChecks({
  required bool sosOff,
  required bool notificationsOn,
  required bool locationOn,
  required int readyContacts,
  required int watchedCount,
}) => sosOff
    ? <SafetyCheck>[
        SafetyCheck('Notifications', ready: notificationsOn),
        SafetyCheck('Someone to look out for', ready: watchedCount > 0),
      ]
    : <SafetyCheck>[
        SafetyCheck('Circle', ready: readyContacts > 0),
        SafetyCheck('Location', ready: locationOn),
        SafetyCheck('Notifications', ready: notificationsOn),
      ];

/// "All ready" or "2 of 3".
String safetyStatusLabel(List<SafetyCheck> checks) {
  final int ready = checks.where((SafetyCheck c) => c.ready).length;
  return ready == checks.length ? 'All ready' : '$ready of ${checks.length}';
}
