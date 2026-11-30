import 'dart:async';
import 'dart:ui';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:get/get.dart';
import 'package:seizure_app/core/dtos/alert_dto.dart';
import 'package:seizure_app/core/dtos/seizure_log_dto.dart';
import 'package:seizure_app/core/enums/generic_screen_states.dart';
import 'package:seizure_app/core/services/firebase_collections_service.dart';
import 'package:seizure_app/core/services/seizure_report_service.dart';
import 'package:seizure_app/core/constants/firebase_collection_keys.dart';
import 'package:seizure_app/features/analytics/models/analytics_summary.dart';

class SeizureLogViewModel extends GetxController {
  SeizureLogViewModel(
    this._firestoreService, {
    String? Function()? currentUid,
    SeizureReportService? reportService,
  }) : _currentUid = currentUid,
       _reportService = reportService ?? const SeizureReportService();
  final String? Function()? _currentUid;
  final SeizureReportService _reportService;

  final FirestoreService _firestoreService;

  final RxList<SeizureLogDto> logs = <SeizureLogDto>[].obs;
  final Rx<GenericScreenStates> screenState = GenericScreenStates.initial.obs;
  final RxBool exporting = false.obs;

  /// The user's recent SOS alerts. An SOS already writes a seizure entry
  /// (marked alertFired); the alert's start and end give that entry's
  /// length, so the log can offer it as a FROM SOS draft.
  final RxList<AlertDto> sosAlerts = <AlertDto>[].obs;

  StreamSubscription<List<SeizureLogDto>>? _logsSub;
  StreamSubscription<List<AlertDto>>? _alertsSub;

  String get _uid =>
      (_currentUid == null
          ? FirebaseAuth.instance.currentUser?.uid
          : _currentUid()) ??
      '';

  @override
  void onInit() {
    super.onInit();
    _init();
  }

  /// Restarts the seizure listener after an error. A listener that errors
  /// is closed for good, so without this the Daily log stayed empty until
  /// the app restarted.
  void retry() {
    _logsSub?.cancel();
    _alertsSub?.cancel();
    _init();
  }

  void _init() {
    if (_uid.isEmpty) {
      screenState.value = GenericScreenStates.error;
      return;
    }
    screenState.value = GenericScreenStates.loading;
    _logsSub = _firestoreService.watchSeizureLogs(_uid).listen((list) {
      logs.value = list;
      screenState.value = GenericScreenStates.loaded;
    }, onError: (_) => screenState.value = GenericScreenStates.error);
    try {
      _alertsSub = _firestoreService
          .watchRecentAlerts(_uid)
          .listen(
            (list) => sosAlerts.assignAll(
              list.where((AlertDto a) => a.type == AlertType.sos),
            ),
            // Drafts are optional; the log works without them.
            onError: (_) {},
          );
    } catch (_) {
      _alertsSub = null;
    }
  }

  /// The SOS alert that wrote [log], if it is one of the recent alerts.
  /// The watch links it by id; the phone writes the entry just before the
  /// alert, so it is matched by time.
  AlertDto? sosAlertFor(SeizureLogDto log) {
    if (!log.alertFired) return null;
    final String? id = log.alertId;
    if (id != null) {
      return sosAlerts.firstWhereOrNull((AlertDto a) => a.id == id);
    }
    AlertDto? best;
    Duration? bestGap;
    for (final AlertDto alert in sosAlerts) {
      final Duration gap = alert.createdAt.difference(log.occurredAt).abs();
      if (gap <= const Duration(minutes: 2) &&
          (bestGap == null || gap < bestGap)) {
        best = alert;
        bestGap = gap;
      }
    }
    return best;
  }

  /// How long the SOS behind [log] ran, from its start to "I'm OK", when
  /// the entry has no length of its own yet. Null when unknown.
  int? sosDraftSeconds(SeizureLogDto log) {
    if (!log.alertFired || (log.durationSeconds ?? 0) > 0) return null;
    final AlertDto? alert = sosAlertFor(log);
    final DateTime? end = alert?.resolvedAt;
    if (alert == null || alert.status != AlertStatus.resolved || end == null) {
      return null;
    }
    final int seconds = end.difference(alert.createdAt).inSeconds;
    return seconds > 0 ? seconds : null;
  }

  Future<bool> addEntry({
    required DateTime occurredAt,
    int? durationSeconds,
    String? location,
    String? trigger,
    String? notes,
    String? seizureType,
    String? aura,
    String? severity,
    String? awareness,
    String? injuries,
    int? recoveryMinutes,
    bool rescueMedicationUsed = false,
    bool alertFired = false,
  }) async {
    final log = SeizureLogDto(
      id: _firestoreService.newDocumentId(FirebaseCollectionKeys.seizureLogs),
      userId: _uid,
      occurredAt: occurredAt,
      durationSeconds: durationSeconds,
      location: _clean(location),
      trigger: _clean(trigger),
      notes: _clean(notes),
      seizureType: _clean(seizureType),
      aura: _clean(aura),
      severity: _clean(severity),
      awareness: _clean(awareness),
      injuries: _clean(injuries),
      recoveryMinutes: recoveryMinutes,
      rescueMedicationUsed: rescueMedicationUsed,
      alertFired: alertFired,
    );
    final result = await _firestoreService.addSeizureLog(log);
    return result.isSuccess;
  }

  Future<bool> deleteEntry(String logId) async {
    final result = await _firestoreService.deleteSeizureLog(logId);
    return result.isSuccess;
  }

  /// Seizures in the last [days] days (30 or 90), today included.
  AnalyticsSummary reportSummary(int days, {DateTime? now}) =>
      AnalyticsSummary(logs, now: now ?? DateTime.now(), days: days);

  /// Shares the clinical report. With [days], only seizures (and cycle
  /// entries) from that period are included; without it, all of them.
  Future<String?> shareReport({
    Rect? sharePositionOrigin,
    bool includeCycleData = false,
    int? days,
  }) async {
    if (exporting.value) return null;
    exporting.value = true;
    try {
      final uid = _uid;
      if (uid.isEmpty) return 'Sign in to share your report.';
      final userResult = await _firestoreService.getUser(uid);
      final cycles = includeCycleData
          ? await _firestoreService.getCycleTracking(uid)
          : null;
      if (isClosed || uid != _uid) {
        return 'The account changed. Open your report again.';
      }
      if (includeCycleData &&
          (cycles?.isSuccess != true || cycles?.data?.enabled != true)) {
        return 'Cycle data could not be included. Refresh cycle tracking and try again.';
      }
      final DateTime now = DateTime.now();
      final AnalyticsSummary? period = days == null
          ? null
          : reportSummary(days, now: now);
      final cycleEntries = (cycles?.data?.entries ?? const [])
          .where(
            (entry) =>
                period == null ||
                !(entry.end ?? now).isBefore(period.start) &&
                    !entry.start.isAfter(now),
          )
          .toList();
      final result = await _reportService.shareClinicalReport(
        user: userResult.data,
        logs: period == null
            ? List<SeizureLogDto>.from(logs)
            : List<SeizureLogDto>.from(period.current),
        sharePositionOrigin: sharePositionOrigin,
        includeCycleData: includeCycleData,
        cycleEntries: cycleEntries,
      );
      return result.isSuccess ? null : result.error;
    } finally {
      if (!isClosed) exporting.value = false;
    }
  }

  Future<bool> updateEntry({
    required String id,
    required DateTime occurredAt,
    int? durationSeconds,
    String? location,
    String? trigger,
    String? notes,
    String? seizureType,
    String? aura,
    String? severity,
    String? awareness,
    String? injuries,
    int? recoveryMinutes,
    bool rescueMedicationUsed = false,
    bool alertFired = false,
  }) async {
    final log = SeizureLogDto(
      id: id,
      userId: _uid,
      occurredAt: occurredAt,
      durationSeconds: durationSeconds,
      location: _clean(location),
      trigger: _clean(trigger),
      notes: _clean(notes),
      seizureType: _clean(seizureType),
      aura: _clean(aura),
      severity: _clean(severity),
      awareness: _clean(awareness),
      injuries: _clean(injuries),
      recoveryMinutes: recoveryMinutes,
      rescueMedicationUsed: rescueMedicationUsed,
      alertFired: alertFired,
    );
    final result = await _firestoreService.updateSeizureLog(log);
    return result.isSuccess;
  }

  String? _clean(String? value) {
    final trimmed = value?.trim();
    return (trimmed == null || trimmed.isEmpty) ? null : trimmed;
  }

  @override
  void onClose() {
    _logsSub?.cancel();
    _alertsSub?.cancel();
    super.onClose();
  }
}
