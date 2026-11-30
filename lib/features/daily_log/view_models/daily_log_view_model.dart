import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:get/get.dart';
import 'package:seizure_app/core/dtos/daily_log_dto.dart';
import 'package:seizure_app/core/services/firebase_collections_service.dart';

/// Monday of the civil week that contains [date].
DateTime weekStartOf(DateTime date) =>
    DateTime(date.year, date.month, date.day - date.weekday + 1);

class DailyLogViewModel extends GetxController {
  DailyLogViewModel(
    this.store, {
    String? Function()? currentUid,
    DateTime Function()? clock,
  }) : _currentUid = currentUid,
       _clock = clock ?? DateTime.now;
  final FirestoreService store;
  final String? Function()? _currentUid;
  final DateTime Function() _clock;
  String get uid =>
      (_currentUid == null
          ? FirebaseAuth.instance.currentUser?.uid
          : _currentUid()) ??
      '';
  DateTime get today => dailyDate(_clock());
  late final selectedDate = today.obs;
  final entry = Rxn<DailyLogDto>();
  final loading = true.obs;
  final saving = false.obs;
  final error = RxnString();

  /// True when the selected day's check-in could not be read. Kept apart from
  /// [error] so a failed autosave never replaces the card (and its draft)
  /// with the load-error state.
  final loadFailed = false.obs;

  /// Week or Month at the top of Daily log.
  final showMonth = false.obs;

  /// First day of the month the Month view shows.
  late final visibleMonth = DateTime(today.year, today.month).obs;

  /// Days around the visible week and month that have a saved check-in, for
  /// the ring marker on the calendar cells.
  final checkInDates = <DateTime>{}.obs;

  Future<bool> Function()? confirmDateChange;
  int _generation = 0;
  StreamSubscription<List<DailyLogDto>>? _marks;
  DateTime? _marksStart;
  DateTime? _marksEnd;
  final Set<DateTime> _clearing = <DateTime>{};

  @override
  void onInit() {
    super.onInit();
    load();
    _watchMarks();
  }

  Future<void> load() async {
    final generation = ++_generation;
    final owner = uid;
    final day = selectedDate.value;
    loading.value = true;
    error.value = null;
    loadFailed.value = false;
    final result = await store.getDailyLog(owner, day);
    if (isClosed || generation != _generation || owner != uid) return;
    loading.value = false;
    if (result.isSuccess) {
      entry.value = result.data;
    } else {
      entry.value = null;
      error.value = result.error;
      loadFailed.value = true;
    }
  }

  Future<bool> selectDate(DateTime date) async {
    final day = dailyDate(date);
    if (day.isAfter(today) || day.year < 1900) return false;
    if (day == selectedDate.value) return true;
    if (confirmDateChange != null && !await confirmDateChange!()) return false;
    if (isClosed) return false;
    selectedDate.value = day;
    entry.value = null;
    _watchMarks();
    await load();
    return !isClosed;
  }

  /// Switches between the Week and Month views. Month opens on the month of
  /// the selected day.
  void setMonthView(bool month) {
    if (month) {
      final day = selectedDate.value;
      visibleMonth.value = DateTime(day.year, day.month);
    }
    showMonth.value = month;
    _watchMarks();
  }

  bool get canShowPreviousMonth =>
      visibleMonth.value.isAfter(DateTime(1900, 1));
  bool get canShowNextMonth =>
      visibleMonth.value.isBefore(DateTime(today.year, today.month));

  void moveMonth(int offset) {
    final next = DateTime(
      visibleMonth.value.year,
      visibleMonth.value.month + offset,
    );
    if (next.isBefore(DateTime(1900, 1)) ||
        next.isAfter(DateTime(today.year, today.month))) {
      return;
    }
    visibleMonth.value = next;
    _watchMarks();
  }

  void _watchMarks() {
    if (isClosed || uid.isEmpty) return;
    final week = weekStartOf(selectedDate.value);
    final weekEnd = DateTime(week.year, week.month, week.day + 6);
    final month = visibleMonth.value;
    final monthEnd = DateTime(month.year, month.month + 1, 0);
    final start = week.isBefore(month) ? week : month;
    final end = weekEnd.isAfter(monthEnd) ? weekEnd : monthEnd;
    if (start == _marksStart && end == _marksEnd && _marks != null) return;
    _marksStart = start;
    _marksEnd = end;
    _marks?.cancel();
    try {
      _marks = store
          .watchDailyLogs(uid, start, end)
          .listen(
            (list) =>
                checkInDates.assignAll(list.map((e) => dailyDate(e.date))),
            // Markers are a convenience; the day's own check-in still loads.
            onError: (_) {},
          );
    } catch (_) {
      _marks = null;
    }
  }

  Future<bool> save(DailyLogDto draft, DailyLogDto? expected) async {
    if (loading.value && dailyDate(draft.date) == selectedDate.value) {
      return false;
    }
    if (uid.isEmpty) return false;
    final validation = draft.validate(today);
    if (validation != null) {
      error.value = validation;
      return false;
    }
    final owner = uid;
    saving.value = true;
    error.value = null;
    try {
      final result = await store.saveDailyLog(owner, draft, expected: expected);
      if (isClosed || owner != uid) return false;
      if (!result.isSuccess) {
        error.value = result.error;
        return false;
      }
      checkInDates.add(dailyDate(draft.date));
      if (dailyDate(draft.date) == selectedDate.value) {
        entry.value = result.data;
      }
      return true;
    } finally {
      if (!isClosed) saving.value = false;
    }
  }

  Future<bool> remove(DailyLogDto expected) async {
    if (loading.value && dailyDate(expected.date) == selectedDate.value) {
      return false;
    }
    final owner = uid;
    saving.value = true;
    try {
      final result = await store.deleteDailyLog(owner, expected);
      if (isClosed || owner != uid) return false;
      if (!result.isSuccess) {
        error.value = result.error;
        return false;
      }
      checkInDates.remove(dailyDate(expected.date));
      if (dailyDate(expected.date) == selectedDate.value) {
        entry.value = null;
      }
      error.value = null;
      return true;
    } finally {
      if (!isClosed) saving.value = false;
    }
  }

  /// The stored check-in for [day], or null when there is none or it cannot
  /// be read. Used to retry an autosave against the latest revision.
  Future<DailyLogDto?> fetch(DateTime day) async {
    final result = await store.getDailyLog(uid, dailyDate(day));
    return result.isSuccess ? result.data : null;
  }

  /// A seizure is now logged on [day], so a "No seizures this day" report
  /// for it is no longer true. Turns it off, and removes the check-in when
  /// that was its only detail.
  Future<void> clearNoSeizuresReport(DateTime day) async {
    final key = dailyDate(day);
    if (uid.isEmpty || isClosed || !_clearing.add(key)) return;
    try {
      final current = await fetch(key);
      if (isClosed || current == null || !current.noSeizuresReported) return;
      final next = DailyLogDto(
        date: current.date,
        sleepMinutes: current.sleepMinutes,
        sleepQuality: current.sleepQuality,
        mood: current.mood,
        stress: current.stress,
        sideEffects: current.sideEffects,
        notes: current.notes,
        revision: current.revision,
        updatedAt: current.updatedAt,
      );
      if (next.hasDetails) {
        await save(next, current);
      } else {
        await remove(current);
      }
    } finally {
      _clearing.remove(key);
    }
  }

  @override
  void onClose() {
    ++_generation;
    confirmDateChange = null;
    _marks?.cancel();
    super.onClose();
  }
}

class DailyLogBinding extends Bindings {
  @override
  void dependencies() {
    if (!Get.isRegistered<DailyLogViewModel>()) {
      Get.lazyPut(() => DailyLogViewModel(FirestoreService.instance()));
    }
  }
}
