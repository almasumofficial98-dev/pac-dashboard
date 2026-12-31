import '../models/menses_entry.dart';

/// Minimum gap in days between two logged period dates to treat the later date
/// as the start of a new menstrual cycle.
const int kMinGapDaysForNewCycle = 3;

/// One contiguous period stretch derived from logged period days.
class PeriodSpan {
  const PeriodSpan({
    required this.start,
    required this.end,
    required this.loggedDays,
  });

  final DateTime start;
  final DateTime end;
  final int loggedDays;

  /// Inclusive calendar span in days from [start] to [end].
  int get lengthDays => end.difference(start).inDays + 1;
}

/// High-level summary computed purely on-device from local entries.
class CycleSummary {
  const CycleSummary({
    required this.lastPeriodStart,
    required this.averageCycleLength,
    required this.averagePeriodDuration,
    required this.estimatedNextStart,
    required this.loggedPeriodDays,
    required this.notesCount,
  });

  final DateTime? lastPeriodStart;
  final int? averageCycleLength;
  final int? averagePeriodDuration;
  final DateTime? estimatedNextStart;
  final int loggedPeriodDays;
  final int notesCount;
}

/// Groups period entries into chronological [PeriodSpan] records.
List<PeriodSpan> extractPeriodSpans(Iterable<MensesEntry> entries) {
  final periodDates = entries
      .where((entry) => entry.isPeriod)
      .map((entry) => normalizeDate(entry.date))
      .toSet()
      .toList()
    ..sort();

  if (periodDates.isEmpty) return const <PeriodSpan>[];

  final spans = <PeriodSpan>[];
  var currentStart = periodDates.first;
  var currentEnd = periodDates.first;
  var count = 1;

  for (var i = 1; i < periodDates.length; i++) {
    final date = periodDates[i];
    final gap = date.difference(currentEnd).inDays;
    if (gap <= kMinGapDaysForNewCycle - 1) {
      currentEnd = date;
      count++;
    } else {
      spans.add(
        PeriodSpan(start: currentStart, end: currentEnd, loggedDays: count),
      );
      currentStart = date;
      currentEnd = date;
      count = 1;
    }
  }

  spans.add(PeriodSpan(start: currentStart, end: currentEnd, loggedDays: count));
  return spans;
}

/// Computes local cycle statistics from all saved entries.
CycleSummary computeCycleSummary(Iterable<MensesEntry> entries) {
  final all = entries.toList();
  final spans = extractPeriodSpans(all);
  final loggedPeriodDays = all.where((e) => e.isPeriod).length;
  final notesCount = all.where((e) => e.hasNote).length;

  if (spans.isEmpty) {
    return CycleSummary(
      lastPeriodStart: null,
      averageCycleLength: null,
      averagePeriodDuration: null,
      estimatedNextStart: null,
      loggedPeriodDays: 0,
      notesCount: notesCount,
    );
  }

  final lastStart = spans.last.start;
  final totalDuration = spans.fold<int>(0, (sum, span) => sum + span.lengthDays);
  final avgDuration = (totalDuration / spans.length).round();

  int? avgCycleLength;
  DateTime? estimatedNext;
  if (spans.length >= 2) {
    final intervals = <int>[];
    for (var i = 1; i < spans.length; i++) {
      final diff = spans[i].start.difference(spans[i - 1].start).inDays;
      if (diff > 0) intervals.add(diff);
    }
    if (intervals.isNotEmpty) {
      final sum = intervals.fold<int>(0, (a, b) => a + b);
      avgCycleLength = (sum / intervals.length).round();
      estimatedNext = DateTime(
        lastStart.year,
        lastStart.month,
        lastStart.day + avgCycleLength,
      );
    }
  }

  return CycleSummary(
    lastPeriodStart: lastStart,
    averageCycleLength: avgCycleLength,
    averagePeriodDuration: avgDuration,
    estimatedNextStart: estimatedNext,
    loggedPeriodDays: loggedPeriodDays,
    notesCount: notesCount,
  );
}
