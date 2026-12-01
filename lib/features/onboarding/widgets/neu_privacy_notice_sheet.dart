import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:seizure_app/core/constants/dimensions.dart';
import 'package:seizure_app/core/constants/privacy_notice.dart';
import 'package:seizure_app/core/widgets/bottom_sheet/app_bottom_sheet.dart';
import 'package:seizure_app/core/widgets/neu/neu.dart';
import 'package:seizure_app/features/onboarding/widgets/neu_onboarding_parts.dart';

/// The privacy notice in the Neumorphic style (board `NeuAccount`, notice
/// sheet): small uppercase headings over each section, soft dividers, a
/// raised "I agree" and a quiet "Close".
class NeuPrivacyNoticeSheet extends StatelessWidget {
  const NeuPrivacyNoticeSheet({super.key, this.onAgree, this.agreed = false});

  /// When set (during sign-up), the sheet ends with "I agree", which ticks
  /// the consent box. Agreeing is still a deliberate tap.
  final VoidCallback? onAgree;
  final bool agreed;

  static Future<void> show(
    BuildContext context, {
    VoidCallback? onAgree,
    bool agreed = false,
  }) => AppBottomSheet.show<void>(
    context: context,
    builder: (BuildContext _) =>
        NeuPrivacyNoticeSheet(onAgree: onAgree, agreed: agreed),
  );

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: BoxConstraints(
      maxHeight: MediaQuery.sizeOf(context).height * 0.88,
    ),
    child: AppBottomSheetContent(child: _body(context)),
  );

  Widget _body(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: <Widget>[
      Semantics(
        header: true,
        child: Text(
          PrivacyNotice.title,
          style: neuText(context, 22, weight: FontWeight.w700),
        ),
      ),
      const SizedBox(height: Dimensions.two),
      for (int i = 0; i < PrivacyNotice.sections.length; i++)
        Container(
          padding: const EdgeInsets.symmetric(vertical: Dimensions.twelve),
          decoration: BoxDecoration(
            border: i < PrivacyNotice.sections.length - 1
                ? Border(bottom: BorderSide(color: context.neuTrack))
                : null,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: Dimensions.four,
            children: <Widget>[
              Semantics(
                header: true,
                child: Text(
                  PrivacyNotice.sections[i].heading.toUpperCase(),
                  style: neuText(
                    context,
                    12,
                    weight: FontWeight.w700,
                    color: context.neuFaint,
                    letterSpacing: 0.72,
                  ),
                ),
              ),
              Text(
                PrivacyNotice.sections[i].body,
                style: neuText(context, 15, height: 1.45),
              ),
            ],
          ),
        ),
      const SizedBox(height: Dimensions.four),
      Text(
        'Version ${PrivacyNotice.version}',
        style: neuText(context, 13, color: context.neuMuted),
      ),
      const SizedBox(height: Dimensions.fourteen),
      if (onAgree != null) ...<Widget>[
        NeuPressable(
          radius: Dimensions.circular,
          minHeight: 56,
          padding: const EdgeInsets.symmetric(horizontal: Dimensions.sixteen),
          onTap: () {
            if (!agreed) onAgree!();
            Get.back<void>();
          },
          child: Center(
            child: Text(
              agreed ? 'Done' : 'I agree',
              textAlign: TextAlign.center,
              style: neuText(context, 17, weight: FontWeight.w700),
            ),
          ),
        ),
        const SizedBox(height: Dimensions.fourteen),
      ],
      TextButton(
        onPressed: Get.back<void>,
        style: TextButton.styleFrom(
          foregroundColor: context.neuMuted,
          minimumSize: const Size.fromHeight(Dimensions.fortyEight),
        ),
        child: Text(
          'Close',
          style: neuText(
            context,
            15,
            weight: FontWeight.w600,
            color: context.neuMuted,
          ),
        ),
      ),
    ],
  );
}
