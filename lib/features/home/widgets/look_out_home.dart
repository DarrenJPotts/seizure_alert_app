import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:seizure_app/core/constants/dimensions.dart';
import 'package:seizure_app/core/dtos/watched_person_dto.dart';
import 'package:seizure_app/core/enums/generic_screen_states.dart';
import 'package:seizure_app/core/themes/app_palette.dart';
import 'package:seizure_app/core/widgets/settings/settings_group.dart';
import 'package:seizure_app/features/caregiver/view_models/caregiver_view_model.dart';
import 'package:seizure_app/features/caregiver/widgets/caregiver_readiness_card.dart';
import 'package:seizure_app/features/circle/widgets/watched_person_card.dart';
import 'package:seizure_app/features/home/view_models/home_view_model.dart';
import 'package:seizure_app/features/home/widgets/finish_setup_card.dart';
import 'package:seizure_app/features/home/widgets/greeting_widget.dart';
import 'package:seizure_app/features/home/widgets/neu_home.dart';

/// Home with SOS off on this phone: the caregiver Finish setup checklist,
/// then the people this user looks out for. Each card opens Circle; during
/// an SOS it shows "Open alert" straight away. Alert readiness stays at the
/// end, so a broken notification setup is never hidden. All of it scrolls,
/// so it fits at 200% text.
class LookOutHome extends StatelessWidget {
  const LookOutHome({super.key, required this.onOpenCircle});

  final VoidCallback onOpenCircle;

  @override
  Widget build(BuildContext context) {
    if (context.design.neumorphic) {
      return NeuLookOutHome(onOpenCircle: onOpenCircle);
    }
    final CaregiverViewModel? caregiver = Get.isRegistered<CaregiverViewModel>()
        ? Get.find<CaregiverViewModel>()
        : null;
    final HomeViewModel? home = Get.isRegistered<HomeViewModel>()
        ? Get.find<HomeViewModel>()
        : null;

    return RefreshIndicator(
      onRefresh: () async => caregiver?.loadPeopleIWatch(forceRefresh: true),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(Dimensions.twentyFour),
        children: <Widget>[
          if (home != null)
            Obx(
              () =>
                  GreetingWidget(greeting: home.greeting, name: home.firstName),
            ),
          FinishSetupCard(spacingBefore: context.design.sectionGap),
          if (caregiver != null)
            Obx(() {
              final bool loaded =
                  caregiver.screenState.value == GenericScreenStates.loaded;
              final List<WatchedPersonDto> people = caregiver.sortedPeople;
              if (!loaded || people.isEmpty) return const SizedBox.shrink();
              return Padding(
                padding: EdgeInsets.only(top: context.design.sectionGap),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Semantics(
                      header: true,
                      child: const SettingsGroupHeader('You look out for'),
                    ),
                    const SizedBox(height: Dimensions.ten),
                    for (final WatchedPersonDto person in people) ...<Widget>[
                      Semantics(
                        hint: 'Opens Circle',
                        child: WatchedPersonCard(
                          person: person,
                          onTap: onOpenCircle,
                        ),
                      ),
                      const SizedBox(height: Dimensions.twelve),
                    ],
                  ],
                ),
              );
            }),
          if (caregiver != null) ...<Widget>[
            const SizedBox(height: Dimensions.twelve),
            const CaregiverReadinessCard(),
          ],
        ],
      ),
    );
  }
}
