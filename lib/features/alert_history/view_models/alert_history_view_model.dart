import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:get/get.dart';
import 'package:seizure_app/core/dtos/alert_dto.dart';
import 'package:seizure_app/core/enums/generic_screen_states.dart';
import 'package:seizure_app/core/services/app_mode_service.dart';
import 'package:seizure_app/core/services/caregiver_service.dart';
import 'package:seizure_app/core/services/firebase_collections_service.dart';

/// One row of the alert history: an alert this user sent, or one received
/// from someone they look out for.
class AlertHistoryEntry {
  const AlertHistoryEntry(this.alert, {required this.received});

  final AlertDto alert;
  final bool received;
}

/// Sent and received alerts in one list, newest first. Sent alerts stream
/// from this user's alerts; received ones come from the caregiver history
/// call. Either source failing leaves the other visible.
class AlertHistoryViewModel extends GetxController {
  AlertHistoryViewModel(
    this._db,
    this._caregiverService,
    // Kept for the bindings' signature; the list no longer depends on it.
    AppModeService? appMode, {
    String? Function()? currentUid,
  }) : _currentUid = currentUid;

  final FirestoreService _db;
  final CaregiverService _caregiverService;
  final String? Function()? _currentUid;

  final RxList<AlertHistoryEntry> entries = <AlertHistoryEntry>[].obs;
  final Rx<GenericScreenStates> screenState = GenericScreenStates.initial.obs;

  /// True when one of the two sources could not be loaded, so the list may
  /// be incomplete.
  final RxBool partial = false.obs;

  final List<AlertDto> _sent = <AlertDto>[];
  final List<AlertDto> _received = <AlertDto>[];
  bool _sentLoaded = false;
  bool _receivedLoaded = false;
  bool _sentFailed = false;
  bool _receivedFailed = false;

  StreamSubscription<List<AlertDto>>? _sub;
  int _generation = 0;

  String? get _uid => _currentUid != null
      ? _currentUid()
      : FirebaseAuth.instance.currentUser?.uid;

  @override
  void onInit() {
    super.onInit();
    _listenToSent();
    unawaited(_loadReceived());
  }

  void _listenToSent() {
    _sub?.cancel();
    final String? uid = _uid;
    if (uid == null) {
      _sentLoaded = true;
      _publish();
      return;
    }
    _sentFailed = false;
    _sub = _db
        .watchRecentAlerts(uid)
        .listen(
          (List<AlertDto> list) {
            _sent
              ..clear()
              ..addAll(list);
            _sentLoaded = true;
            _sentFailed = false;
            _publish();
          },
          onError: (_) {
            _sentLoaded = true;
            _sentFailed = true;
            _publish();
          },
        );
  }

  Future<void> _loadReceived({bool forceRefresh = false}) async {
    final int request = ++_generation;
    _publish();
    final result = await _caregiverService.getAlertHistory(
      forceRefresh: forceRefresh,
    );
    if (isClosed || request != _generation) return;
    _receivedLoaded = true;
    if (!result.isSuccess || result.data == null) {
      _receivedFailed = true;
    } else {
      _receivedFailed = false;
      _received
        ..clear()
        ..addAll(result.data!);
    }
    _publish();
  }

  void _publish() {
    if (isClosed) return;
    final bool loading = !_sentLoaded || !_receivedLoaded;
    final List<AlertHistoryEntry> merged =
        <AlertHistoryEntry>[
          for (final AlertDto a in _sent) AlertHistoryEntry(a, received: false),
          // A received alert is never this user's own.
          for (final AlertDto a in _received)
            if (a.userId != _uid) AlertHistoryEntry(a, received: true),
        ]..sort(
          (AlertHistoryEntry a, AlertHistoryEntry b) =>
              b.alert.createdAt.compareTo(a.alert.createdAt),
        );
    entries.assignAll(merged);
    partial.value = _sentFailed || _receivedFailed;

    if (merged.isNotEmpty) {
      screenState.value = GenericScreenStates.loaded;
    } else if (loading) {
      screenState.value = GenericScreenStates.loading;
    } else if (_sentFailed && _receivedFailed) {
      screenState.value = GenericScreenStates.error;
    } else if (_sentFailed || _receivedFailed) {
      // Nothing to show and part of it failed: say so rather than "none".
      screenState.value = GenericScreenStates.error;
    } else {
      screenState.value = GenericScreenStates.empty;
    }
  }

  /// Pull to refresh and Try again: reloads received alerts and restarts
  /// the sent-alerts listener if it had failed.
  Future<void> reload() async {
    if (_sentFailed) {
      _sentLoaded = false;
      _listenToSent();
    }
    _receivedLoaded = false;
    await _loadReceived(forceRefresh: true);
  }

  @override
  void onClose() {
    _sub?.cancel();
    super.onClose();
  }
}

class AlertHistoryBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut(
      () => AlertHistoryViewModel(
        FirestoreService.instance(),
        CaregiverService.instance(),
        AppModeService.instance(),
      ),
      fenix: true,
    );
  }
}
