import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:seizure_app/core/constants/dimensions.dart';
import 'package:seizure_app/core/dtos/watched_person_dto.dart';
import 'package:seizure_app/core/extensions/typed_extensions.dart';
import 'package:seizure_app/core/services/call_service.dart';
import 'package:seizure_app/core/themes/app_palette.dart';
import 'package:seizure_app/core/widgets/bottom_sheet/app_bottom_sheet.dart';
import 'package:seizure_app/features/circle/models/circle_status.dart';
import 'package:seizure_app/features/circle/widgets/circle_sheet_parts.dart';
import 'package:seizure_app/features/circle/widgets/watched_person_card.dart';

Future<void> showWatchedPersonSheet(
  BuildContext context,
  WatchedPersonDto person,
) => AppBottomSheet.show<void>(
  context: context,
  builder: (_) => WatchedPersonSheet(person: person),
);

/// Someone this user looks out for: what reaches this phone, their status,
/// and calling them. There is no call yet that lets a caregiver leave
/// someone's Circle, so the sheet says how to stop instead of offering a
/// button that cannot work.
class WatchedPersonSheet extends StatelessWidget {
  const WatchedPersonSheet({super.key, required this.person});

  final WatchedPersonDto person;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    final bool sos = person.status == WatchedPersonStatus.sos;
    return AppBottomSheetContent(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          CircleSheetTitle(person.ownerName),
          const SizedBox(height: Dimensions.eight),
          WatchedStatusLine(person: person, ink: context.ink),
          const SizedBox(height: Dimensions.sixteen),
          Text(
            'You get ${person.firstName}’s SOS alerts and Heads Ups, with '
            'their live location while an alert is active.',
            style: text.bodyMedium?.copyWith(height: 1.45),
          ),
          if (person.status == WatchedPersonStatus.headsUp &&
              person.headsUpNote.isNotNullOrEmpty) ...<Widget>[
            const SizedBox(height: Dimensions.sixteen),
            HeadsUpNote(note: person.headsUpNote!),
          ],
          const SizedBox(height: Dimensions.sixteen),
          _Fact(
            label: 'Last alert',
            value: person.lastAlertAt == null
                ? 'None'
                : relativeTime(person.lastAlertAt!),
          ),
          if (person.daysSinceLastSeizure != null)
            _Fact(
              label: 'Last seizure logged',
              value: person.daysSinceLastSeizure == 0
                  ? 'Today'
                  : '${person.daysSinceLastSeizure} days ago',
            ),
          const SizedBox(height: Dimensions.twenty),
          if (sos && person.activeAlertId != null) ...<Widget>[
            ElevatedButton(
              style: circlePrimaryButton(),
              onPressed: () {
                HapticFeedback.heavyImpact();
                Navigator.of(context).pop();
                openIncomingAlert(person.activeAlertId!);
              },
              child: const Text('Open alert'),
            ),
            const SizedBox(height: Dimensions.eight),
          ],
          if (person.ownerPhone != null) ...<Widget>[
            OutlinedButton.icon(
              style: circleSecondaryButton(),
              onPressed: () {
                HapticFeedback.heavyImpact();
                CallService.call(person.ownerPhone);
              },
              icon: const Icon(Icons.call),
              label: Text('Call ${person.firstName}'),
            ),
            const SizedBox(height: Dimensions.eight),
          ],
          TextButton(
            style: TextButton.styleFrom(
              minimumSize: const Size.fromHeight(Dimensions.fortyEight),
            ),
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Done'),
          ),
          const SizedBox(height: Dimensions.eight),
          Text(
            'To stop getting ${person.firstName}’s alerts, ask them to remove '
            'you from their Circle.',
            style: text.bodySmall?.copyWith(color: context.secondaryInk),
          ),
        ],
      ),
    );
  }
}

class _Fact extends StatelessWidget {
  const _Fact({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: Dimensions.six),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Expanded(
          child: Text(
            label,
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(color: context.secondaryInk),
          ),
        ),
        const SizedBox(width: Dimensions.twelve),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
          ),
        ),
      ],
    ),
  );
}
