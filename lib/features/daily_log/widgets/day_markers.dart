import 'package:flutter/material.dart';
import '../../../core/constants/dimensions.dart';
import '../../../core/widgets/neu/neu.dart';
import '../../seizure_log/widgets/neu_log_parts.dart';

/// The two small markers under a calendar date: a filled dot when a seizure
/// is logged and a ring when a check-in is saved. An absent marker keeps its
/// space so dates line up. Decorative; the cell's semantics say the same.
class DayMarkers extends StatelessWidget {
  const DayMarkers({
    super.key,
    required this.seizure,
    required this.checkIn,
    required this.color,
  });

  final bool seizure;
  final bool checkIn;
  final Color color;

  static const double size = Dimensions.six;

  /// Narrowest a day cell gets before the row scrolls sideways. Cells are at
  /// least 48 high; at 390 dp and wider they are 48 wide too.
  static const double minCellWidth = 44;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Row(
      mainAxisSize: MainAxisSize.min,
      spacing: Dimensions.three,
      children: [
        Container(
          key: seizure ? const ValueKey('marker-seizure') : null,
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: seizure ? color : Colors.transparent,
          ),
        ),
        Container(
          key: checkIn ? const ValueKey('marker-check-in') : null,
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: checkIn ? color : Colors.transparent,
              width: 1.5,
            ),
          ),
        ),
      ],
    ),
  );
}

/// The Neumorphic markers under a date (board `NeuDailyLog`): a solid dot
/// for a seizure, a red diamond for a seizure from SOS, a ring for a saved
/// check-in. Shapes differ, so the meaning never rests on colour. An
/// absent marker keeps its space so dates line up.
class NeuDayMarkers extends StatelessWidget {
  const NeuDayMarkers({
    super.key,
    required this.seizure,
    required this.sos,
    required this.checkIn,
    required this.color,
    this.large = false,
  });

  /// A seizure not from SOS.
  final bool seizure;
  final bool sos;
  final bool checkIn;
  final Color color;

  /// Week cells use the larger set (7 / 6 / 7), month cells 6 / 5 / 6.
  final bool large;

  @override
  Widget build(BuildContext context) {
    final double dot = large ? 7 : Dimensions.six;
    final double diamond = large ? Dimensions.six : 5;
    return ExcludeSemantics(
      child: SizedBox(
        height: large ? 9 : 7,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: large ? Dimensions.three : Dimensions.two,
          children: [
            Opacity(
              key: seizure ? const ValueKey('marker-seizure') : null,
              opacity: seizure ? 1 : 0,
              child: Container(
                width: dot,
                height: dot,
                decoration: BoxDecoration(shape: BoxShape.circle, color: color),
              ),
            ),
            Opacity(
              key: sos ? const ValueKey('marker-sos') : null,
              opacity: sos ? 1 : 0,
              child: SosDiamond(size: diamond),
            ),
            Opacity(
              key: checkIn ? const ValueKey('marker-check-in') : null,
              opacity: checkIn ? 1 : 0,
              child: Container(
                width: dot,
                height: dot,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: color, width: 1.5),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The Neumorphic marker key under the month (board legend).
class NeuMarkerLegend extends StatelessWidget {
  const NeuMarkerLegend({super.key, this.period = false});

  /// Adds the period line when cycle entries show on the calendar.
  final bool period;

  @override
  Widget build(BuildContext context) {
    Widget item(Widget marker, String label) => Row(
      mainAxisSize: MainAxisSize.min,
      spacing: Dimensions.six,
      children: [
        marker,
        Flexible(
          child: Text(
            label,
            style: neuText(context, 12, color: context.neuMuted),
          ),
        ),
      ],
    );
    return ExcludeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: Dimensions.four),
        child: Wrap(
          spacing: Dimensions.sixteen,
          runSpacing: Dimensions.eight,
          children: [
            item(
              Container(
                width: 7,
                height: 7,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: context.neuFg,
                ),
              ),
              'Seizure',
            ),
            item(const SosDiamond(), 'From SOS'),
            item(
              Container(
                width: 7,
                height: 7,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: context.neuFg, width: 1.5),
                ),
              ),
              'Check-in',
            ),
            if (period)
              item(
                Container(
                  width: Dimensions.twelve,
                  height: Dimensions.two,
                  color: context.neuFg,
                ),
                'Period',
              ),
          ],
        ),
      ),
    );
  }
}

/// What a screen reader says for a day cell. [sos] counts the seizures
/// logged from SOS; it is said only when given.
String dayCellLabel(
  String date, {
  required int seizures,
  required bool checkIn,
  int sos = 0,
}) => [
  date,
  if (seizures > 0) '$seizures ${seizures == 1 ? 'seizure' : 'seizures'}',
  if (sos > 0) '$sos from SOS',
  if (checkIn) 'check-in saved',
].join(', ');
