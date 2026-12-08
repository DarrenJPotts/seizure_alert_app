import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:get/get.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:seizure_app/core/dtos/contact_dto.dart';
import 'package:seizure_app/core/dtos/result_dto.dart';
import 'package:seizure_app/core/dtos/wearable_device_dto.dart';
import 'package:seizure_app/core/services/firebase_collections_service.dart';
import 'package:seizure_app/core/services/firebase_messaging_service.dart';
import 'package:seizure_app/core/services/network_status_service.dart';
import 'package:seizure_app/core/services/wearable_service.dart';
import 'package:seizure_app/core/services/app_mode_service.dart';
import 'package:seizure_app/features/caregiver/view_models/caregiver_view_model.dart';
import 'package:seizure_app/features/home/view_models/finish_setup_view_model.dart';

class SafetyReadinessViewModel extends GetxController {
  SafetyReadinessViewModel(
    this._firestore,
    this._messaging,
    this._network,
    this._wearables,
  );

  final FirestoreService _firestore;
  final FirebaseMessagingService? _messaging;
  final NetworkStatusService _network;
  final WearableService _wearables;

  final RxList<ContactDto> contacts = <ContactDto>[].obs;
  final RxList<WearableDeviceDto> devices = <WearableDeviceDto>[].obs;
  final RxBool locationReady = false.obs;
  final RxBool loading = true.obs;
  final RxBool creatingPairingCode = false.obs;
  final RxnString removingDeviceId = RxnString();
  final RxnString error = RxnString();

  StreamSubscription<List<ContactDto>>? _contactsSubscription;
  bool _checking = false;
  bool _contactsLoaded = false;
  bool _contactsFailed = false;
  StreamSubscription<List<WearableDeviceDto>>? _wearablesSubscription;

  String get _uid => FirebaseAuth.instance.currentUser?.uid ?? '';
  RxBool get networkAvailable => _network.hasNetwork;
  bool get notificationsReady =>
      _messaging?.notificationsAuthorized == true &&
      _messaging?.fcmRegistrationReady.value == true;
  int get readyCaregiverCount =>
      contacts.where((ContactDto contact) => contact.isPushReady).length;
  int get testedCaregiverCount => contacts
      .where(
        (ContactDto contact) =>
            contact.isPushReady &&
            contact.lastTestStatus == ContactAlertTestStatus.sent,
      )
      .length;
  DateTime? get lastCaregiverTest {
    final List<DateTime> dates =
        contacts
            .map((ContactDto contact) => contact.lastTestedAt)
            .whereType<DateTime>()
            .toList()
          ..sort((DateTime a, DateTime b) => b.compareTo(a));
    return dates.isEmpty ? null : dates.first;
  }

  @override
  void onInit() {
    super.onInit();
    _watchContacts();
    refreshReadiness();
    _wearablesSubscription = _wearables.watchDevices().listen(
      devices.assignAll,
      onError: (_) {},
    );
  }

  /// A listener that errors is closed for good, so a refresh starts a new
  /// one. Without this, a refresh after an error showed "0 ready" as if the
  /// person had no caregivers.
  void _watchContacts() {
    _contactsSubscription?.cancel();
    _contactsFailed = false;
    _contactsSubscription = _firestore
        .watchContacts(_uid)
        .listen(
          (List<ContactDto> value) {
            contacts.assignAll(value);
            _contactsLoaded = true;
            _updateLoading();
          },
          onError: (_) {
            _contactsFailed = true;
            error.value = 'Safety readiness could not be checked.';
            _updateLoading();
          },
        );
  }

  /// Loading lasts until the device checks and the first contacts snapshot
  /// are both in, so the not-ready state no longer flashes on open.
  void _updateLoading() {
    if (isClosed) return;
    loading.value =
        _checking ||
        (error.value == null && !_contactsLoaded && !_contactsFailed);
  }

  Future<void> refreshReadiness() async {
    if (_contactsFailed) _watchContacts();
    _checking = true;
    _updateLoading();
    error.value = null;
    try {
      await _messaging?.refreshReadiness();
      if (isClosed) return;
      final granted = await Permission.locationWhenInUse.isGranted;
      if (isClosed) return;
      locationReady.value = granted;
    } catch (_) {
      if (!isClosed) {
        error.value = 'Readiness could not be refreshed. Try again.';
      }
    } finally {
      _checking = false;
      _updateLoading();
    }
  }

  /// SOS is off on this phone: the screen shows only what receiving alerts
  /// needs.
  bool get sosOff =>
      Get.isRegistered<AppModeService>() &&
      Get.find<AppModeService>().caregiverMode.value;

  /// How many people this user looks out for, when known.
  int get watchedCount => Get.isRegistered<CaregiverViewModel>()
      ? Get.find<CaregiverViewModel>().people.length
      : 0;

  /// Phone permissions live here only (Profile's App section no longer has
  /// them). Each opens the system prompt, or settings once it was answered.
  Future<void> requestNotifications() async {
    if (Get.isRegistered<FinishSetupViewModel>()) {
      await Get.find<FinishSetupViewModel>().requestNotifications();
    } else {
      await _messaging?.enableNotifications();
    }
    if (!isClosed) await refreshReadiness();
  }

  Future<void> requestLocation() async {
    if (Get.isRegistered<FinishSetupViewModel>()) {
      await Get.find<FinishSetupViewModel>().requestLocation();
    } else {
      await Permission.locationWhenInUse.request();
    }
    if (!isClosed) await refreshReadiness();
  }

  Future<ResultDto<WearablePairingCode>> createPairingCode() async {
    if (creatingPairingCode.value) {
      return ResultDto.failure('A pairing code is already being created.');
    }
    creatingPairingCode.value = true;
    try {
      return await _wearables.createPairingCode();
    } finally {
      if (!isClosed) creatingPairingCode.value = false;
    }
  }

  Future<String?> removeDevice(String deviceId) async {
    if (removingDeviceId.value != null) return null;
    removingDeviceId.value = deviceId;
    try {
      final result = await _wearables.removeDevice(deviceId);
      return result.isSuccess ? null : result.error;
    } finally {
      if (!isClosed) removingDeviceId.value = null;
    }
  }

  @override
  void onClose() {
    _contactsSubscription?.cancel();
    _wearablesSubscription?.cancel();
    super.onClose();
  }
}

class SafetyReadinessBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut(
      () => SafetyReadinessViewModel(
        FirestoreService.instance(),
        Get.isRegistered<FirebaseMessagingService>()
            ? Get.find<FirebaseMessagingService>()
            : null,
        Get.find<NetworkStatusService>(),
        WearableService.instance(),
      ),
    );
  }
}
