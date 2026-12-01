import 'dart:async';

import 'package:app_settings/app_settings.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import 'package:seizure_app/core/services/home_widget_service.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:seizure_app/core/dtos/user_dto.dart';
import 'package:seizure_app/core/dtos/wearable_device_dto.dart';
import 'package:seizure_app/core/dtos/watched_person_dto.dart';
import 'package:seizure_app/core/services/app_mode_service.dart';
import 'package:seizure_app/core/services/firebase_messaging_service.dart';
import 'package:seizure_app/core/services/location_service.dart';
import 'package:seizure_app/core/services/wearable_service.dart';
import 'package:seizure_app/features/caregiver/view_models/caregiver_view_model.dart';
import 'package:seizure_app/features/contacts/view_models/contacts_view_model.dart';
import 'package:seizure_app/features/home/models/setup_item.dart';
import 'package:seizure_app/features/home/view_models/home_view_model.dart';

/// Home's Finish setup checklist: what is done, read live from the services
/// that own each part, and the permission prompts it opens.
///
/// Setup that used to block onboarding (an emergency contact, location and
/// notifications) lives here instead, alongside pairing a watch and the
/// medical card. Nothing here is required to use the app.
class FinishSetupViewModel extends GetxController with WidgetsBindingObserver {
  final RxBool locationGranted = false.obs;
  final RxBool watchPaired = false.obs;
  final RxBool requestingPermission = false.obs;
  final RxBool homeWidgetAdded = false.obs;

  Future<void> refreshHomeWidget() async {
    if (!Get.isRegistered<HomeWidgetService>()) return;
    final bool added = await Get.find<HomeWidgetService>()
        .hasInstalledWidget();
    if (!isClosed) homeWidgetAdded.value = added;
  }

  StreamSubscription<List<WearableDeviceDto>>? _devices;

  @override
  void onInit() {
    super.onInit();
    WidgetsBinding.instance.addObserver(this);
    unawaited(refreshLocation());
    unawaited(refreshHomeWidget());
    try {
      _devices = WearableService.instance().watchDevices().listen(
        (List<WearableDeviceDto> devices) =>
            watchPaired.value = devices.isNotEmpty,
        onError: (Object _) {},
      );
    } catch (error) {
      debugPrint('[FinishSetupVM] Could not watch wearables: $error');
    }
  }

  @override
  void onClose() {
    WidgetsBinding.instance.removeObserver(this);
    _devices?.cancel();
    super.onClose();
  }

  /// Permissions can change in system settings while the app is away.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(refreshLocation());
      unawaited(refreshHomeWidget());
    }
  }

  // ---------------------------------------------------------------- inputs

  bool get sosOff =>
      Get.isRegistered<AppModeService>() &&
      Get.find<AppModeService>().caregiverMode.value;

  FirebaseMessagingService? get _messaging =>
      Get.isRegistered<FirebaseMessagingService>()
      ? Get.find<FirebaseMessagingService>()
      : null;

  bool get notificationsOn => _messaging?.notificationsAuthorized ?? false;

  bool get medicalCardFilled {
    if (!Get.isRegistered<HomeViewModel>()) return false;
    final UserDto? user = Get.find<HomeViewModel>().user.value;
    if (user == null) return false;
    bool has(String? value) => value != null && value.trim().isNotEmpty;
    return has(user.bloodType) ||
        has(user.seizureType) ||
        has(user.emergencyNote) ||
        (user.medications?.any(has) ?? false);
  }

  /// Read inside an Obx, so the card rebuilds when any input changes.
  SetupInputs get inputs {
    final bool off = sosOff;
    return SetupInputs(
      sosOff: off,
      contacts: !off && Get.isRegistered<ContactsViewModel>()
          ? Get.find<ContactsViewModel>().contacts.toList()
          : const [],
      watchedNames: off && Get.isRegistered<CaregiverViewModel>()
          ? Get.find<CaregiverViewModel>().people
                .map((WatchedPersonDto p) => p.ownerName)
                .toList()
          : const <String>[],
      notificationsOn: notificationsOn,
      locationOn: locationGranted.value,
      watchPaired: watchPaired.value,
      homeWidgetAdded: homeWidgetAdded.value,
      medicalCardFilled: !off && medicalCardFilled,
    );
  }

  List<SetupItem> get items => buildSetupItems(inputs);

  // --------------------------------------------------------------- actions

  Future<void> refreshLocation() async {
    if (kIsWeb) return;
    try {
      final bool granted = await LocationService.instance().hasPermission();
      if (!isClosed) locationGranted.value = granted;
    } catch (error) {
      debugPrint('[FinishSetupVM] Could not check location: $error');
    }
  }

  /// Opens the system prompt, or the app's settings if it was blocked.
  Future<void> requestLocation() async {
    if (kIsWeb || requestingPermission.value) return;
    requestingPermission.value = true;
    try {
      if (await Permission.locationWhenInUse.isPermanentlyDenied) {
        await AppSettings.openAppSettings(type: AppSettingsType.location);
      } else {
        await LocationService.instance().requestPermission();
      }
    } catch (error) {
      debugPrint('[FinishSetupVM] Location request failed: $error');
    } finally {
      await refreshLocation();
      if (!isClosed) requestingPermission.value = false;
    }
  }

  /// Opens the system prompt, or notification settings once it has been
  /// answered.
  Future<void> requestNotifications() async {
    if (kIsWeb || requestingPermission.value) return;
    requestingPermission.value = true;
    try {
      final FirebaseMessagingService? messaging = _messaging;
      if (messaging != null) {
        await messaging.refreshReadiness();
        if (messaging.notificationAuthorization.value ==
            AuthorizationStatus.notDetermined) {
          await messaging.enableNotifications();
        } else if (!messaging.notificationsAuthorized) {
          await messaging.openNotificationSettings();
        }
        return;
      }
      final PermissionStatus status = await Permission.notification.request();
      if (status.isPermanentlyDenied) {
        await AppSettings.openAppSettings(type: AppSettingsType.notification);
      }
    } catch (error) {
      debugPrint('[FinishSetupVM] Notification request failed: $error');
    } finally {
      if (!isClosed) requestingPermission.value = false;
    }
  }
}
