import 'package:flutter/widgets.dart';
import 'package:seizure_app/core/helpers/app_snackbar.dart';
import 'dart:async';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:geolocator/geolocator.dart';
import 'package:get/get.dart';
import 'package:seizure_app/core/dtos/alert_dto.dart';
import 'package:seizure_app/core/dtos/alert_detail_dto.dart';
import 'package:seizure_app/core/enums/generic_screen_states.dart';
import 'package:seizure_app/core/services/call_service.dart';
import 'package:seizure_app/core/services/caregiver_service.dart';
import 'package:seizure_app/core/services/firebase_messaging_service.dart';
import 'package:seizure_app/core/services/location_service.dart';
import 'package:seizure_app/core/services/map_launcher_service.dart';

class RespondingViewModel extends GetxController with WidgetsBindingObserver {
  RespondingViewModel(this._alertId, this._caregiverService);

  static const Duration _pollInterval = Duration(seconds: 30);

  static const int maxNoteLength = 2000;

  final String _alertId;
  final CaregiverService _caregiverService;

  final Rxn<AlertDetailDto> detail = Rxn<AlertDetailDto>();
  final Rx<GenericScreenStates> screenState = GenericScreenStates.initial.obs;
  final Rx<Duration> elapsed = Duration.zero.obs;
  final RxBool isSavingNote = false.obs;
  final RxSet<String> nudging = <String>{}.obs;
  final Rxn<double> distanceMeters = Rxn<double>();

  final alertGone = false.obs;
  final refreshFailed = false.obs;
  final lastConfirmedAt = Rxn<DateTime>();
  bool _foreground = true;
  bool _refreshing = false;
  bool _refreshAgain = false;
  int _loadGeneration = 0;
  Timer? _ticker;
  Timer? _poll;
  Worker? _notificationWorker;

  @override
  void onInit() {
    super.onInit();
    WidgetsBinding.instance.addObserver(this);
    if (Get.isRegistered<FirebaseMessagingService>()) {
      _notificationWorker = ever<RemoteMessage?>(
        Get.find<FirebaseMessagingService>().lastNotification,
        _handleNotification,
      );
    }
    unawaited(_load(initial: true));
  }

  @override
  void onClose() {
    WidgetsBinding.instance.removeObserver(this);
    _ticker?.cancel();
    _poll?.cancel();
    _notificationWorker?.dispose();
    super.onClose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      _foreground = false;
      _poll?.cancel();
      _poll = null;
      return;
    }
    if (state == AppLifecycleState.resumed) {
      _foreground = true;
      if (detail.value != null) refreshFailed.value = true;
      unawaited(_load());
    }
  }

  void _handleNotification(RemoteMessage? message) {
    if (message == null || message.data['alertId'] != _alertId) return;
    unawaited(_load());
  }

  Future<void> _load({bool initial = false}) async {
    if (initial) screenState.value = GenericScreenStates.loading;

    if (isClosed) return;
    if (_refreshing) {
      _refreshAgain = true;
      return;
    }
    _refreshing = true;
    try {
      final request = ++_loadGeneration;
      final result = await _caregiverService.getAlertDetail(_alertId);
      if (isClosed || request != _loadGeneration) return;
      if (!result.isSuccess || result.data == null) {
        refreshFailed.value = true;
        alertGone.value = const {
          'not-found',
          'permission-denied',
          'invalid-argument',
        }.contains(result.error);
        if (initial || alertGone.value) {
          screenState.value = GenericScreenStates.error;
        }
        return;
      }

      alertGone.value = false;
      refreshFailed.value = false;
      lastConfirmedAt.value = DateTime.now();
      detail.value = result.data;
      screenState.value = GenericScreenStates.loaded;
      unawaited(_computeDistance());

      if (!isAlertActive) {
        _ticker?.cancel();
        _ticker = null;
        _poll?.cancel();
        _poll = null;
        return;
      }

      if (_ticker == null) {
        _startTicker();
      }
      if (_foreground) _poll ??= Timer.periodic(_pollInterval, (_) => _load());
    } finally {
      _refreshing = false;
      if (_refreshAgain && !isClosed) {
        _refreshAgain = false;
        unawaited(_load());
      }
    }
  }

  void _startTicker() {
    _tick();
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
  }

  void _tick() {
    final DateTime? createdAt = detail.value?.alert.createdAt;
    if (createdAt == null) return;
    final Duration since = DateTime.now().difference(createdAt);
    elapsed.value = since.isNegative ? Duration.zero : since;
  }

  Future<void> reload() => _load();

  String get elapsedClock {
    final Duration since = elapsed.value;
    final String mm = since.inMinutes.remainder(60).toString().padLeft(2, '0');
    final String ss = since.inSeconds.remainder(60).toString().padLeft(2, '0');
    if (since.inHours > 0) return '${since.inHours}:$mm:$ss';
    return '$mm:$ss';
  }

  bool get isAlertActive => detail.value?.alert.status == AlertStatus.sent;

  String get alertStatusLabel => refreshFailed.value
      ? 'STATUS NOT CONFIRMED'
      : switch (detail.value?.alert.status) {
          AlertStatus.cancelled => 'CANCELLED',
          AlertStatus.resolved => 'RESOLVED',
          _ => 'ACTIVE $elapsedClock',
        };

  String get ownerName => detail.value?.ownerProfile.displayName ?? '';

  String get subtitle {
    final AlertDetailDto? current = detail.value;
    if (current == null) return '';

    final DateTime? respondedAt = current.callerResponse?.respondedAt;
    final int notified = current.notifiedCount;
    final String people = notified == 1
        ? '1 caregiver notified'
        : '$notified caregivers notified';

    if (respondedAt == null) return people;
    final String hhmm =
        '${respondedAt.hour.toString().padLeft(2, '0')}:${respondedAt.minute.toString().padLeft(2, '0')}';
    return 'You responded at $hhmm · $people';
  }

  List<AlertResponderDto> get roster {
    final AlertDetailDto? current = detail.value;
    if (current == null) return const <AlertResponderDto>[];
    return <AlertResponderDto>[
      if (current.callerResponse != null) current.callerResponse!,
      ...current.otherResponders,
    ];
  }

  String statusFor(AlertResponderDto responder) {
    if (responder.responding) {
      return responder.isCaller ? 'On my way' : 'On their way';
    }
    if (responder.seen) {
      final DateTime? seenAt = responder.seenAt;
      if (seenAt == null) return 'Seen the alert';
      return 'Seen at ${seenAt.hour.toString().padLeft(2, '0')}:${seenAt.minute.toString().padLeft(2, '0')}';
    }
    return 'Notified, no response yet';
  }

  bool canNudge(AlertResponderDto responder) =>
      isAlertActive &&
      !responder.isCaller &&
      !responder.responding &&
      responder.responderId != null;

  List<String> get carePlanSteps =>
      detail.value?.ownerProfile.carePlanSteps ?? const <String>[];

  Future<void> callOwner() =>
      CallService.call(detail.value?.ownerProfile.phone);

  Future<void> callEmergency() => CallService.callEmergency();

  bool get hasLocation =>
      detail.value?.alert.latitude != null &&
      detail.value?.alert.longitude != null;

  String? distanceLabel() {
    final double? meters = distanceMeters.value;
    if (meters == null) return null;
    if (meters < 1000) return '${meters.round()} m from you';
    return '${(meters / 1000).toStringAsFixed(1)} km from you';
  }

  Future<void> _computeDistance() async {
    final AlertDto? alert = detail.value?.alert;
    final double? lat = alert?.latitude;
    final double? lng = alert?.longitude;
    if (lat == null || lng == null) return;

    final Position? position = await LocationService.instance()
        .getCurrentPosition();
    if (isClosed || position == null || detail.value?.alert.id != alert?.id) {
      return;
    }
    distanceMeters.value = Geolocator.distanceBetween(
      position.latitude,
      position.longitude,
      lat,
      lng,
    );
  }

  Future<void> openDirections() async {
    final AlertDto? alert = detail.value?.alert;
    if (alert?.latitude == null || alert?.longitude == null) return;
    await MapLauncherService.openDirections(
      latitude: alert!.latitude!,
      longitude: alert.longitude!,
      label: detail.value?.ownerProfile.displayName,
    );
  }

  Future<void> nudge(AlertResponderDto responder) async {
    final String? targetId = responder.responderId;
    if (targetId == null || nudging.contains(targetId)) return;

    nudging.add(targetId);
    final result = await _caregiverService.nudgeResponder(
      alertId: _alertId,
      targetResponderId: targetId,
    );
    if (isClosed) return;
    nudging.remove(targetId);

    if (!result.isSuccess) {
      _notify(
        'Could not nudge',
        'Try phoning ${responder.contactName} instead.',
      );
      return;
    }
    if (result.data == false) {
      _notify(
        'Nudge not delivered',
        '${responder.contactName} has no device registered for alerts. Phone them.',
      );
      return;
    }
    _notify(
      'Nudge sent',
      '${responder.contactName} has been asked to respond.',
    );
  }

  Future<bool> saveNote(String note) async {
    final AlertDetailDto? current = detail.value;
    final String trimmed = note.trim();
    if (current == null || trimmed.isEmpty || isSavingNote.value) return false;

    if (trimmed.length > maxNoteLength) {
      _notify('Too long', 'Keep your note under $maxNoteLength characters.');
      return false;
    }

    isSavingNote.value = true;
    final result = await _caregiverService.submitAlertResponse(
      alertId: current.alert.id,
      note: trimmed,
    );
    if (isClosed) return false;
    isSavingNote.value = false;

    if (!result.isSuccess) {
      _notify('Could not save', 'Your note was not recorded. Try again.');
      return false;
    }
    _notify('Saved', 'Your account of what happened was recorded.');
    unawaited(_load());
    return true;
  }

  /// No BuildContext here, so the scheme comes from `Get.theme`. A snackbar is
  /// an inverted surface in Material 3 — the same pair `snackBarTheme` uses for
  /// the framework's own snackbars, which `Get.snackbar` bypasses.
  void _notify(String title, String message) {
    showAppSnackbar(title, message, duration: const Duration(seconds: 4));
  }
}

class RespondingBinding extends Bindings {
  @override
  void dependencies() {
    final args = Get.arguments as Map?;
    final alertId =
        (args?['alertId'] as String?) ?? Get.parameters['alertId'] ?? '';
    Get.lazyPut(
      () => RespondingViewModel(alertId, CaregiverService.instance()),
    );
  }
}
