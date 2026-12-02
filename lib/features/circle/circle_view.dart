import 'package:seizure_app/core/widgets/app_loader.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:seizure_app/core/constants/dimensions.dart';
import 'package:seizure_app/core/dtos/contact_dto.dart';
import 'package:seizure_app/core/dtos/watched_person_dto.dart';
import 'package:seizure_app/core/enums/generic_screen_states.dart';
import 'package:seizure_app/core/helpers/app_snackbar.dart';
import 'package:seizure_app/core/routes/app_routes.dart';
import 'package:seizure_app/core/services/app_mode_service.dart';
import 'package:seizure_app/core/themes/app_palette.dart';
import 'package:seizure_app/core/widgets/bottom_sheet/app_bottom_sheet.dart';
import 'package:seizure_app/core/widgets/settings/settings_group.dart';
import 'package:seizure_app/core/widgets/settings/settings_screen_header.dart';
import 'package:seizure_app/features/caregiver/view_models/caregiver_view_model.dart';
import 'package:seizure_app/features/circle/widgets/circle_person_sheet.dart';
import 'package:seizure_app/features/circle/widgets/circle_rows.dart';
import 'package:seizure_app/features/circle/widgets/circle_sheet_parts.dart';
import 'package:seizure_app/features/circle/widgets/neu_circle_view.dart';
import 'package:seizure_app/features/circle/widgets/sos_question_sheet.dart';
import 'package:seizure_app/features/contacts/view_models/contacts_view_model.dart';
import 'package:seizure_app/features/contacts/widgets/add_contact_bottom_sheet.dart';
import 'package:seizure_app/features/contacts/widgets/test_alert.dart';
import 'package:seizure_app/features/root/root_view.dart';
import 'package:seizure_app/features/sos/widgets/sos_on_phone_setting.dart';

/// Opens the invite-code screen. Resolves to the name of the person whose
/// Circle was joined, or null if no invite was accepted.
typedef RedeemInviteCode = Future<String?> Function();

Future<String?> _openInviteCodeScreen() async {
  // Named GetX routes are created as dynamic routes. Validate the result
  // after navigation rather than casting the route itself to Route<String?>.
  final dynamic result = await Get.toNamed<dynamic>(AppRoutes.circleInvite);
  return result is String ? result : null;
}

/// The Circle tab, the same for everyone. Two directions:
/// "Your alerts go to" (this user's contacts) and "You look out for" (the
/// people whose alerts reach this phone). Each has one add action.
class CircleView extends StatelessWidget {
  const CircleView({super.key, this.redeemInviteCode});

  /// Replaced in tests; opens the invite-code screen by default.
  final RedeemInviteCode? redeemInviteCode;

  Future<void> _refresh() async {
    final List<Future<void>> work = <Future<void>>[];
    if (Get.isRegistered<CaregiverViewModel>()) {
      work.add(
        Get.find<CaregiverViewModel>().loadPeopleIWatch(forceRefresh: true),
      );
    }
    if (Get.isRegistered<ContactsViewModel>()) {
      final ContactsViewModel contacts = Get.find<ContactsViewModel>();
      if (contacts.screenState.value == GenericScreenStates.error) {
        contacts.retry();
      }
    }
    await Future.wait(work);
  }

  @override
  Widget build(BuildContext context) {
    if (context.design.neumorphic) {
      return NeuCircleView(
        caregiverOnly:
            Get.isRegistered<AppModeService>() &&
            Get.find<AppModeService>().caregiverMode.value,
        onRefresh: _refresh,
        onAdd: () => _addToCircle(Get.find<ContactsViewModel>()),
        onEnterCode: () => enterInviteCode(
          context,
          redeem: redeemInviteCode ?? _openInviteCodeScreen,
        ),
      );
    }
    return _buildDotMatrix(context);
  }

  Widget _buildDotMatrix(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: <Widget>[
      const SettingsScreenHeader(title: 'Circle'),
      Expanded(
        child: RefreshIndicator(
          onRefresh: _refresh,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(
              Dimensions.twenty,
              Dimensions.six,
              Dimensions.twenty,
              Dimensions.twentyFour,
            ),
            children: <Widget>[
              Text(
                'Who gets your alerts, and who you look out for.',
                style: Theme.of(
                  context,
                ).textTheme.bodyMedium?.copyWith(color: context.secondaryInk),
              ),
              SizedBox(height: context.design.sectionGap),
              if (!Get.isRegistered<AppModeService>() ||
                  !Get.find<AppModeService>().caregiverMode.value) ...[
                const _YourAlertsSection(),
                SizedBox(height: context.design.sectionGap),
              ],
              _LookOutForSection(
                onEnterCode: () => enterInviteCode(
                  context,
                  redeem: redeemInviteCode ?? _openInviteCodeScreen,
                ),
              ),
              if (Get.isRegistered<AppModeService>() &&
                  Get.find<AppModeService>().caregiverMode.value)
                TextButton.icon(
                  onPressed: () => Get.toNamed<dynamic>(AppRoutes.alertHistory),
                  icon: const Icon(Icons.history),
                  label: const Text('Alert history'),
                ),
              const SizedBox(height: Dimensions.twentyFour),
              Text(
                'People in your Circle see your location only when you send '
                'an alert.',
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(color: context.secondaryInk),
              ),
            ],
          ),
        ),
      ),
    ],
  );
}

/// Opens the sheet that adds someone to "Your alerts go to".
void _addToCircle(ContactsViewModel contacts) {
  HapticFeedback.selectionClick();
  AddContactBottomSheet.show(
    onAdd: contacts.addContact,
    onUpdate: contacts.updateContact,
    onSendInvite: contacts.createCircleInvite,
  );
}

/// The one way in to someone else's Circle. After a code is accepted, a
/// person with SOS on is asked once whether they need SOS themselves.
Future<void> enterInviteCode(
  BuildContext context, {
  RedeemInviteCode redeem = _openInviteCodeScreen,
}) async {
  HapticFeedback.selectionClick();
  final String? joined = await redeem();
  if (joined == null) return;

  if (Get.isRegistered<CaregiverViewModel>()) {
    unawaited(
      Get.find<CaregiverViewModel>().loadPeopleIWatch(forceRefresh: true),
    );
  }
  if (!Get.isRegistered<AppModeService>() ||
      !Get.isRegistered<RootViewModel>()) {
    return;
  }
  final AppModeService mode = Get.find<AppModeService>();
  final RootViewModel root = Get.find<RootViewModel>();
  if (!root.sosOnThisPhone || mode.askedSosAfterInvite.value) return;

  await mode.setAskedSosAfterInvite(true);
  if (!context.mounted) return;
  final bool? keep = await AppBottomSheet.show<bool>(
    context: context,
    builder: (_) => SosQuestionSheet(connectedName: joined),
  );
  if (!context.mounted) return;
  if (keep == false) {
    await changeSosOnThisPhone(context, root, false, confirm: false);
  } else if (keep == true) {
    showAppSnackbar('SOS stays on', 'You can use it any time.');
  }
}

/// "YOUR ALERTS GO TO   03"
class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, this.count, this.semantics});

  final String title;
  final int? count;
  final String? semantics;

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    label: semantics ?? title,
    excludeSemantics: true,
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: <Widget>[
        Expanded(child: SettingsGroupHeader(title)),
        if (count != null)
          Text(
            count!.toString().padLeft(2, '0'),
            textScaler: MediaQuery.textScalerOf(
              context,
            ).clamp(maxScaleFactor: 1.5),
            style: context.design.displayFace(
              TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w700,
                height: 1,
                color: context.ink,
              ),
            ),
          ),
      ],
    ),
  );
}

class _YourAlertsSection extends StatelessWidget {
  const _YourAlertsSection();

  @override
  Widget build(BuildContext context) {
    final ContactsViewModel contacts = Get.find<ContactsViewModel>();
    return Obx(() {
      final GenericScreenStates state = contacts.screenState.value;
      final List<ContactDto> list = contacts.contacts.toList();
      final bool loading =
          state == GenericScreenStates.initial ||
          state == GenericScreenStates.loading;
      final bool failed = state == GenericScreenStates.error;
      final bool canTest = list.any((ContactDto c) => c.isPushReady);
      final int count = list.length;

      final Widget body;
      if (loading) {
        body = Padding(
          padding: const EdgeInsets.all(Dimensions.twentyFour),
          child: Center(child: AppLoader()),
        );
      } else if (failed) {
        body = _Message(
          title: 'Could not load your Circle',
          detail: 'Check your connection and try again.',
          action: OutlinedButton(
            onPressed: contacts.retry,
            child: const Text('Try again'),
          ),
        );
      } else if (list.isEmpty) {
        body = const _Message(
          title: 'No one yet',
          detail:
              'Until someone is here, an SOS is only recorded on this phone.',
        );
      } else {
        body = SettingsGroup(
          children: <Widget>[
            for (final ContactDto contact in list)
              CircleContactRow(
                contact: contact,
                onTap: () => showCirclePersonSheet(context, contacts, contact),
              ),
          ],
        );
      }

      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          _SectionHeader(
            title: 'Your alerts go to',
            count: loading || failed ? null : count,
            semantics: loading || failed
                ? 'Your alerts go to'
                : 'Your alerts go to, $count '
                      '${count == 1 ? 'person' : 'people'}',
          ),
          const SizedBox(height: Dimensions.ten),
          body,
          if (!loading && !failed) ...<Widget>[
            const SizedBox(height: Dimensions.twelve),
            if (list.isEmpty)
              ElevatedButton(
                style: circlePrimaryButton(),
                onPressed: () => _addToCircle(contacts),
                child: const Text('+ Add someone'),
              )
            else
              OutlinedButton(
                style: circleSecondaryButton(),
                onPressed: () => _addToCircle(contacts),
                child: const Text('+ Add someone'),
              ),
          ],
          if (canTest) ...<Widget>[
            const SizedBox(height: Dimensions.four),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                style: TextButton.styleFrom(
                  minimumSize: const Size(0, Dimensions.fortyEight),
                ),
                onPressed: contacts.sendingTestAlert.value
                    ? null
                    : () => confirmAndSendTestAlert(context, contacts),
                icon: const Icon(Icons.notifications_active_outlined),
                label: Text(
                  contacts.sendingTestAlert.value
                      ? 'Sending test…'
                      : 'Send a test alert',
                ),
              ),
            ),
          ],
        ],
      );
    });
  }
}

class _LookOutForSection extends StatelessWidget {
  const _LookOutForSection({required this.onEnterCode});

  final VoidCallback onEnterCode;

  @override
  Widget build(BuildContext context) {
    final CaregiverViewModel? caregiver = Get.isRegistered<CaregiverViewModel>()
        ? Get.find<CaregiverViewModel>()
        : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        const _SectionHeader(title: 'You look out for'),
        const SizedBox(height: Dimensions.ten),
        if (caregiver != null)
          Obx(() {
            final GenericScreenStates state = caregiver.screenState.value;
            if (state == GenericScreenStates.loading ||
                state == GenericScreenStates.initial) {
              return Padding(
                padding: const EdgeInsets.all(Dimensions.twentyFour),
                child: Center(child: AppLoader()),
              );
            }
            if (state == GenericScreenStates.error) {
              return _Message(
                title: 'Could not load who you look out for',
                detail:
                    'Their alerts still reach this phone. Check your '
                    'connection and try again.',
                action: OutlinedButton(
                  onPressed: () =>
                      caregiver.loadPeopleIWatch(forceRefresh: true),
                  child: const Text('Try again'),
                ),
              );
            }
            final List<WatchedPersonDto> people = caregiver.sortedPeople;
            if (people.isEmpty) {
              return const _Message(
                title: 'No one yet',
                detail:
                    'When someone adds you to their Circle, they send you a '
                    'code. Enter it to get their alerts.',
              );
            }
            return SettingsGroup(
              children: <Widget>[
                for (final WatchedPersonDto person in people)
                  CircleWatchedRow(person: person),
              ],
            );
          }),
        const SizedBox(height: Dimensions.twelve),
        OutlinedButton(
          style: circleSecondaryButton(),
          onPressed: onEnterCode,
          child: const Text('Enter an invite code'),
        ),
      ],
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({required this.title, required this.detail, this.action});

  final String title;
  final String detail;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(Dimensions.sixteen),
      decoration: BoxDecoration(
        border: Border.all(color: context.ink.withValues(alpha: 0.2)),
        borderRadius: BorderRadius.circular(context.design.cardRadius),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            title,
            style: text.bodyLarge?.copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: Dimensions.four),
          Text(
            detail,
            style: text.bodyMedium?.copyWith(
              color: context.secondaryInk,
              height: 1.45,
            ),
          ),
          if (action != null) ...<Widget>[
            const SizedBox(height: Dimensions.twelve),
            action!,
          ],
        ],
      ),
    );
  }
}
