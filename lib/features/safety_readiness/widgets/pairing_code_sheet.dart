import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:seizure_app/core/constants/dimensions.dart';
import 'package:seizure_app/core/services/wearable_service.dart';
import 'package:seizure_app/core/themes/app_palette.dart';
import 'package:seizure_app/core/widgets/bottom_sheet/app_bottom_sheet.dart';
import 'package:seizure_app/core/widgets/settings/neu_settings.dart';

/// The six-digit code the Garmin app asks for. Used by Safety readiness and
/// by Home's Pair your watch item.
Future<void> showPairingCodeSheet(
  BuildContext context,
  WearablePairingCode pairing,
) => context.design.neumorphic
    ? AppBottomSheet.show(
        context: context,
        builder: (BuildContext sheetContext) => NeuSheetContent(
          children: <Widget>[
            const NeuSheetHeader(title: 'Pair Garmin watch'),
            const NeuBody(
              'Open Seizure Alert on the watch and enter this six-digit code.',
            ),
            NeuInsetPanel(
              padding: const EdgeInsets.symmetric(
                horizontal: Dimensions.sixteen,
                vertical: Dimensions.twenty,
              ),
              child: Semantics(
                label: 'Pairing code ${pairing.code.split('').join(' ')}',
                child: SelectableText(
                  pairing.code,
                  textAlign: TextAlign.center,
                  style: sheetContext.neuText(
                    36,
                    weight: FontWeight.w700,
                    letterSpacing: Dimensions.eight,
                  ),
                ),
              ),
            ),
            NeuNote(
              'Expires at '
              '${TimeOfDay.fromDateTime(pairing.expiresAt).format(sheetContext)}.',
            ),
            NeuActionButton(
              label: 'Done',
              primary: true,
              onPressed: Get.back<void>,
            ),
          ],
        ),
      )
    : AppBottomSheet.show(
        context: context,
        builder: (BuildContext sheetContext) => AppBottomSheetContent(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                'Pair Garmin watch',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: Dimensions.twelve),
              const Text(
                'Open Seizure Alert on the watch and enter this six-digit code.',
              ),
              const SizedBox(height: Dimensions.twentyFour),
              Semantics(
                label: 'Pairing code ${pairing.code.split('').join(' ')}',
                child: SelectableText(
                  pairing.code,
                  style: Theme.of(context).textTheme.displaySmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    letterSpacing: Dimensions.eight,
                  ),
                ),
              ),
              const SizedBox(height: Dimensions.twelve),
              Text(
                'Expires at ${TimeOfDay.fromDateTime(pairing.expiresAt).format(context)}.',
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(color: context.secondaryInk),
              ),
              const SizedBox(height: Dimensions.twentyFour),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: Get.back<void>,
                  child: const Text('Done'),
                ),
              ),
            ],
          ),
        ),
      );
