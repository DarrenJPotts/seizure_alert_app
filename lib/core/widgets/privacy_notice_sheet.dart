import 'package:seizure_app/core/themes/app_palette.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:seizure_app/core/constants/dimensions.dart';
import 'package:seizure_app/core/constants/privacy_notice.dart';
import 'package:seizure_app/core/widgets/bottom_sheet/app_bottom_sheet.dart';

class PrivacyNoticeSheet extends StatelessWidget {
  const PrivacyNoticeSheet({super.key, this.onAgree, this.agreed = false});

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
        PrivacyNoticeSheet(onAgree: onAgree, agreed: agreed),
  );

  @override
  Widget build(BuildContext context) => AppBottomSheetContent(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          PrivacyNotice.title,
          style: Theme.of(
            context,
          ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: Dimensions.twentyFour),
        for (final PrivacyNoticeSection section
            in PrivacyNotice.sections) ...<Widget>[
          Text(
            section.heading.toUpperCase(),
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.6,
              color: context.secondaryInk,
            ),
          ),
          const SizedBox(height: Dimensions.eight),
          Text(
            section.body,
            style: Theme.of(
              context,
            ).textTheme.bodyLarge?.copyWith(fontSize: 15, height: 1.55),
          ),
          const SizedBox(height: Dimensions.twentyFour),
        ],
        Text(
          'Version ${PrivacyNotice.version}',
          style: Theme.of(
            context,
          ).textTheme.bodySmall?.copyWith(color: context.secondaryInk),
        ),
        const SizedBox(height: Dimensions.sixteen),
        if (onAgree != null && !agreed) ...<Widget>[
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () {
                onAgree!();
                Get.back<void>();
              },
              style: ElevatedButton.styleFrom(
                minimumSize: const Size.fromHeight(56),
                shape: const StadiumBorder(),
              ),
              child: const Text('I agree'),
            ),
          ),
          const SizedBox(height: Dimensions.eight),
        ],
        SizedBox(
          width: double.infinity,
          child: TextButton(
            onPressed: Get.back<void>,
            style: TextButton.styleFrom(foregroundColor: context.ink),
            child: const Text('Close'),
          ),
        ),
      ],
    ),
  );
}
