import 'package:seizure_app/features/daily_log/view_models/daily_log_view_model.dart';
import 'package:seizure_app/features/cycle/view_models/cycle_view_model.dart';
import 'package:seizure_app/features/reminders/view_models/reminders_view_model.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:seizure_app/core/enums/generic_screen_states.dart';
import 'package:seizure_app/core/routes/app_routes.dart';
import 'package:seizure_app/core/services/app_mode_service.dart';
import 'package:seizure_app/core/services/alert_drill_service.dart';
import 'package:seizure_app/core/services/caregiver_service.dart';
import 'package:seizure_app/core/services/circle_invite_service.dart';
import 'package:seizure_app/core/services/firebase_collections_service.dart';
import 'package:seizure_app/core/services/home_widget_service.dart';
import 'package:seizure_app/core/services/local_notifications_service.dart';
import 'package:seizure_app/core/widgets/offline_banner.dart';
import 'package:seizure_app/features/alert_history/view_models/alert_history_view_model.dart';
import 'package:seizure_app/features/caregiver/view_models/caregiver_view_model.dart';
import 'package:seizure_app/features/circle/circle_view.dart';
import 'package:seizure_app/features/contacts/view_models/contacts_view_model.dart';
import 'package:seizure_app/features/heads_up/view_models/heads_up_view_model.dart';
import 'package:seizure_app/features/home/home_view.dart';
import 'package:seizure_app/features/home/view_models/finish_setup_view_model.dart';
import 'package:seizure_app/features/home/view_models/home_view_model.dart';
import 'package:seizure_app/features/onboarding/view_models/onboarding_view_model.dart';
import 'package:seizure_app/features/profile/view_models/profile_view_model.dart';
import 'package:seizure_app/features/profile/views/profile_view.dart';
import 'package:seizure_app/features/root/widgets/floating_bottom_nav_widget.dart';
import 'package:seizure_app/features/seizure_log/seizure_log_view.dart';
import 'package:seizure_app/features/seizure_log/view_models/seizure_log_view_model.dart';
import 'package:seizure_app/features/sos/sos_view.dart';
import 'package:seizure_app/features/sos/view_models/sos_view_model.dart';
import 'package:seizure_app/features/splash/widgets/splash_body.dart';

class RootBinding extends Bindings {
  @override
  void dependencies() {
    RemindersBinding().dependencies();
    CycleBinding().dependencies();
    DailyLogBinding().dependencies();
    Get.lazyPut(
      () => ProfileViewModel(FirestoreService.instance()),
      fenix: true,
    );
    Get.lazyPut(() => HomeViewModel(FirestoreService.instance()), fenix: true);
    Get.lazyPut(() => FinishSetupViewModel(), fenix: true);
    Get.lazyPut(
      () => SeizureLogViewModel(FirestoreService.instance()),
      fenix: true,
    );
    Get.lazyPut(
      () => ContactsViewModel(
        FirestoreService.instance(),
        CircleInviteService.instance(),
        AlertDrillService.instance(),
      ),
      fenix: true,
    );
    Get.lazyPut(() => SosViewModel(), fenix: true);
    Get.lazyPut(() => HeadsUpViewModel(), fenix: true);

    Get.lazyPut(
      () => CaregiverViewModel(CaregiverService.instance()),
      fenix: true,
    );
    Get.lazyPut(
      () => AlertHistoryViewModel(
        FirestoreService.instance(),
        CaregiverService.instance(),
        AppModeService.instance(),
      ),
      fenix: true,
    );

    Get.lazyPut(() => RootViewModel(), fenix: true);
  }
}

/// The shell's tabs. Their indexes are fixed whether or not SOS is on, so
/// links such as "open Circle" never depend on which tabs are showing; with
/// SOS off the Daily log tab is hidden from the navigation bar.
abstract final class AppTab {
  static const int home = 0;
  static const int dailyLog = 1;
  static const int sos = 2;
  static const int circle = 3;
  static const int profile = 4;
}

class RootViewModel extends GetxController with WidgetsBindingObserver {
  /// After this long away, the app reopens on SOS whatever tab was last
  /// open. Someone reaching for SOS should not have to find it first.
  static const Duration returnToSosAfter = Duration(minutes: 2);

  @visibleForTesting
  DateTime Function() now = DateTime.now;
  DateTime? _leftAt;

  final AppModeService _appMode = AppModeService.instance();

  RxBool get caregiverMode => _appMode.caregiverMode;

  final currentIndex = AppTab.sos.obs;
  final RxBool ready = false.obs;
  final RxBool widgetSosRequested = false.obs;
  final RxBool switchingMode = false.obs;
  bool _widgetSosDialogOpen = false;
  Worker? _widgetActionWorker;
  Worker? _modeWorker;

  @override
  void onInit() {
    super.onInit();
    WidgetsBinding.instance.addObserver(this);
    // With SOS off the app opens on Home, which leads with the people this
    // user looks out for.
    if (caregiverMode.value) currentIndex.value = AppTab.home;

    // Daily log is hidden with SOS off; never leave the shell on it.
    _modeWorker = ever<bool>(caregiverMode, (bool sosOff) {
      if (sosOff &&
          (currentIndex.value == AppTab.dailyLog ||
              currentIndex.value == AppTab.sos)) {
        currentIndex.value = AppTab.home;
      }
    });

    if (Get.isRegistered<HomeWidgetService>()) {
      _widgetActionWorker = ever<HomeWidgetAction?>(
        Get.find<HomeWidgetService>().pendingAction,
        (_) => _handleWidgetAction(),
      );
      _handleWidgetAction();
    }

    Get.find<HeadsUpViewModel>();
    _checkOnboarding();
  }

  Future<void> _checkOnboarding() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      ready.value = true;
      return;
    }

    try {
      final result = await FirestoreService.instance().getUser(
        uid,
        requireCompleteProfile: true,
      );
      if (isClosed || FirebaseAuth.instance.currentUser?.uid != uid) return;
      if (result.isSuccess &&
          result.data != null &&
          Get.isRegistered<LocalNotificationsService>()) {
        try {
          await Get.find<LocalNotificationsService>()
              .replaceMedicationReminders(
                previous: [],
                current: result.data!.medicationReminders,
              );
        } catch (_) {
          debugPrint('[RootViewModel] Could not restore medication schedules');
        }
      }
      if (isClosed || FirebaseAuth.instance.currentUser?.uid != uid) return;
      if (!result.isSuccess &&
          (result.error == 'User not found' ||
              result.error == 'Profile incomplete')) {
        Get.offAllNamed(
          AppRoutes.onboarding,
          arguments: <String, OnboardingMode>{
            'mode': OnboardingMode.completeProfile,
          },
        );
        return;
      }

      if (!result.isSuccess) {
        debugPrint('[RootViewModel] Could not check profile: ${result.error}');
      }
    } catch (error) {
      debugPrint('[RootViewModel] Could not check profile: $error');
    }

    if (!isClosed && FirebaseAuth.instance.currentUser?.uid == uid) {
      ready.value = true;
      if (Get.isRegistered<LocalNotificationsService>()) {
        final notifications = Get.find<LocalNotificationsService>();
        if (notifications.reminderLaunchRequested) {
          notifications.reminderLaunchRequested = false;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!isClosed && FirebaseAuth.instance.currentUser?.uid == uid) {
              Get.toNamed(AppRoutes.reminders);
            }
          });
        }
      }
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      _leftAt ??= now();
    } else if (state == AppLifecycleState.resumed) {
      final DateTime? left = _leftAt;
      _leftAt = null;
      if (left != null &&
          sosOnThisPhone &&
          now().difference(left) >= returnToSosAfter) {
        currentIndex.value = AppTab.sos;
      }
    }
  }

  void changePage(int index) {
    if (!sosOnThisPhone && (index == AppTab.dailyLog || index == AppTab.sos)) {
      index = AppTab.home;
    }
    currentIndex.value = index;
  }

  /// "SOS on this phone". Off is the stored caregiver mode: the SOS tab shows
  /// SOS as off, and Daily log and the own-health parts of Profile are
  /// hidden. Alerts from people this user looks out for still arrive.
  bool get sosOnThisPhone => !caregiverMode.value;

  Future<void> setSosOnThisPhone(bool on) async {
    if (sosOnThisPhone == on) return;
    await toggleMode();
  }

  Future<void> toggleMode() async {
    if (switchingMode.value) return;

    switchingMode.value = true;
    final bool enableCaregiverMode = !caregiverMode.value;
    if (Get.isRegistered<CaregiverService>()) {
      CaregiverService.instance().invalidateWatchList();
    }

    try {
      await _appMode.setCaregiverMode(enableCaregiverMode);
      if (enableCaregiverMode &&
          (currentIndex.value == AppTab.sos ||
              currentIndex.value == AppTab.dailyLog)) {
        currentIndex.value = AppTab.home;
      }
      if (isClosed) return;
      if (enableCaregiverMode && Get.isRegistered<CaregiverViewModel>()) {
        final CaregiverViewModel caregiverController =
            Get.find<CaregiverViewModel>();
        if (caregiverController.screenState.value !=
            GenericScreenStates.loading) {
          await caregiverController.loadPeopleIWatch(forceRefresh: true);
        }
      }
    } finally {
      if (!isClosed) switchingMode.value = false;
    }
  }

  bool consumeWidgetSosRequest() {
    if (!widgetSosRequested.value) return false;
    widgetSosRequested.value = false;
    return true;
  }

  void completeWidgetSosRequest() {
    _widgetSosDialogOpen = false;
  }

  void discardWidgetSosRequest() {
    widgetSosRequested.value = false;
    _widgetSosDialogOpen = false;
  }

  void _handleWidgetAction() {
    final service = Get.find<HomeWidgetService>();
    final action = service.takePendingAction();
    if (action == null) return;

    if (caregiverMode.value) {
      // SOS is off on this phone: never start one from the widget. Show the
      // SOS tab, which says so and turns it back on in one tap.
      if (action != HomeWidgetAction.openApp) currentIndex.value = AppTab.home;
      return;
    }

    switch (action) {
      case HomeWidgetAction.sos:
        currentIndex.value = AppTab.sos;
        if (_widgetSosDialogOpen || widgetSosRequested.value) return;
        _widgetSosDialogOpen = true;
        widgetSosRequested.value = true;
        return;
      case HomeWidgetAction.alert:
        currentIndex.value = AppTab.sos;
        return;
      case HomeWidgetAction.setup:
        currentIndex.value = AppTab.circle;
        return;
      case HomeWidgetAction.openApp:
        return;
    }
  }

  @override
  void onClose() {
    WidgetsBinding.instance.removeObserver(this);
    _widgetActionWorker?.dispose();
    _modeWorker?.dispose();
    super.onClose();
  }
}

class RootView extends GetView<RootViewModel> {
  const RootView({super.key});

  @override
  Widget build(BuildContext context) => Obx(() {
    if (!controller.ready.value) {
      return const Scaffold(backgroundColor: Colors.black, body: SplashBody());
    }
    return _buildShell();
  });

  /// One shell for everyone. The tabs keep fixed indexes ([AppTab]); with
  /// SOS off the Daily log slot is empty and hidden from the navigation bar.
  /// Headers hold the screen title only: sign out is in Profile and alert
  /// history on the SOS tab.
  Widget _buildShell() => Scaffold(
    body: SafeArea(
      bottom: false,
      child: Column(
        children: [
          const OfflineBanner(),
          Expanded(
            child: Obx(() {
              final bool sosOn = controller.sosOnThisPhone;
              return IndexedStack(
                index: controller.currentIndex.value,
                children: [
                  HomeView(
                    onOpenContacts: () => controller.changePage(AppTab.circle),
                  ),
                  sosOn ? const SeizureLogView() : const SizedBox.shrink(),
                  sosOn ? _sosTab() : const SizedBox.shrink(),
                  const CircleView(),
                  const ProfileView(),
                ],
              );
            }),
          ),
        ],
      ),
    ),
    bottomNavigationBar: FloatingBottomNavWidget(controller: controller),
  );

  /// The SOS tab. IndexedStack keeps it built on other tabs; muting its
  /// tickers stops the dot ring's shimmer from drawing frames off screen.
  Widget _sosTab() => TickerMode(
    enabled: controller.currentIndex.value == AppTab.sos,
    child: SosView(viewModel: controller),
  );
}
