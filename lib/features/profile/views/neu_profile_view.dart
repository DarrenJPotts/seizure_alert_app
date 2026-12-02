import 'package:seizure_app/core/widgets/app_loader.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:seizure_app/core/constants/dimensions.dart';
import 'package:seizure_app/core/constants/privacy_notice.dart';
import 'package:seizure_app/core/dtos/contact_dto.dart';
import 'package:seizure_app/core/dtos/medication_reminder_dto.dart';
import 'package:seizure_app/core/dtos/user_dto.dart';
import 'package:seizure_app/core/routes/app_routes.dart';
import 'package:seizure_app/core/services/app_mode_service.dart';
import 'package:seizure_app/core/widgets/appearance_settings.dart';
import 'package:seizure_app/core/widgets/neu/neu.dart';
import 'package:seizure_app/core/widgets/neu_well.dart';
import 'package:seizure_app/core/widgets/privacy_notice_sheet.dart';
import 'package:seizure_app/core/widgets/settings/neu_settings.dart';
import 'package:seizure_app/features/caregiver/view_models/caregiver_view_model.dart';
import 'package:seizure_app/features/circle/models/circle_status.dart';
import 'package:seizure_app/features/contacts/view_models/contacts_view_model.dart';
import 'package:seizure_app/features/cycle/cycle_view.dart';
import 'package:seizure_app/features/cycle/view_models/cycle_view_model.dart';
import 'package:seizure_app/features/home/view_models/finish_setup_view_model.dart';
import 'package:seizure_app/features/home/widgets/finish_setup_sheets.dart';
import 'package:seizure_app/features/profile/view_models/profile_view_model.dart';
import 'package:seizure_app/features/root/root_view.dart';
import 'package:seizure_app/features/safety_readiness/models/safety_summary.dart';
import 'package:seizure_app/features/sos/view_models/sos_view_model.dart';
import 'package:seizure_app/features/sos/widgets/sos_on_phone_setting.dart';

import 'widgets/change_password_sheet.dart';
import 'widgets/delete_account_sheet.dart';
import 'widgets/edit_profile_bottom_sheet.dart';
import 'widgets/email_sheet.dart';
import 'widgets/medications_sheet.dart';
import 'widgets/sign_out.dart';

/// Profile in the Neumorphic style (board `NeuProfile.dc.html`): the
/// 24px title, a raised identity card, then raised section cards. Same
/// rows, data and sheets as the Dot matrix Profile.
class NeuProfileContent extends GetView<ProfileViewModel> {
  const NeuProfileContent({
    super.key,
    required this.user,
    required this.sosOn,
    this.signOut,
  });

  final UserDto user;
  final bool sosOn;
  final Future<void> Function()? signOut;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: context.neuBg,
    child: ListView(
      padding: const EdgeInsets.fromLTRB(
        Dimensions.twenty,
        Dimensions.eight,
        Dimensions.twenty,
        Dimensions.twentyFour,
      ),
      children: <Widget>[
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: Dimensions.fortyEight),
          child: Align(
            alignment: Alignment.centerLeft,
            child: Semantics(
              header: true,
              child: Text(
                'Profile',
                style: context.neuText(
                  24,
                  weight: FontWeight.w700,
                  letterSpacing: -0.24,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: Dimensions.twenty),
        _NeuIdentityCard(user: user),
        const SizedBox(height: Dimensions.twenty),
        if (sosOn) ...<Widget>[
          _NeuEmergencySection(user: user),
          const SizedBox(height: Dimensions.twenty),
        ],
        _NeuSafetySection(sosOn: sosOn),
        const SizedBox(height: Dimensions.twenty),
        _NeuAppSection(sosOn: sosOn),
        const SizedBox(height: Dimensions.twenty),
        _NeuAccountSection(user: user, signOut: signOut),
        const SizedBox(height: Dimensions.twenty),
        Center(
          child: Semantics(
            button: true,
            label: 'Delete account',
            excludeSemantics: true,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () {
                HapticFeedback.selectionClick();
                DeleteAccountSheet.show(onDelete: controller.deleteAccount);
              },
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  minHeight: Dimensions.fortyEight,
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: Dimensions.sixteen,
                  ),
                  child: Center(
                    widthFactor: 1,
                    child: Text(
                      'Delete account',
                      style: context
                          .neuText(
                            14,
                            weight: FontWeight.w700,
                            color: context.neuMuted,
                          )
                          .copyWith(
                            decoration: TextDecoration.underline,
                            decorationColor: context.neuMuted,
                          ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: Dimensions.twenty),
        const _NeuVersion(),
      ],
    ),
  );
}

/// Loading and error in the Neumorphic style.
class NeuProfileState extends StatelessWidget {
  const NeuProfileState({super.key, this.message, this.onRetry});

  /// Null while loading.
  final String? message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: context.neuBg,
    child: Center(
      child: message == null
          ? AppLoader()
          : SingleChildScrollView(
              padding: const EdgeInsets.all(Dimensions.twentyFour),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: Dimensions.sixteen,
                children: <Widget>[
                  Text(
                    message!,
                    textAlign: TextAlign.center,
                    style: context.neuText(15, height: 1.5),
                  ),
                  NeuActionButton(
                    label: 'Try again',
                    primary: true,
                    onPressed: onRetry,
                  ),
                ],
              ),
            ),
    ),
  );
}

class _NeuIdentityCard extends GetView<ProfileViewModel> {
  const _NeuIdentityCard({required this.user});

  final UserDto user;

  @override
  Widget build(BuildContext context) {
    final String? phone = user.phone?.trim();
    // At large text sizes Edit goes under the name so the name and number
    // keep the width.
    final bool stacked = MediaQuery.textScalerOf(context).scale(16) > 22;
    final Widget edit = NeuSmallPill(
      label: 'Edit',
      semanticLabel: 'Edit name and phone',
      onPressed: () => EditProfileBottomSheet.show(
        user: controller.user.value,
        onSave: controller.updateProfile,
      ),
    );
    final Widget row = Row(
      children: <Widget>[
        ExcludeSemantics(
          child: SizedBox.square(
            dimension: 60,
            child: NeuWell(
              circle: true,
              depth: 4,
              color: context.neuBg,
              child: Center(
                child: Text(
                  initialsOf(user.displayName),
                  textScaler: TextScaler.noScaling,
                  style: context.neuText(22, weight: FontWeight.w700),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: Dimensions.fourteen),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: Dimensions.two,
            children: <Widget>[
              Text(
                user.displayName ?? 'No name',
                style: context.neuText(20, weight: FontWeight.w700),
              ),
              Text(
                phone == null || phone.isEmpty ? 'No phone added' : phone,
                style: context
                    .neuText(13, color: context.neuMuted)
                    .copyWith(
                      fontFeatures: const <FontFeature>[
                        FontFeature.tabularFigures(),
                      ],
                    ),
              ),
            ],
          ),
        ),
        if (!stacked) ...<Widget>[
          const SizedBox(width: Dimensions.eight),
          edit,
        ],
      ],
    );
    return NeuCard(
      child: stacked
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: Dimensions.twelve,
              children: <Widget>[row, edit],
            )
          : row,
    );
  }
}

class _NeuEmergencySection extends GetView<ProfileViewModel> {
  const _NeuEmergencySection({required this.user});

  final UserDto user;

  @override
  Widget build(BuildContext context) {
    final int meds = (user.medications ?? const <String>[])
        .where((String m) => m.trim().isNotEmpty)
        .length;
    final int reminders = user.medicationReminders
        .where((MedicationReminderDto r) => r.isMedicine)
        .length;
    final String remindersText = reminders == 0
        ? 'No reminders'
        : '$reminders ${reminders == 1 ? 'reminder' : 'reminders'}';
    return NeuSettingsSection(
      title: 'Emergency info',
      rows: <Widget>[
        NeuNavRow(
          label: 'Medical card',
          sub: 'What bystanders see during an SOS',
          value: 'Preview',
          onTap: () => openMedicalCard(context),
        ),
        NeuNavRow(
          label: 'Medications',
          sub: remindersText,
          value: meds == 0 ? 'None on card' : '$meds on card',
          onTap: () => MedicationsSheet.show(
            context,
            user: user,
            onSave: controller.updateMedications,
            onOpenReminders: () async {
              await Get.toNamed<void>(AppRoutes.reminders);
              if (Get.isRegistered<ProfileViewModel>()) {
                await Get.find<ProfileViewModel>().fetchProfile();
              }
            },
          ),
        ),
        NeuNavRow(
          label: 'Seizure plan',
          sub: 'Instructions for helpers',
          value: user.callEmergencyAfterMinutes > 0
              ? 'Call after ${user.callEmergencyAfterMinutes} min'
              : null,
          onTap: () async {
            await Get.toNamed<void>(AppRoutes.safetyPlan);
            if (Get.isRegistered<ProfileViewModel>()) {
              await Get.find<ProfileViewModel>().fetchProfile();
            }
          },
        ),
      ],
    );
  }
}

/// An Obx only when there is something to observe; GetX reports an Obx
/// that reads nothing as an error.
Widget _reactiveIf(bool reactive, Widget Function() build) =>
    reactive ? Obx(build) : build();

class _NeuSafetySection extends StatelessWidget {
  const _NeuSafetySection({required this.sosOn});

  final bool sosOn;

  @override
  Widget build(BuildContext context) {
    final FinishSetupViewModel? setup = Get.isRegistered<FinishSetupViewModel>()
        ? Get.find<FinishSetupViewModel>()
        : null;
    final bool sosRow =
        Get.isRegistered<AppModeService>() && Get.isRegistered<RootViewModel>();
    return NeuSettingsSection(
      title: 'Safety',
      rows: <Widget>[
        if (sosRow) const _NeuSosOnPhoneRow(),
        _reactiveIf(
          setup != null ||
              Get.isRegistered<ContactsViewModel>() ||
              Get.isRegistered<CaregiverViewModel>(),
          () {
            final List<SafetyCheck> checks = safetyChecks(
              sosOff: !sosOn,
              notificationsOn: setup?.notificationsOn ?? false,
              locationOn: setup?.locationGranted.value ?? false,
              readyContacts: Get.isRegistered<ContactsViewModel>()
                  ? Get.find<ContactsViewModel>().contacts
                        .where((ContactDto c) => c.isPushReady)
                        .length
                  : 0,
              watchedCount: Get.isRegistered<CaregiverViewModel>()
                  ? Get.find<CaregiverViewModel>().people.length
                  : 0,
            );
            final bool allReady = checks.every((SafetyCheck c) => c.ready);
            return NeuNavRow(
              label: 'Safety setup',
              sub: sosOn
                  ? 'Permissions, Circle and watch'
                  : 'So alerts from others reach you',
              value: safetyStatusLabel(checks),
              ok: allReady,
              onTap: () => Get.toNamed<void>(AppRoutes.safetyReadiness),
            );
          },
        ),
        if (sosOn && setup != null)
          Obx(
            () => NeuNavRow(
              label: 'Watch',
              sub: setup.watchPaired.value
                  ? 'Optional'
                  : 'Optional · pair a Garmin watch',
              value: setup.watchPaired.value ? 'Paired' : 'Not paired',
              onTap: () => showWatchSheet(context, setup),
            ),
          ),
      ],
    );
  }
}

/// "SOS on this phone" as a board switch tile. Turning it off asks first in
/// a sheet that says what changes; the rest is [changeSosOnThisPhone].
class _NeuSosOnPhoneRow extends StatelessWidget {
  const _NeuSosOnPhoneRow();

  Future<void> _change(
    BuildContext context,
    RootViewModel root,
    bool on,
  ) async {
    final bool sosActive =
        Get.isRegistered<SosViewModel>() &&
        Get.find<SosViewModel>().activeSos.value != null;
    if (on || sosActive) {
      // Turning on needs no question; during an SOS it explains why not.
      await changeSosOnThisPhone(context, root, on);
      return;
    }
    final bool? off = await showNeuChoiceSheet<bool>(
      context,
      title: 'Switch to Caregiver mode?',
      bullets: const <String>[
        'SOS will be off on this phone. You cannot send your own SOS alerts.',
        'Only caregiver screens will be shown. Daily log and your medical details are hidden. '
            'Nothing is deleted.',
        'Alerts from people you look out for still reach you.',
      ],
      actions: const <NeuSheetAction<bool>>[
        NeuSheetAction<bool>('Keep SOS on', false, primary: true),
        NeuSheetAction<bool>('Switch to Caregiver mode', true, bold: true),
      ],
    );
    if (off != true || !context.mounted) return;
    await changeSosOnThisPhone(context, root, false, confirm: false);
  }

  @override
  Widget build(BuildContext context) {
    final RootViewModel root = Get.find<RootViewModel>();
    return Obx(
      () => NeuSwitchRow(
        label: 'Switch to Caregiver mode',
        sub: root.sosOnThisPhone
            ? 'Turns off your SOS and shows only caregiver screens.'
            : 'Caregiver mode is on. Turn off to restore your SOS and personal screens.',
        value: !root.sosOnThisPhone,
        loading: root.switchingMode.value,
        onChanged: (bool caregiver) => _change(context, root, !caregiver),
      ),
    );
  }
}

class _NeuAppSection extends GetView<ProfileViewModel> {
  const _NeuAppSection({required this.sosOn});

  final bool sosOn;

  @override
  Widget build(BuildContext context) {
    final CycleViewModel? cycle = Get.isRegistered<CycleViewModel>()
        ? Get.find<CycleViewModel>()
        : null;
    return NeuSettingsCard(
      title: 'App',
      children: <Widget>[
        const AppearanceSettings(),
        Obx(
          () => NeuNavRow(
            label: 'Home screen widget',
            value: controller.homeWidgetActionLabel,
            loading: controller.isAddingHomeWidget.value,
            onTap: controller.addHomeWidget,
          ),
        ),
        if (sosOn && cycle != null) ...<Widget>[
          Obx(
            () => NeuSwitchRow(
              tile: false,
              label: 'Cycle tracking',
              sub: 'Optional. Record your cycle alongside your seizures.',
              value: cycle.data.value.enabled,
              loading: cycle.loading.value || cycle.busy.value,
              onChanged: (bool on) async {
                if (on && !await confirmEnableCycleTracking(context)) return;
                await cycle.setEnabled(on);
              },
            ),
          ),
          Obx(
            () => cycle.data.value.enabled
                ? NeuNavRow(
                    label: 'Cycle entries',
                    onTap: () => Get.toNamed<void>(AppRoutes.cycle),
                  )
                : const SizedBox.shrink(),
          ),
        ],
      ],
    );
  }
}

class _NeuAccountSection extends GetView<ProfileViewModel> {
  const _NeuAccountSection({required this.user, this.signOut});

  final UserDto user;
  final Future<void> Function()? signOut;

  @override
  Widget build(BuildContext context) => NeuSettingsSection(
    title: 'Account',
    rows: <Widget>[
      Obx(
        () => NeuNavRow(
          minHeight: 56,
          label: 'Email',
          sub: user.email,
          value: controller.emailVerified ? 'Verified' : 'Verify',
          ok: controller.emailVerified,
          loading: controller.isSendingEmailVerification.value,
          onTap: () =>
              EmailSheet.show(context, profile: controller, email: user.email),
        ),
      ),
      NeuNavRow(
        minHeight: 56,
        label: 'Password',
        value: 'Change',
        onTap: () => ChangePasswordSheet.show(
          onChangePassword: controller.changePassword,
        ),
      ),
      NeuNavRow(
        minHeight: 56,
        label: 'Privacy',
        value: _consentLabel(user),
        onTap: () => PrivacyNoticeSheet.show(context),
      ),
      NeuNavRow(
        minHeight: 56,
        label: 'Help & diagnostics',
        onTap: () => Get.toNamed<void>(AppRoutes.support),
      ),
      NeuNavRow(
        minHeight: 56,
        label: 'Sign out',
        onTap: () => confirmAndSignOut(context, signOut: signOut),
      ),
    ],
  );

  static String _consentLabel(UserDto user) {
    final DateTime? at = user.privacyConsentAt;
    if (at == null) return 'Not recorded';
    if (user.privacyConsentVersion != PrivacyNotice.version) {
      return 'Update available';
    }
    return 'Agreed ${at.day}/${at.month}/${at.year}';
  }
}

/// The app version, 12px faint (board footer).
class _NeuVersion extends StatefulWidget {
  const _NeuVersion();

  @override
  State<_NeuVersion> createState() => _NeuVersionState();
}

class _NeuVersionState extends State<_NeuVersion> {
  late final Future<PackageInfo> _info = PackageInfo.fromPlatform();

  @override
  Widget build(BuildContext context) => FutureBuilder<PackageInfo>(
    future: _info,
    builder: (BuildContext context, AsyncSnapshot<PackageInfo> snapshot) =>
        Text(
          snapshot.data == null
              ? 'Seizure Alert'
              : 'Seizure Alert ${snapshot.data!.version} '
                    '(${snapshot.data!.buildNumber})',
          textAlign: TextAlign.center,
          style: context.neuText(12, color: context.neuFaint),
        ),
  );
}
