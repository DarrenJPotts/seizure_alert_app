import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:seizure_app/core/constants/dimensions.dart';
import 'package:seizure_app/core/dtos/contact_dto.dart';
import 'package:seizure_app/core/helpers/app_snackbar.dart';
import 'package:seizure_app/core/routes/app_routes.dart';
import 'package:seizure_app/core/services/wearable_service.dart';
import 'package:seizure_app/core/themes/app_palette.dart';
import 'package:seizure_app/core/widgets/bottom_sheet/app_bottom_sheet.dart';
import 'package:seizure_app/features/contacts/view_models/contacts_view_model.dart';
import 'package:seizure_app/features/contacts/widgets/add_contact_bottom_sheet.dart';
import 'package:seizure_app/features/contacts/widgets/test_alert.dart';
import 'package:seizure_app/features/home/models/setup_item.dart';
import 'package:seizure_app/features/home/view_models/finish_setup_view_model.dart';
import 'package:seizure_app/features/profile/view_models/profile_view_model.dart';
import 'package:seizure_app/features/medical_card/medical_card_sheet.dart';
import 'package:seizure_app/features/circle/circle_view.dart';
import 'package:seizure_app/features/root/root_view.dart';
import 'package:seizure_app/features/safety_readiness/widgets/pairing_code_sheet.dart';

/// Opens what a Finish setup item needs. Each one reuses the existing flow:
/// the add-contact sheet, the system permission prompts, Garmin pairing,
/// and the profile editor for the medical card.
Future<void> openSetupItem(
  BuildContext context,
  FinishSetupViewModel vm,
  SetupItem item,
) async {
  switch (item.id) {
    case SetupItemId.account:
      return;
    case SetupItemId.connected:
      await enterInviteCode(context);
      return;
    case SetupItemId.circle:
      await _openCircle(context);
      return;
    case SetupItemId.location:
    case SetupItemId.notifications:
      await AppBottomSheet.show<void>(
        context: context,
        builder: (_) => _PermissionSheet(vm: vm, id: item.id),
      );
      return;
    case SetupItemId.homeWidget:
      if (Get.isRegistered<ProfileViewModel>()) {
        await Get.find<ProfileViewModel>().addHomeWidget();
      }
      return;
    case SetupItemId.watch:
      await showWatchSheet(context, vm);
      return;
    case SetupItemId.card:
      await openMedicalCard(context);
      return;
  }
}

Future<void> _openAddContact() async {
  final ContactsViewModel contacts = Get.find<ContactsViewModel>();
  await AddContactBottomSheet.show(
    onAdd: contacts.addContact,
    onUpdate: contacts.updateContact,
    onSendInvite: contacts.createCircleInvite,
  );
}

Future<void> _openCircle(BuildContext context) async {
  if (!Get.isRegistered<ContactsViewModel>()) return;
  if (Get.find<ContactsViewModel>().contacts.isEmpty) {
    await _openAddContact();
    return;
  }
  await AppBottomSheet.show<void>(
    context: context,
    builder: (_) => const _CircleSheet(),
  );
}

/// The Medical card sheet (fields, live preview and Share), from Home's
/// Finish setup or Profile.
Future<void> openMedicalCard(BuildContext context) async {
  if (!Get.isRegistered<ProfileViewModel>()) return;
  final ProfileViewModel profile = Get.find<ProfileViewModel>();
  if (profile.user.value == null) await profile.fetchProfile();
  if (profile.user.value == null) {
    showAppSnackbar(
      'Profile not loaded',
      'Check your connection and try again.',
    );
    return;
  }
  if (!context.mounted) return;
  await MedicalCardSheet.show(
    context,
    user: profile.user.value!,
    onSave: profile.updateMedicalCard,
  );
}

/// Pairing a Garmin watch, from Home's Finish setup or Profile › Watch.
Future<void> showWatchSheet(BuildContext context, FinishSetupViewModel vm) =>
    AppBottomSheet.show<void>(
      context: context,
      builder: (_) => WatchPairingSheet(vm: vm),
    );

class _SheetTitle extends StatelessWidget {
  const _SheetTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: Text(
      text,
      style: Theme.of(
        context,
      ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
    ),
  );
}

ButtonStyle _primary() => ElevatedButton.styleFrom(
  minimumSize: const Size.fromHeight(56),
  shape: const StadiumBorder(),
);

ButtonStyle _secondary() => OutlinedButton.styleFrom(
  minimumSize: const Size.fromHeight(52),
  shape: const StadiumBorder(),
);

// ------------------------------------------------------------------ Circle

class _CircleSheet extends StatelessWidget {
  const _CircleSheet();

  @override
  Widget build(BuildContext context) {
    final ContactsViewModel contacts = Get.find<ContactsViewModel>();
    final TextTheme text = Theme.of(context).textTheme;
    return AppBottomSheetContent(
      child: Obx(() {
        final List<ContactDto> all = contacts.contacts.toList();
        final List<ContactDto> ready = all
            .where((ContactDto c) => c.isPushReady)
            .toList();
        final bool sending = contacts.sendingTestAlert.value;
        final String summary = ready.isEmpty
            ? 'Nobody in your Circle can get alerts yet. Each person needs '
                  'the app and your invite code, then they appear here as '
                  'connected.'
            : ready.length == 1
            ? '${ready.first.name} will get your SOS and Heads Ups.'
            : '${ready.length} people will get your SOS and Heads Ups.';
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            const _SheetTitle('Your Circle'),
            const SizedBox(height: Dimensions.twelve),
            Text(
              summary,
              style: text.bodyMedium?.copyWith(
                color: context.secondaryInk,
                height: 1.45,
              ),
            ),
            const SizedBox(height: Dimensions.twentyFour),
            if (ready.isNotEmpty) ...<Widget>[
              ElevatedButton(
                style: _primary(),
                onPressed: sending
                    ? null
                    : () => confirmAndSendTestAlert(context, contacts),
                child: Text(sending ? 'Sending test…' : 'Send a test alert'),
              ),
              const SizedBox(height: Dimensions.twelve),
            ],
            OutlinedButton(
              style: _secondary(),
              onPressed: () {
                Get.back<void>();
                _openAddContact();
              },
              child: const Text('Add someone'),
            ),
            const SizedBox(height: Dimensions.eight),
            TextButton(
              onPressed: () {
                Get.back<void>();
                if (Get.isRegistered<RootViewModel>()) {
                  Get.find<RootViewModel>().changePage(AppTab.circle);
                }
              },
              child: const Text('Open Circle'),
            ),
          ],
        );
      }),
    );
  }
}

// ------------------------------------------------------------ Permissions

/// Says why before the system prompt, then opens it (or settings, if it was
/// blocked before).
class _PermissionSheet extends StatelessWidget {
  const _PermissionSheet({required this.vm, required this.id});

  final FinishSetupViewModel vm;
  final SetupItemId id;

  bool get _location => id == SetupItemId.location;

  String _body(List<String> watched) {
    if (_location) {
      return 'Seizure Alert reads your location once when you send an SOS or '
          'a Heads Up, and never in the background.';
    }
    if (vm.sosOff) {
      final String who = watched.length == 1 ? watched.first : 'they';
      return "SOS alerts and Heads Ups arrive as notifications. Without them, "
          "you won't know when $who need${watched.length == 1 ? 's' : ''} "
          'help.';
    }
    return 'Get Heads Up check-in reminders, medication reminders, and alerts '
        'from people you look out for.';
  }

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    return AppBottomSheetContent(
      child: Obx(() {
        final bool on = _location
            ? vm.locationGranted.value
            : vm.notificationsOn;
        final bool busy = vm.requestingPermission.value;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Align(
              alignment: Alignment.centerLeft,
              child: ExcludeSemantics(
                child: Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    border: context.designBorder,
                    borderRadius: BorderRadius.circular(Dimensions.sixteen),
                  ),
                  child: Icon(
                    _location
                        ? Icons.location_on_outlined
                        : Icons.notifications_outlined,
                    color: context.ink,
                  ),
                ),
              ),
            ),
            const SizedBox(height: Dimensions.sixteen),
            _SheetTitle(_location ? 'Location for alerts' : 'Notifications'),
            const SizedBox(height: Dimensions.twelve),
            Text(
              _body(vm.inputs.watchedNames),
              style: text.bodyLarge?.copyWith(height: 1.45),
            ),
            const SizedBox(height: Dimensions.eight),
            Semantics(
              liveRegion: true,
              child: Text(
                on
                    ? "It's on for this phone."
                    : "Your phone will ask next. You can change this later in "
                          "your phone's settings.",
                style: text.bodySmall?.copyWith(color: context.secondaryInk),
              ),
            ),
            const SizedBox(height: Dimensions.twentyFour),
            ElevatedButton(
              style: _primary(),
              onPressed: busy
                  ? null
                  : () async {
                      if (on) {
                        Get.back<void>();
                        return;
                      }
                      HapticFeedback.selectionClick();
                      if (_location) {
                        await vm.requestLocation();
                      } else {
                        await vm.requestNotifications();
                      }
                    },
              child: Text(on ? 'Done' : 'Continue'),
            ),
            if (!on) ...<Widget>[
              const SizedBox(height: Dimensions.eight),
              TextButton(
                onPressed: Get.back<void>,
                child: const Text('Not now'),
              ),
            ],
          ],
        );
      }),
    );
  }
}

// ------------------------------------------------------------------ Watch

class WatchPairingSheet extends StatefulWidget {
  const WatchPairingSheet({super.key, required this.vm});

  final FinishSetupViewModel vm;

  @override
  State<WatchPairingSheet> createState() => _WatchPairingSheetState();
}

class _WatchPairingSheetState extends State<WatchPairingSheet> {
  bool _creating = false;

  Future<void> _getCode() async {
    if (_creating) return;
    HapticFeedback.selectionClick();
    setState(() => _creating = true);
    final result = await WearableService.instance().createPairingCode();
    if (!mounted) return;
    setState(() => _creating = false);
    if (!result.isSuccess || result.data == null) {
      showAppSnackbar(
        'No pairing code',
        result.error ?? 'A pairing code could not be created.',
      );
      return;
    }
    final BuildContext? root = Get.context;
    Get.back<void>();
    if (root != null && root.mounted) {
      await showPairingCodeSheet(root, result.data!);
    }
  }

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    return AppBottomSheetContent(
      child: Obx(() {
        final bool paired = widget.vm.watchPaired.value;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            const _SheetTitle('Pair your watch'),
            const SizedBox(height: Dimensions.twelve),
            Text(
              paired
                  ? 'Your watch is paired. It can send an SOS and show your '
                        'current safety state.'
                  : 'Optional. A paired Garmin watch can send an SOS and show '
                        'your current safety state. Open Seizure Alert on the '
                        'watch; you will get a six-digit code to enter on it.',
              style: text.bodyLarge?.copyWith(height: 1.45),
            ),
            const SizedBox(height: Dimensions.twentyFour),
            if (paired)
              ElevatedButton(
                style: _primary(),
                onPressed: () {
                  Get.back<void>();
                  Get.toNamed<void>(AppRoutes.safetyReadiness);
                },
                child: const Text('Manage in Safety setup'),
              )
            else ...<Widget>[
              ElevatedButton(
                style: _primary(),
                onPressed: _creating ? null : _getCode,
                child: Text(_creating ? 'Getting code…' : 'Get pairing code'),
              ),
              const SizedBox(height: Dimensions.eight),
              TextButton(
                onPressed: Get.back<void>,
                child: const Text('Not now'),
              ),
            ],
          ],
        );
      }),
    );
  }
}
