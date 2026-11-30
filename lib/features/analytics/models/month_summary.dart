import '../../../core/dtos/seizure_log_dto.dart';

/// Logged seizures in one calendar month (local time), for the Month view.
/// The numbers always describe the month on screen.
class MonthSummary {
  MonthSummary(Iterable<SeizureLogDto> records, DateTime month)
    : start = DateTime(month.year, month.month),
      end = DateTime(month.year, month.month + 1, 0) {
    for (final SeizureLogDto record in records) {
      final DateTime at = record.occurredAt.toLocal();
      if (at.year != start.year || at.month != start.month) continue;
      current.add(record);
      countsByDay.update(at.day, (int n) => n + 1, ifAbsent: () => 1);
    }
    final List<int> durations = current
        .map((SeizureLogDto e) => e.durationSeconds)
        .whereType<int>()
        .where((int s) => s > 0)
        .toList();
    durationCount = durations.length;
    averageSeconds = durations.isEmpty
        ? null
        : (durations.fold<int>(0, (int a, int b) => a + b) / durations.length)
              .round();
    rescueCount = current
        .where((SeizureLogDto e) => e.rescueMedicationUsed)
        .length;
  }

  /// First and last day of the month.
  final DateTime start;
  final DateTime end;
  final List<SeizureLogDto> current = <SeizureLogDto>[];

  /// Day of month to the number of seizures logged that day.
  final Map<int, int> countsByDay = <int, int>{};
  late final int durationCount;

  /// Mean length of the entries that have one; null when none do.
  late final int? averageSeconds;
  late final int rescueCount;

  int get count => current.length;

  /// 102 seconds as "1:42".
  static String clock(int seconds) =>
      '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';
}
