import 'package:seizure_app/features/home/widgets/upcoming_reminder_card.dart';
import 'package:seizure_app/core/themes/app_palette.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:seizure_app/core/constants/dimensions.dart';
import 'package:seizure_app/core/enums/generic_screen_states.dart';
import 'package:seizure_app/features/home/view_models/home_view_model.dart';
import 'package:seizure_app/features/home/widgets/activity_grid.dart';
import 'package:seizure_app/features/home/widgets/greeting_widget.dart';
import 'package:seizure_app/features/home/widgets/days_free_card.dart';
import 'package:seizure_app/features/home/widgets/finish_setup_card.dart';
import 'package:seizure_app/features/home/widgets/look_out_home.dart';
import 'package:seizure_app/features/home/widgets/neu_home.dart';
import 'package:seizure_app/core/services/app_mode_service.dart';
import 'package:seizure_app/features/home/widgets/stat_chip.dart';

class HomeView extends GetView<HomeViewModel> {
  const HomeView({super.key, required this.onOpenContacts});

  /// Opens the Circle tab.
  final VoidCallback onOpenContacts;

  @override
  Widget build(BuildContext context) {
    final AppModeService? mode = Get.isRegistered<AppModeService>()
        ? Get.find<AppModeService>()
        : null;
    if (mode == null) return _ownHome(context);
    return Obx(
      () => mode.caregiverMode.value
          ? LookOutHome(onOpenCircle: onOpenContacts)
          : _ownHome(context),
    );
  }

  /// SOS on: the person's own seizure overview.
  Widget _ownHome(BuildContext context) {
    if (context.design.neumorphic) return NeuOwnHome(controller: controller);
    return SingleChildScrollView(
      padding: const EdgeInsets.all(Dimensions.twentyFour),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Obx(
            () => GreetingWidget(
              greeting: controller.greeting,
              name: controller.firstName,
            ),
          ),
          FinishSetupCard(spacingBefore: context.design.sectionGap),
          const UpcomingReminderCard(),
          Padding(
            padding: EdgeInsets.only(top: context.design.sectionGap),
            child: Obx(() {
              final _ = controller.seizureLogs.length;
              final state = controller.screenState.value;
              final loading =
                  state == GenericScreenStates.loading ||
                  state == GenericScreenStates.initial;

              if (loading) {
                return SizedBox(
                  height: 200,
                  child: Center(
                    child: CircularProgressIndicator(color: context.ink),
                  ),
                );
              }

              if (state == GenericScreenStates.error) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Your seizure history could not be loaded.'),
                    TextButton(
                      onPressed: controller.retry,
                      child: const Text('Try again'),
                    ),
                  ],
                );
              }

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: Dimensions.sixteen,
                children: [
                  DaysFreeCard(days: controller.daysSinceLastSeizure),
                  Row(
                    spacing: Dimensions.twelve,
                    children: [
                      Expanded(
                        child: StatChip(
                          label: 'Last 7 days',
                          value: controller.last7DaysCount,
                        ),
                      ),
                      Expanded(
                        child: StatChip(
                          label: 'This month',
                          value: controller.thisMonthCount,
                        ),
                      ),
                    ],
                  ),
                  ActivityGrid(cells: controller.gridData),
                ],
              );
            }),
          ),
        ],
      ),
    );
  }
}
