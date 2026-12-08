import 'package:seizure_app/core/widgets/app_loader.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:seizure_app/core/constants/dimensions.dart';
import 'package:seizure_app/core/dtos/watched_person_dto.dart';
import 'package:seizure_app/core/enums/generic_screen_states.dart';
import 'package:seizure_app/core/services/call_service.dart';
import 'package:seizure_app/core/widgets/live_indicator.dart';
import 'package:seizure_app/core/widgets/neu/neu.dart';
import 'package:seizure_app/core/widgets/neu_well.dart';
import 'package:seizure_app/features/caregiver/view_models/caregiver_view_model.dart';
import 'package:seizure_app/features/caregiver/widgets/caregiver_readiness_card.dart';
import 'package:seizure_app/features/circle/models/circle_status.dart';
import 'package:seizure_app/features/circle/widgets/watched_person_card.dart';
import 'package:seizure_app/features/daily_log/view_models/daily_log_view_model.dart';
import 'package:seizure_app/features/home/view_models/home_view_model.dart';
import 'package:seizure_app/core/themes/app_palette.dart';
import 'package:seizure_app/features/home/widgets/greeting_widget.dart';
import 'package:seizure_app/features/home/widgets/neu_finish_setup_card.dart';
import 'package:seizure_app/features/home/widgets/neu_home_style.dart';
import 'package:seizure_app/features/home/widgets/upcoming_reminder_card.dart';
import 'package:seizure_app/features/root/root_view.dart';
import 'package:seizure_app/features/seizure_log/view_models/seizure_log_view_model.dart';
import 'package:seizure_app/features/seizure_log/widgets/add_seizure_log_bottom_sheet.dart';

/// Board page padding below the status bar (`60px 20px 8px` on the board,
/// whose top includes the status bar) and the gap between sections.
const EdgeInsets _pagePadding = EdgeInsets.fromLTRB(
  Dimensions.twenty,
  Dimensions.sixteen,
  Dimensions.twenty,
  Dimensions.twentyFour,
);
const double _gap = Dimensions.eighteen;

/// Home with SOS on, Neumorphic (board `NeuHome.dc.html`, who = patient):
/// greeting and setup status pill, Finish setup, then the app's reminder
/// shortcut, the Log and Today tiles and the seizure overview in the
/// board's language. Finish setup and the reminder keep the style's
/// section gap around them, so a dismissed setup card leaves one gap.
class NeuOwnHome extends StatelessWidget {
  const NeuOwnHome({super.key, required this.controller});

  final HomeViewModel controller;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: _pagePadding,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Obx(
          () => GreetingWidget(
            greeting: controller.greeting,
            name: controller.firstName,
          ),
        ),
        NeuFinishSetupCard(spacingBefore: context.design.sectionGap),
        const UpcomingReminderCard(),
        const Padding(
          padding: EdgeInsets.only(top: _gap),
          child: NeuCheckInTiles(),
        ),
        Padding(
          padding: const EdgeInsets.only(top: _gap),
          child: Obx(() {
            final _ = controller.seizureLogs.length;
            final GenericScreenStates state = controller.screenState.value;
            if (state == GenericScreenStates.loading ||
                state == GenericScreenStates.initial) {
              return SizedBox(height: 200, child: Center(child: AppLoader()));
            }
            if (state == GenericScreenStates.error) {
              return NeuCard(
                padding: const EdgeInsets.all(Dimensions.twenty),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: Dimensions.sixteen,
                  children: <Widget>[
                    Text(
                      'Your seizure history could not be loaded.',
                      style: context.neuText(15, weight: FontWeight.w500),
                    ),
                    NeuPillButton(
                      label: 'Try again',
                      minHeight: 52,
                      onPressed: controller.retry,
                    ),
                  ],
                ),
              );
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: _gap,
              children: <Widget>[
                NeuLastSeizureCard(days: controller.daysSinceLastSeizure),
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: Dimensions.sixteen,
                    children: <Widget>[
                      Expanded(
                        child: _NeuStatTile(
                          label: 'Last 7 days',
                          value: controller.last7DaysCount,
                        ),
                      ),
                      Expanded(
                        child: _NeuStatTile(
                          label: 'This month',
                          value: controller.thisMonthCount,
                        ),
                      ),
                    ],
                  ),
                ),
                NeuActivityCard(cells: controller.gridData),
              ],
            );
          }),
        ),
      ],
    ),
  );
}

/// Home with SOS off, Neumorphic (board `NeuHome.dc.html`, who =
/// caregiver): greeting, setup status pill, Finish setup, then a raised
/// card per person this user looks out for. Alert readiness stays at the
/// end, so a broken notification setup is never hidden.
class NeuLookOutHome extends StatelessWidget {
  const NeuLookOutHome({super.key, required this.onOpenCircle});

  final VoidCallback onOpenCircle;

  @override
  Widget build(BuildContext context) {
    final CaregiverViewModel? caregiver = Get.isRegistered<CaregiverViewModel>()
        ? Get.find<CaregiverViewModel>()
        : null;
    final HomeViewModel? home = Get.isRegistered<HomeViewModel>()
        ? Get.find<HomeViewModel>()
        : null;

    return RefreshIndicator(
      color: context.neuFg,
      backgroundColor: context.neuBg,
      onRefresh: () async => caregiver?.loadPeopleIWatch(forceRefresh: true),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: _pagePadding,
        children: <Widget>[
          if (home != null)
            Obx(
              () =>
                  GreetingWidget(greeting: home.greeting, name: home.firstName),
            ),
          const NeuFinishSetupCard(spacingBefore: _gap),
          if (caregiver != null)
            Obx(() {
              final bool loaded =
                  caregiver.screenState.value == GenericScreenStates.loaded;
              final List<WatchedPersonDto> people = caregiver.sortedPeople;
              if (!loaded || people.isEmpty) return const SizedBox.shrink();
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  for (final WatchedPersonDto person in people)
                    Padding(
                      padding: const EdgeInsets.only(top: _gap),
                      child: NeuLookOutCard(
                        person: person,
                        onOpen: onOpenCircle,
                      ),
                    ),
                ],
              );
            }),
          if (caregiver != null) ...<Widget>[
            const SizedBox(height: _gap),
            const CaregiverReadinessCard(),
          ],
        ],
      ),
    );
  }
}

/// The board's two raised tiles under Finish setup: "Log · + Add seizure"
/// opens the add-seizure sheet; "Today · Daily check-in" opens Daily log on
/// today.
class NeuCheckInTiles extends StatelessWidget {
  const NeuCheckInTiles({super.key});

  void _addSeizure() {
    if (!Get.isRegistered<SeizureLogViewModel>()) {
      _openDailyLog();
      return;
    }
    final SeizureLogViewModel seizures = Get.find<SeizureLogViewModel>();
    AddSeizureLogBottomSheet.show(
      onAdd: seizures.addEntry,
      onUpdate: seizures.updateEntry,
      initialOccurredAt: DateTime.now(),
      onSaved: (DateTime occurredAt) {
        if (Get.isRegistered<DailyLogViewModel>()) {
          Get.find<DailyLogViewModel>().clearNoSeizuresReport(
            occurredAt.toLocal(),
          );
        }
      },
    );
  }

  void _openDailyLog() {
    if (Get.isRegistered<DailyLogViewModel>()) {
      final DailyLogViewModel daily = Get.find<DailyLogViewModel>();
      daily.selectDate(daily.today);
    }
    if (Get.isRegistered<RootViewModel>()) {
      Get.find<RootViewModel>().changePage(AppTab.dailyLog);
    }
  }

  @override
  Widget build(BuildContext context) => IntrinsicHeight(
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: Dimensions.sixteen,
      children: <Widget>[
        Expanded(
          child: _NeuHomeTile(
            label: 'LOG',
            value: '+ Add seizure',
            semanticLabel: 'Add seizure',
            onTap: _addSeizure,
          ),
        ),
        Expanded(
          child: _NeuHomeTile(
            label: 'TODAY',
            value: 'Daily check-in',
            semanticLabel: 'Daily check-in for today',
            onTap: _openDailyLog,
          ),
        ),
      ],
    ),
  );
}

/// Board tile: raised `sh(8, 18)`, radius 24, 14×16 padding, eyebrow over
/// a 15px bold value, at least 72 high.
class _NeuHomeTile extends StatelessWidget {
  const _NeuHomeTile({
    required this.label,
    required this.value,
    required this.semanticLabel,
    required this.onTap,
  });

  final String label;
  final String value;
  final String semanticLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => NeuPressable(
    radius: Dimensions.twentyFour,
    offset: 8,
    blur: 18,
    minHeight: 72,
    semanticLabel: semanticLabel,
    padding: const EdgeInsets.symmetric(
      horizontal: Dimensions.sixteen,
      vertical: Dimensions.fourteen,
    ),
    onTap: onTap,
    child: ExcludeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        spacing: Dimensions.six,
        children: <Widget>[
          Text(label, style: context.neuEyebrow),
          Text(value, style: context.neuText(15, weight: FontWeight.w700)),
        ],
      ),
    ),
  );
}

/// Days since the last seizure, as a raised card in the board's language:
/// an eyebrow, a big bold figure and a muted line.
class NeuLastSeizureCard extends StatelessWidget {
  const NeuLastSeizureCard({super.key, required this.days});

  final int? days;

  @override
  Widget build(BuildContext context) {
    final String headline;
    final String sub;
    if (days == null) {
      headline = '—';
      sub = 'No seizures logged yet';
    } else if (days == 0) {
      headline = 'Today';
      sub = 'Last seizure was today';
    } else if (days == 1) {
      headline = '1';
      sub = 'day since last seizure';
    } else {
      headline = '$days';
      sub = 'days since last seizure';
    }
    return Semantics(
      container: true,
      label: days == null
          ? 'Last seizure. $sub'
          : 'Last seizure. $headline $sub',
      excludeSemantics: true,
      child: NeuCard(
        padding: const EdgeInsets.all(Dimensions.twenty),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: Dimensions.ten,
          children: <Widget>[
            Text('LAST SEIZURE', style: context.neuEyebrow),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                headline,
                style: context.neuText(
                  56,
                  weight: FontWeight.w700,
                  height: 1,
                  letterSpacing: -1,
                ),
              ),
            ),
            Text(sub, style: context.neuText(14, color: context.neuMuted)),
          ],
        ),
      ),
    );
  }
}

class _NeuStatTile extends StatelessWidget {
  const _NeuStatTile({required this.label, required this.value});

  final String label;
  final int value;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    label: '$label: $value',
    excludeSemantics: true,
    child: NeuCard(
      padding: const EdgeInsets.symmetric(
        horizontal: Dimensions.sixteen,
        vertical: Dimensions.fourteen,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        spacing: Dimensions.six,
        children: <Widget>[
          Text(label.toUpperCase(), style: context.neuEyebrow),
          Text(
            '$value',
            style: context.neuText(22, weight: FontWeight.w700, height: 1),
          ),
        ],
      ),
    ),
  );
}

/// The last four weeks: inset cells for days with no seizure logged, ink
/// cells for days with one, today ringed.
class NeuActivityCard extends StatelessWidget {
  const NeuActivityCard({super.key, required this.cells});

  final List<GridCell> cells;

  @override
  Widget build(BuildContext context) {
    final int seizureDays = cells.where((GridCell c) => c.hasSeizure).length;
    return Semantics(
      container: true,
      label:
          'Activity, last 4 weeks: $seizureDays '
          '${seizureDays == 1 ? 'day' : 'days'} with a seizure logged.',
      excludeSemantics: true,
      child: NeuCard(
        padding: const EdgeInsets.fromLTRB(
          Dimensions.twenty,
          Dimensions.twenty,
          Dimensions.twenty,
          Dimensions.sixteen,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: Dimensions.fourteen,
          children: <Widget>[
            Text(
              'Activity',
              style: context.neuText(18, weight: FontWeight.w700),
            ),
            Column(
              spacing: Dimensions.six,
              children: <Widget>[
                Row(
                  spacing: Dimensions.six,
                  children: <Widget>[
                    for (final String d in <String>[
                      'M',
                      'T',
                      'W',
                      'T',
                      'F',
                      'S',
                      'S',
                    ])
                      Expanded(
                        child: Center(
                          child: Text(d, style: context.neuEyebrow),
                        ),
                      ),
                  ],
                ),
                for (int week = 0; week < 4; week++)
                  Row(
                    spacing: Dimensions.six,
                    children: <Widget>[
                      for (int day = 0; day < 7; day++)
                        Expanded(
                          child: AspectRatio(
                            aspectRatio: 1,
                            child: _NeuCell(cell: cells[week * 7 + day]),
                          ),
                        ),
                    ],
                  ),
              ],
            ),
            Wrap(
              spacing: Dimensions.sixteen,
              runSpacing: Dimensions.eight,
              children: <Widget>[
                for (final bool seizure in <bool>[true, false])
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      SizedBox.square(
                        dimension: Dimensions.twelve,
                        child: seizure
                            ? DecoratedBox(
                                decoration: BoxDecoration(
                                  color: context.neuFg,
                                  borderRadius: BorderRadius.circular(
                                    Dimensions.three,
                                  ),
                                ),
                              )
                            : const NeuWell(
                                radius: Dimensions.three,
                                depth: 2,
                                child: SizedBox.expand(),
                              ),
                      ),
                      const SizedBox(width: Dimensions.eight),
                      Flexible(
                        child: Text(
                          seizure ? 'Seizure' : 'No seizure logged',
                          style: context.neuText(13, color: context.neuMuted),
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _NeuCell extends StatelessWidget {
  const _NeuCell({required this.cell});

  final GridCell cell;

  @override
  Widget build(BuildContext context) {
    if (cell.isFuture) return const SizedBox.expand();
    final BorderRadius radius = BorderRadius.circular(Dimensions.eight);
    final Widget fill = cell.hasSeizure
        ? DecoratedBox(
            decoration: BoxDecoration(
              color: context.neuFg,
              borderRadius: radius,
            ),
          )
        : const NeuWell(
            radius: Dimensions.eight,
            depth: 2,
            child: SizedBox.expand(),
          );
    if (!cell.isToday) return fill;
    return DecoratedBox(
      position: DecorationPosition.foreground,
      decoration: BoxDecoration(
        borderRadius: radius,
        border: Border.all(
          color: cell.hasSeizure ? context.neuBg : context.neuFg,
          width: 2,
        ),
      ),
      child: fill,
    );
  }
}

/// Someone this user looks out for (board: "You look out for" card). The
/// card opens Circle; the call button calls them; during an SOS "Open
/// alert" opens the alert straight away.
class NeuLookOutCard extends StatefulWidget {
  const NeuLookOutCard({super.key, required this.person, required this.onOpen});

  final WatchedPersonDto person;
  final VoidCallback onOpen;

  @override
  State<NeuLookOutCard> createState() => _NeuLookOutCardState();
}

class _NeuLookOutCardState extends State<NeuLookOutCard> {
  bool _down = false;

  void _set(bool down) {
    if (mounted && _down != down) setState(() => _down = down);
  }

  String get _initials {
    final List<String> parts = widget.person.ownerName
        .trim()
        .split(RegExp(r'\s+'))
        .where((String p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '?';
    return parts.take(2).map((String p) => p[0].toUpperCase()).join();
  }

  String get _status {
    final WatchedPersonDto p = widget.person;
    switch (p.status) {
      case WatchedPersonStatus.sos:
        return 'SOS sent${p.lastAlertAt == null ? '' : ' · ${relativeTime(p.lastAlertAt!)}'}';
      case WatchedPersonStatus.headsUp:
        return 'Heads Up sent${p.headsUpAt == null ? '' : ' · ${relativeTime(p.headsUpAt!)}'}';
      case WatchedPersonStatus.monitoring:
        return 'All clear';
      case WatchedPersonStatus.unknown:
        return 'Status not refreshed';
    }
  }

  @override
  Widget build(BuildContext context) {
    final WatchedPersonDto person = widget.person;
    final bool sos = person.status == WatchedPersonStatus.sos;
    final bool canCall = person.ownerPhone != null;
    final TextStyle statusStyle = context.neuText(
      13,
      color: sos ? context.neuSosInk : context.neuMuted,
      weight: sos ? FontWeight.w700 : FontWeight.w400,
    );

    final Widget main = Semantics(
      button: true,
      label: 'You look out for ${person.ownerName}. $_status. Opens Circle',
      excludeSemantics: true,
      onTap: widget.onOpen,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => _set(true),
        onTapUp: (_) => _set(false),
        onTapCancel: () => _set(false),
        onTap: () {
          HapticFeedback.selectionClick();
          widget.onOpen();
        },
        child: Row(
          children: <Widget>[
            NeuRingBadge(
              child: Text(
                _initials,
                style: context.neuText(14, weight: FontWeight.w700),
              ),
            ),
            const SizedBox(width: Dimensions.fourteen),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: Dimensions.two,
                children: <Widget>[
                  Text('YOU LOOK OUT FOR', style: context.neuEyebrow),
                  Text(
                    person.ownerName,
                    style: context.neuText(16, weight: FontWeight.w700),
                  ),
                  if (person.status == WatchedPersonStatus.headsUp)
                    Text(_status, style: statusStyle)
                  else
                    LiveStatusLabel(
                      label: _status,
                      color: sos ? context.neuSosInk : context.neuMuted,
                      indicatorSize: 10,
                      gap: Dimensions.six,
                      textStyle: statusStyle,
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );

    final Widget content = Padding(
      padding: const EdgeInsets.all(Dimensions.sixteen),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: Dimensions.fortyEight),
            child: Row(
              children: <Widget>[
                Expanded(child: main),
                const SizedBox(width: Dimensions.twelve),
                NeuIconButton(
                  icon: Icons.call,
                  tooltip: 'Call ${person.ownerName}',
                  onPressed: canCall
                      ? () {
                          HapticFeedback.heavyImpact();
                          CallService.call(person.ownerPhone);
                        }
                      : null,
                ),
                const SizedBox(width: Dimensions.eight),
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: widget.onOpen,
                  child: NeuChevron(color: context.neuFg),
                ),
              ],
            ),
          ),
          if (sos) ...<Widget>[
            const SizedBox(height: Dimensions.sixteen),
            NeuPressable(
              radius: Dimensions.circular,
              minHeight: 56,
              heavyHaptic: true,
              semanticLabel: 'Open alert',
              onTap: person.activeAlertId == null
                  ? null
                  : () => openIncomingAlert(person.activeAlertId!),
              child: Center(
                child: ExcludeSemantics(
                  child: Text(
                    'Open alert',
                    style: context.neuText(
                      17,
                      weight: FontWeight.w700,
                      color: person.activeAlertId == null
                          ? context.neuFaint
                          : context.neuSosInk,
                    ),
                  ),
                ),
              ),
            ),
          ] else if (person.status == WatchedPersonStatus.headsUp &&
              (person.headsUpNote?.trim().isNotEmpty ?? false)) ...<Widget>[
            const SizedBox(height: Dimensions.fourteen),
            NeuInset(
              radius: Dimensions.eighteen,
              padding: const EdgeInsets.symmetric(
                horizontal: Dimensions.sixteen,
                vertical: Dimensions.fourteen,
              ),
              child: Text(
                '"${person.headsUpNote!.trim()}"',
                style: context.neuText(14, height: 1.45),
              ),
            ),
          ] else if (person.daysSinceLastSeizure != null ||
              person.lastAlertAt != null) ...<Widget>[
            const SizedBox(height: Dimensions.fourteen),
            Row(
              spacing: Dimensions.twelve,
              children: <Widget>[
                if (person.daysSinceLastSeizure != null)
                  _InsetStat(
                    label: 'Since last seizure',
                    value: '${person.daysSinceLastSeizure}d',
                  ),
                if (person.lastAlertAt != null)
                  _InsetStat(
                    label: 'Last alert',
                    value: _relativeShort(person.lastAlertAt!),
                  ),
              ],
            ),
          ],
        ],
      ),
    );

    final Duration duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 140);
    return _down
        ? NeuWell(radius: Dimensions.twentyFour, depth: 5, child: content)
        : AnimatedContainer(
            duration: duration,
            curve: Curves.easeInOut,
            decoration: BoxDecoration(
              color: context.neuBg,
              borderRadius: BorderRadius.circular(Dimensions.twentyFour),
              boxShadow: context.neuRaise(8, 18),
            ),
            child: content,
          );
  }
}

class _InsetStat extends StatelessWidget {
  const _InsetStat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Expanded(
    child: Semantics(
      container: true,
      label: '$label: $value',
      excludeSemantics: true,
      child: NeuInset(
        radius: Dimensions.sixteen,
        padding: const EdgeInsets.symmetric(
          horizontal: Dimensions.fourteen,
          vertical: Dimensions.twelve,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: Dimensions.four,
          children: <Widget>[
            Text(label.toUpperCase(), style: context.neuEyebrow),
            Text(
              value,
              style: context.neuText(18, weight: FontWeight.w700, height: 1),
            ),
          ],
        ),
      ),
    ),
  );
}

String _relativeShort(DateTime at) {
  final Duration since = DateTime.now().difference(at);
  if (since.inHours < 1) return '${since.inMinutes}m';
  if (since.inHours < 24) return '${since.inHours}h';
  return '${since.inDays}d';
}
