import 'package:seizure_app/core/widgets/app_loader.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:seizure_app/core/constants/dimensions.dart';
import 'package:seizure_app/core/constants/privacy_notice.dart';
import 'package:seizure_app/core/dtos/contact_dto.dart';
import 'package:seizure_app/core/dtos/medication_reminder_dto.dart';
import 'package:seizure_app/core/dtos/user_dto.dart';
import 'package:seizure_app/core/enums/generic_screen_states.dart';
import 'package:seizure_app/core/routes/app_routes.dart';
import 'package:seizure_app/core/services/app_mode_service.dart';
import 'package:seizure_app/core/themes/app_palette.dart';
import 'package:seizure_app/core/widgets/app_version_footer.dart';
import 'package:seizure_app/core/widgets/appearance_settings.dart';
import 'package:seizure_app/core/widgets/privacy_notice_sheet.dart';
import 'package:seizure_app/core/widgets/settings/settings_group.dart';
import 'package:seizure_app/core/widgets/settings/settings_screen_header.dart';
import 'package:seizure_app/features/caregiver/view_models/caregiver_view_model.dart';
import 'package:seizure_app/features/circle/models/circle_status.dart';
import 'package:seizure_app/features/contacts/view_models/contacts_view_model.dart';
import 'package:seizure_app/features/cycle/cycle_view.dart';
import 'package:seizure_app/features/cycle/view_models/cycle_view_model.dart';
import 'package:seizure_app/features/home/view_models/finish_setup_view_model.dart';
import 'package:seizure_app/features/home/widgets/finish_setup_sheets.dart';
import 'package:seizure_app/features/profile/view_models/profile_view_model.dart';
import 'package:seizure_app/features/safety_readiness/models/safety_summary.dart';
import 'package:seizure_app/features/sos/widgets/sos_on_phone_setting.dart';

import 'neu_profile_view.dart';
import 'widgets/change_password_sheet.dart';
import 'widgets/delete_account_sheet.dart';
import 'widgets/edit_profile_bottom_sheet.dart';
import 'widgets/email_sheet.dart';
import 'widgets/medications_sheet.dart';
import 'widgets/sign_out.dart';

/// Profile, as one screen: who you are, Emergency info, Safety, App and
/// Account. Every task is a row or a sheet; nothing is a level deeper than
/// the screen it was asked from.
///
/// With SOS off on this phone the own-health parts (medical card,
/// medications, seizure plan, watch and cycle tracking) are hidden. Nothing
/// is deleted; they come back with SOS.
class ProfileView extends GetView<ProfileViewModel> {
  const ProfileView({super.key, this.signOut});

  /// Replaced in tests; signs out of Firebase by default.
  final Future<void> Function()? signOut;

  static bool get _sosOn => !Get.isRegistered<AppModeService>()
      ? true
      : !Get.find<AppModeService>().caregiverMode.value;

  @override
  Widget build(BuildContext context) => Obx(() {
    final GenericScreenStates state = controller.screenState.value;
    final bool neu = context.design.neumorphic;

    if (state == GenericScreenStates.loading ||
        state == GenericScreenStates.initial) {
      if (neu) return const NeuProfileState();
      return Center(child: AppLoader());
    }

    if (state == GenericScreenStates.error || controller.user.value == null) {
      if (neu) {
        return NeuProfileState(
          message: controller.errorMessage.value ?? 'Something went wrong',
          onRetry: controller.fetchProfile,
        );
      }
      return SettingsScreenPlaceholder(
        icon: Icons.error_outline,
        message: controller.errorMessage.value ?? 'Something went wrong',
        action: TextButton(
          onPressed: controller.fetchProfile,
          style: TextButton.styleFrom(foregroundColor: context.ink),
          child: const Text('Try again'),
        ),
      );
    }

    final UserDto user = controller.user.value!;
    final bool sosOn = _sosOn;
    if (neu) {
      return NeuProfileContent(user: user, sosOn: sosOn, signOut: signOut);
    }
    final double gap = Dimensions.twentySix;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        const SettingsScreenHeader(title: 'Profile'),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              Dimensions.twenty,
              Dimensions.twentyTwo,
              Dimensions.twenty,
              Dimensions.twentyFour,
            ),
            children: <Widget>[
              _IdentityRow(user: user),
              SizedBox(height: gap),
              if (sosOn) ...<Widget>[
                _EmergencySection(user: user),
                SizedBox(height: gap),
              ],
              _SafetySection(sosOn: sosOn),
              SizedBox(height: gap),
              _AppSection(sosOn: sosOn),
              SizedBox(height: gap),
              _AccountSection(user: user, signOut: signOut),
              const SizedBox(height: Dimensions.sixteen),
              Center(
                child: TextButton(
                  style: TextButton.styleFrom(
                    foregroundColor: context.secondaryInk,
                    minimumSize: const Size(0, Dimensions.fortyEight),
                  ),
                  onPressed: () => DeleteAccountSheet.show(
                    onDelete: controller.deleteAccount,
                  ),
                  child: const Text('Delete account'),
                ),
              ),
              const SizedBox(height: Dimensions.eight),
              const AppVersionFooter(),
            ],
          ),
        ),
      ],
    );
  });
}

class _IdentityRow extends GetView<ProfileViewModel> {
  const _IdentityRow({required this.user});

  final UserDto user;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    final String? phone = user.phone?.trim();
    return Container(
      padding: const EdgeInsets.all(Dimensions.eighteen),
      decoration: BoxDecoration(
        color: context.cardSurface,
        border: context.designBorder,
        boxShadow: context.designShadows,
        borderRadius: BorderRadius.circular(context.design.featureRadius),
      ),
      child: Row(
        children: <Widget>[
          ExcludeSemantics(
            child: Container(
              width: 56,
              height: 56,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: context.ink,
              ),
              child: Text(
                initialsOf(user.displayName),
                textScaler: TextScaler.noScaling,
                style: text.titleLarge?.copyWith(
                  color: context.paper,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          const SizedBox(width: Dimensions.fourteen),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  user.displayName ?? 'No name',
                  style: text.titleLarge?.copyWith(
                    fontWeight: FontWeight.w600,
                    letterSpacing: -0.2,
                  ),
                ),
                const SizedBox(height: Dimensions.two),
                Text(
                  phone == null || phone.isEmpty ? 'No phone added' : phone,
                  style: text.bodyMedium?.copyWith(color: context.secondaryInk),
                ),
              ],
            ),
          ),
          const SizedBox(width: Dimensions.eight),
          Semantics(
            label: 'Edit name and phone',
            button: true,
            excludeSemantics: true,
            onTap: () => _edit(),
            child: OutlinedButton(
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(64, Dimensions.fortyEight),
                shape: const StadiumBorder(),
              ),
              onPressed: _edit,
              child: const Text('Edit'),
            ),
          ),
        ],
      ),
    );
  }

  void _edit() => EditProfileBottomSheet.show(
    user: controller.user.value,
    onSave: controller.updateProfile,
  );
}

class _EmergencySection extends GetView<ProfileViewModel> {
  const _EmergencySection({required this.user});

  final UserDto user;

  @override
  Widget build(BuildContext context) {
    final int meds = (user.medications ?? const <String>[])
        .where((String m) => m.trim().isNotEmpty)
        .length;
    final int reminders = user.medicationReminders
        .where((MedicationReminderDto r) => r.isMedicine)
        .length;
    final String medsValue = <String>[
      meds == 0 ? 'None on card' : '$meds on card',
      if (reminders > 0)
        '$reminders ${reminders == 1 ? 'reminder' : 'reminders'}',
    ].join(' · ');
    return SettingsSection(
      label: 'Emergency info',
      children: <Widget>[
        SettingsNavRow(
          icon: Icons.badge_outlined,
          title: 'Medical card',
          trailingText: 'Preview',
          onTap: () => openMedicalCard(context),
        ),
        SettingsNavRow(
          icon: Icons.medication_outlined,
          title: 'Medications',
          trailingText: medsValue,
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
        SettingsNavRow(
          icon: Icons.health_and_safety_outlined,
          title: 'Seizure plan',
          trailingText: user.callEmergencyAfterMinutes > 0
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

class _SafetySection extends StatelessWidget {
  const _SafetySection({required this.sosOn});

  final bool sosOn;

  @override
  Widget build(BuildContext context) {
    final FinishSetupViewModel? setup = Get.isRegistered<FinishSetupViewModel>()
        ? Get.find<FinishSetupViewModel>()
        : null;
    return SettingsSection(
      label: 'Safety',
      children: <Widget>[
        const SosOnPhoneSettingRow(),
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
            return SettingsNavRow(
              icon: Icons.verified_user_outlined,
              title: 'Safety setup',
              trailingText: safetyStatusLabel(checks),
              onTap: () => Get.toNamed<void>(AppRoutes.safetyReadiness),
            );
          },
        ),
        if (sosOn && setup != null)
          Obx(
            () => SettingsNavRow(
              icon: Icons.watch_outlined,
              title: 'Watch',
              trailingText: setup.watchPaired.value ? 'Paired' : 'Not paired',
              onTap: () => showWatchSheet(context, setup),
            ),
          ),
      ],
    );
  }
}

class _AppSection extends GetView<ProfileViewModel> {
  const _AppSection({required this.sosOn});

  final bool sosOn;

  @override
  Widget build(BuildContext context) {
    final CycleViewModel? cycle = Get.isRegistered<CycleViewModel>()
        ? Get.find<CycleViewModel>()
        : null;
    return SettingsSection(
      label: 'App',
      children: <Widget>[
        const AppearanceSettings(),
        Obx(
          () => SettingsNavRow(
            icon: Icons.widgets_outlined,
            title: 'Home screen widget',
            trailingText: controller.homeWidgetActionLabel,
            loading: controller.isAddingHomeWidget.value,
            onTap: controller.addHomeWidget,
          ),
        ),
        if (sosOn && cycle != null) ...<Widget>[
          Obx(
            () => SettingsSwitchRow(
              icon: Icons.event_repeat_outlined,
              title: 'Cycle tracking',
              subtitle: 'Optional. Record your cycle alongside your seizures.',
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
                ? SettingsNavRow(
                    icon: Icons.calendar_month_outlined,
                    title: 'Cycle entries',
                    onTap: () => Get.toNamed<void>(AppRoutes.cycle),
                  )
                : const SizedBox.shrink(),
          ),
        ],
      ],
    );
  }
}

class _AccountSection extends GetView<ProfileViewModel> {
  const _AccountSection({required this.user, this.signOut});

  final UserDto user;
  final Future<void> Function()? signOut;

  @override
  Widget build(BuildContext context) => SettingsSection(
    label: 'Account',
    children: <Widget>[
      Obx(
        () => SettingsValueRow(
          icon: controller.emailVerified
              ? Icons.verified_outlined
              : Icons.mark_email_unread_outlined,
          label: 'Email',
          value: controller.emailVerified
              ? user.email
              : 'Verify · ${user.email}',
          loading: controller.isSendingEmailVerification.value,
          onTap: () =>
              EmailSheet.show(context, profile: controller, email: user.email),
        ),
      ),
      SettingsNavRow(
        icon: Icons.key_outlined,
        title: 'Password',
        trailingText: 'Change',
        onTap: () => ChangePasswordSheet.show(
          onChangePassword: controller.changePassword,
        ),
      ),
      SettingsNavRow(
        icon: Icons.lock_outline,
        title: 'Privacy',
        trailingText: _consentLabel(user),
        onTap: () => PrivacyNoticeSheet.show(context),
      ),
      SettingsNavRow(
        icon: Icons.help_outline,
        title: 'Help & diagnostics',
        onTap: () => Get.toNamed<void>(AppRoutes.support),
      ),
      SettingsNavRow(
        icon: Icons.logout,
        title: 'Sign out',
        onTap: () {
          HapticFeedback.selectionClick();
          confirmAndSignOut(context, signOut: signOut);
        },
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
