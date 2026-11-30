import 'package:flutter/material.dart';
import '../../../core/constants/dimensions.dart';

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

/// What a screen reader says for a day cell.
String dayCellLabel(
  String date, {
  required int seizures,
  required bool checkIn,
}) => [
  date,
  if (seizures > 0) '$seizures ${seizures == 1 ? 'seizure' : 'seizures'}',
  if (checkIn) 'check-in saved',
].join(', ');
