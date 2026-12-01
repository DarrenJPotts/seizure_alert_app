import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:seizure_app/core/constants/dimensions.dart';
import 'package:seizure_app/core/routes/app_routes.dart';
import 'package:seizure_app/core/widgets/neu/neu.dart';
import 'package:seizure_app/core/widgets/settings/neu_settings.dart';
import 'package:seizure_app/features/safety_plan/view_models/safety_plan_view_model.dart';

/// The safety plan in the Neumorphic style (board Profile › Seizure plan):
/// the instructions in inset wells, when to call as one of a few raised
/// choices, the nearby alarm as a switch, and a raised Save pill.
class NeuSafetyPlanView extends StatelessWidget {
  const NeuSafetyPlanView({
    super.key,
    required this.controller,
    required this.onSave,
  });

  final SafetyPlanViewModel controller;
  final Future<void> Function(BuildContext context) onSave;

  static const List<int> _callAfter = <int>[3, 5, 10, 15];

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: context.neuBg,
    body: SafeArea(
      bottom: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(
              Dimensions.twenty,
              Dimensions.eight,
              Dimensions.twenty,
              0,
            ),
            child: NeuBackHeader(
              title: 'Safety plan',
              backLabel: 'Back to Profile',
              onBack: Get.back,
            ),
          ),
          Expanded(
            child: Obx(() {
              if (controller.loading.value) {
                return Center(
                  child: CircularProgressIndicator(color: context.neuFg),
                );
              }
              if (controller.error.value != null && !controller.hasLoadedPlan) {
                return Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(Dimensions.twentyFour),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: Dimensions.sixteen,
                      children: <Widget>[
                        Text(
                          controller.error.value!,
                          textAlign: TextAlign.center,
                          style: context.neuText(15, height: 1.5),
                        ),
                        NeuActionButton(
                          label: 'Retry',
                          primary: true,
                          onPressed: controller.load,
                        ),
                      ],
                    ),
                  ),
                );
              }
              return ListView(
                padding: const EdgeInsets.fromLTRB(
                  Dimensions.twenty,
                  Dimensions.twenty,
                  Dimensions.twenty,
                  Dimensions.twentyFour,
                ),
                children: <Widget>[
                  if (controller.error.value != null) ...<Widget>[
                    NeuInsetPanel(
                      child: Text(
                        controller.error.value!,
                        style: context.neuText(14, height: 1.45),
                      ),
                    ),
                    const SizedBox(height: Dimensions.twenty),
                  ],
                  const NeuSectionTitle('Seizure action plan'),
                  const SizedBox(height: Dimensions.ten),
                  NeuCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: Dimensions.sixteen,
                      children: <Widget>[
                        NeuTextField(
                          label: 'Instructions for a caregiver',
                          controller: controller.actionPlanController,
                          hint:
                              'Describe what to do, what to avoid, and when to '
                              'call emergency services.',
                          minLines: 4,
                          maxLines: 7,
                          maxLength: 1000,
                          textCapitalization: TextCapitalization.sentences,
                        ),
                        NeuTextField(
                          label: 'Rescue medication',
                          controller: controller.rescueMedicationController,
                          hint: 'Name, dose, and when it may be given',
                          maxLength: 200,
                          textCapitalization: TextCapitalization.sentences,
                        ),
                        Semantics(
                          container: true,
                          label: 'Emergency call guidance',
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            spacing: Dimensions.ten,
                            children: <Widget>[
                              ExcludeSemantics(
                                child: Text(
                                  'Call emergency services after',
                                  style: context.neuText(
                                    14,
                                    weight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              NeuChoiceGrid<int>(
                                options: <(int, String)>[
                                  for (final int minutes in _callAfter)
                                    (minutes, '$minutes min'),
                                ],
                                selected:
                                    controller.callEmergencyAfterMinutes.value,
                                onChanged: (int minutes) =>
                                    controller.callEmergencyAfterMinutes.value =
                                        minutes,
                              ),
                            ],
                          ),
                        ),
                        const NeuNote(
                          'This is guidance for caregivers. The app does not '
                          'call emergency services automatically.',
                        ),
                        NeuSwitchRow(
                          tile: false,
                          minHeight: 52,
                          labelSize: 15,
                          label: 'Nearby audible alert',
                          sub: 'Sound a local alert when SOS starts',
                          value: controller.nearbyAudibleAlert.value,
                          onChanged: (bool value) =>
                              controller.nearbyAudibleAlert.value = value,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: Dimensions.twenty),
                  NeuActionButton(
                    label: 'Save safety plan',
                    primary: true,
                    busy: controller.saving.value,
                    onPressed: () => onSave(context),
                  ),
                  const SizedBox(height: Dimensions.twenty),
                  NeuSettingsSection(
                    title: 'Reminders',
                    rows: <Widget>[
                      NeuNavRow(
                        label: 'Manage reminders',
                        onTap: () => Get.toNamed<void>(AppRoutes.reminders),
                      ),
                    ],
                  ),
                ],
              );
            }),
          ),
        ],
      ),
    ),
  );
}
