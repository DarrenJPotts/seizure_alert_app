import 'package:seizure_app/core/widgets/app_loader.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:seizure_app/core/constants/dimensions.dart';
import 'package:seizure_app/core/dtos/result_dto.dart';
import 'package:seizure_app/core/dtos/user_dto.dart';
import 'package:seizure_app/core/services/call_service.dart';
import 'package:seizure_app/core/services/firebase_collections_service.dart';
import 'package:seizure_app/core/themes/app_palette.dart';
import 'package:seizure_app/core/widgets/bottom_sheet/app_bottom_sheet.dart';
import 'package:seizure_app/core/widgets/neu/neu.dart';
import 'package:seizure_app/features/medical_card/models/medical_card_data.dart';
import 'package:seizure_app/features/medical_card/widgets/medical_card_preview.dart';
import 'package:seizure_app/features/profile/view_models/profile_view_model.dart';
import 'package:seizure_app/features/sos/widgets/neu_sos.dart';

/// What a bystander needs while an SOS is active: what is happening, short
/// first-aid steps, a way to call emergency services, and the medical card.
/// The person may hand the phone over, so it speaks in the first person.
class SosBystanderPanel extends StatelessWidget {
  const SosBystanderPanel({
    super.key,
    required this.circleAlerted,
    required this.locationShared,
    this.onShowMedicalCard,
  });

  /// True only once the server has the alert and someone was notified, so
  /// the copy does not claim more than the app knows.
  final bool circleAlerted;
  final bool locationShared;
  final VoidCallback? onShowMedicalCard;

  static const List<String> steps = <String>[
    'Stay with me and time the seizure.',
    'Move hard or sharp things away. Cushion my head.',
    'Don’t hold me down or put anything in my mouth.',
    'When the jerking stops, roll me onto my side.',
    'Call emergency services if it lasts over 5 minutes.',
  ];

  String get _lead {
    if (!circleAlerted) return 'Please stay with me.';
    return locationShared
        ? 'My circle has been alerted with my location. Please stay with me.'
        : 'My circle has been alerted. Please stay with me.';
  }

  /// Neumorphic (`NeuSOS.dc.html`, sent): a large first-person title, the
  /// steps in a raised card with inset numbers, the dark emergency call
  /// pill and a raised medical card pill.
  Widget _buildNeu(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: <Widget>[
      Semantics(
        header: true,
        child: Text(
          'I’m having a seizure',
          style: neuSosText(context, 30, weight: FontWeight.w700, height: 1.1),
        ),
      ),
      const SizedBox(height: Dimensions.six),
      Text(
        _lead,
        style: neuSosText(context, 15, height: 1.45, color: context.neuMuted),
      ),
      const SizedBox(height: Dimensions.eighteen),
      NeuCard(
        padding: const EdgeInsets.fromLTRB(
          0,
          Dimensions.fourteen,
          0,
          Dimensions.twelve,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            const Padding(
              padding: EdgeInsets.fromLTRB(
                Dimensions.twenty,
                Dimensions.two,
                Dimensions.twenty,
                Dimensions.six,
              ),
              child: NeuSosCaption('How to help'),
            ),
            for (int i = 0; i < steps.length; i++)
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: Dimensions.twenty,
                  vertical: Dimensions.eight,
                ),
                child: NeuSosStep(number: i + 1, text: steps[i]),
              ),
          ],
        ),
      ),
      const SizedBox(height: Dimensions.eighteen),
      NeuSosPill(
        label: 'Call emergency services · ${CallService.emergencyNumber}',
        icon: Icons.call,
        inverted: true,
        minHeight: 60,
        fontSize: 17,
        heavyHaptic: true,
        onPressed: CallService.callEmergency,
      ),
      if (onShowMedicalCard != null) ...<Widget>[
        const SizedBox(height: Dimensions.eighteen),
        NeuSosPill(
          label: 'Show medical card',
          icon: Icons.badge_outlined,
          onPressed: onShowMedicalCard,
        ),
      ],
    ],
  );

  @override
  Widget build(BuildContext context) {
    if (context.design.neumorphic) return _buildNeu(context);
    final TextTheme text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Semantics(
          header: true,
          child: Text(
            'I’m having a seizure',
            style: text.titleLarge?.copyWith(fontWeight: FontWeight.w700),
          ),
        ),
        const SizedBox(height: Dimensions.six),
        Text(
          _lead,
          style: text.bodyMedium?.copyWith(
            color: context.secondaryInk,
            height: 1.45,
          ),
        ),
        const SizedBox(height: Dimensions.sixteen),
        Container(
          padding: const EdgeInsets.symmetric(vertical: Dimensions.six),
          decoration: BoxDecoration(
            color: context.cardSurface,
            border: context.designBorder,
            borderRadius: BorderRadius.circular(context.design.cardRadius),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  Dimensions.sixteen,
                  Dimensions.eight,
                  Dimensions.sixteen,
                  Dimensions.four,
                ),
                child: Text(
                  'HOW TO HELP',
                  style: text.labelSmall?.copyWith(
                    color: context.secondaryInk,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              for (int i = 0; i < steps.length; i++)
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: Dimensions.sixteen,
                    vertical: Dimensions.eight,
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      ExcludeSemantics(
                        child: Container(
                          width: Dimensions.twentyFour,
                          height: Dimensions.twentyFour,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: context.ink,
                          ),
                          child: Text(
                            '${i + 1}',
                            textScaler: TextScaler.noScaling,
                            style: text.labelSmall?.copyWith(
                              color: context.cardSurface,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: Dimensions.twelve),
                      Expanded(
                        child: Text(
                          steps[i],
                          semanticsLabel: 'Step ${i + 1}. ${steps[i]}',
                          style: text.bodyMedium?.copyWith(height: 1.4),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: Dimensions.sixteen),
        ElevatedButton.icon(
          onPressed: () {
            HapticFeedback.heavyImpact();
            CallService.callEmergency();
          },
          icon: const Icon(Icons.call),
          label: const Text(
            'Call emergency services · ${CallService.emergencyNumber}',
            textAlign: TextAlign.center,
          ),
          style: ElevatedButton.styleFrom(
            minimumSize: const Size.fromHeight(60),
            shape: const StadiumBorder(),
            textStyle: text.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
        ),
        if (onShowMedicalCard != null) ...<Widget>[
          const SizedBox(height: Dimensions.twelve),
          OutlinedButton.icon(
            onPressed: () {
              HapticFeedback.selectionClick();
              onShowMedicalCard!();
            },
            icon: const Icon(Icons.badge_outlined),
            label: const Text('Show medical card'),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(52),
              shape: const StadiumBorder(),
              foregroundColor: context.ink,
              side: BorderSide(color: context.ink),
            ),
          ),
        ],
      ],
    );
  }
}

/// Opens the medical card from the profile in a sheet. Uses the loaded
/// profile when there is one, otherwise reads it.
Future<void> showSosMedicalCard(BuildContext context) {
  final UserDto? loaded = Get.isRegistered<ProfileViewModel>()
      ? Get.find<ProfileViewModel>().user.value
      : null;
  return AppBottomSheet.show<void>(
    context: context,
    builder: (_) => _MedicalCardSheet(initial: loaded),
  );
}

class _MedicalCardSheet extends StatefulWidget {
  const _MedicalCardSheet({this.initial});

  final UserDto? initial;

  @override
  State<_MedicalCardSheet> createState() => _MedicalCardSheetState();
}

class _MedicalCardSheetState extends State<_MedicalCardSheet> {
  late UserDto? _user = widget.initial;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    if (_user == null) _load();
  }

  Future<void> _load() async {
    setState(() => _failed = false);
    final String? uid = FirebaseAuth.instance.currentUser?.uid;
    ResultDto<UserDto>? result;
    if (uid != null) {
      try {
        result = await FirestoreService.instance()
            .getUser(uid, forceRefresh: true)
            .timeout(const Duration(seconds: 8));
      } catch (_) {
        result = null;
      }
    }
    if (!mounted) return;
    setState(() {
      _user = result?.isSuccess == true ? result!.data : null;
      _failed = _user == null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final UserDto? user = _user;
    final bool neu = context.design.neumorphic;
    return AppBottomSheetContent(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          if (user != null)
            MedicalCardPreview(
              details: MedicalCardData(
                user,
              ).selected(MedicalCardField.values.toSet()),
            )
          else if (_failed) ...<Widget>[
            Text(
              'The medical card could not load. Check your connection and '
              'try again.',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: Dimensions.twelve),
            if (neu)
              NeuSosPill(label: 'Try again', minHeight: 52, onPressed: _load)
            else
              OutlinedButton(onPressed: _load, child: const Text('Try again')),
          ] else
            const Padding(
              padding: EdgeInsets.all(Dimensions.twentyFour),
              child: Center(child: AppLoader()),
            ),
          const SizedBox(height: Dimensions.sixteen),
          if (neu)
            NeuSosPill(
              label: 'Close',
              fontSize: 17,
              onPressed: () => Navigator.of(context).pop(),
            )
          else
            ElevatedButton(
              onPressed: () => Navigator.of(context).pop(),
              style: ElevatedButton.styleFrom(
                minimumSize: const Size.fromHeight(56),
              ),
              child: const Text('Close'),
            ),
        ],
      ),
    );
  }
}
