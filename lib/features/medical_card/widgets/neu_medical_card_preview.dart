import 'package:flutter/material.dart';
import 'package:seizure_app/core/constants/dimensions.dart';
import 'package:seizure_app/core/widgets/neu/neu.dart';
import 'package:seizure_app/core/widgets/settings/neu_settings.dart';
import '../models/medical_card_data.dart';

/// The medical card preview in the Neumorphic style (board: an inverted
/// card, radius 24, "MEDICAL CARD", the name, then the details in one
/// line). Shows only the [details] that will be shared.
class NeuMedicalCardPreview extends StatelessWidget {
  const NeuMedicalCardPreview({super.key, required this.details});

  final Map<MedicalCardField, String> details;

  static String _part(MedicalCardField field, String value) => switch (field) {
    MedicalCardField.name => value,
    MedicalCardField.seizureType || MedicalCardField.medications => value,
    MedicalCardField.bloodType => 'Blood $value',
    _ => '${field.label}: $value',
  };

  @override
  Widget build(BuildContext context) {
    final Color ink = context.neuInvFg;
    final String? name = details[MedicalCardField.name];
    final List<String> parts = <String>[
      for (final MapEntry<MedicalCardField, String> entry in details.entries)
        if (entry.key != MedicalCardField.name) _part(entry.key, entry.value),
    ];
    return Container(
      padding: const EdgeInsets.all(Dimensions.eighteen),
      decoration: BoxDecoration(
        color: context.neuInv,
        borderRadius: BorderRadius.circular(24),
        boxShadow: context.neuRaise(5, 10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: Dimensions.eight,
        children: <Widget>[
          Text(
            'MEDICAL CARD',
            style: context.neuText(
              12,
              weight: FontWeight.w700,
              color: ink,
              letterSpacing: 0.96,
            ),
          ),
          if (name != null)
            Text(
              name,
              style: context.neuText(20, weight: FontWeight.w700, color: ink),
            ),
          Text(
            details.isEmpty
                ? 'Choose details to include in your card.'
                : parts.isEmpty
                ? 'Nothing added yet.'
                : parts.join(' · '),
            style: context.neuText(14, color: ink, height: 1.45),
          ),
          Text(
            'Self-reported information. Not clinically verified.',
            style: context.neuText(12, color: ink.withValues(alpha: 0.8)),
          ),
        ],
      ),
    );
  }
}
