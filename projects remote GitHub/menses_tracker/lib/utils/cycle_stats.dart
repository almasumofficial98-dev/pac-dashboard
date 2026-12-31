import '../models/menses_entry.dart';

/// Minimum gap in days between untagged bleeding dates to treat the later date
/// as the start of a new menstrual cycle.
const int kMinGapDaysForNewCycle = 3;

/// Default cycle length used only when fewer than two cycles have been logged.
const int kDefaultEstimatedCycleDays = 28;

/// High-level menstrual cycle phases estimated locally from cycle history.
enum CyclePhase {
  unknown('Track to unlock'),
  menstrual('Menstrual phase'),
  follicular('Follicular phase'),
  fertile('Fertile window'),
  ovulation('Ovulation window'),
  luteal('Luteal phase');

  const CyclePhase(this.label);
  final String label;
}

/// Estimated conception likelihood window for a date (informational only).
enum ConceiveChance {
  unknown('Add logs to see'),
  low('Lower chance'),
  medium('Moderate chance'),
  high('High chance'),
  peak('Peak window');

  const ConceiveChance(this.label);
  final String label;
}

/// Regularity classification derived from observed start-to-start intervals.
enum RegularityStatus {
  notEnoughData('Need more logs'),
  regular('Generally regular'),
  slightlyVaried('Slightly varied'),
  irregular('Irregular pattern');

  const RegularityStatus(this.label);
  final String label;
}

/// One contiguous bleeding stretch derived from logged period days and Start/End tags.
class PeriodSpan {
  const PeriodSpan({
    required this.start,
    required this.end,
    required this.loggedDays,
    required this.hasExplicitStart,
    required this.hasExplicitEnd,
  });

  final DateTime start;
  final DateTime end;
  final int loggedDays;
  final bool hasExplicitStart;
  final bool hasExplicitEnd;

  /// Inclusive calendar span in days from [start] to [end].
  int get lengthDays => _daysBetween(start, end) + 1;
}

/// Interval details between two consecutive logged periods.
class CycleInterval {
  const CycleInterval({
    required this.previousStart,
    required this.previousEnd,
    required this.nextStart,
    required this.cycleLengthDays,
    required this.gapBetweenDays,
    required this.previousDurationDays,
  });

  final DateTime previousStart;
  final DateTime previousEnd;
  final DateTime nextStart;

  /// Start-to-start cycle length in days.
  final int cycleLengthDays;

  /// Non-bleeding days between the end of the previous period and start of the next.
  final int gapBetweenDays;
  final int previousDurationDays;

  String get statusLabel {
    if (cycleLengthDays < 21) return 'Short (<21d)';
    if (cycleLengthDays > 35) return 'Long (>35d)';
    return 'Typical (21–35d)';
  }

  bool get isTypical => cycleLengthDays >= 21 && cycleLengthDays <= 35;
}

/// Rich local-only cycle summary & phase estimation computed from saved entries.
class CycleSummary {
  const CycleSummary({
    required this.lastPeriodStart,
    required this.lastPeriodEnd,
    required this.averageCycleLength,
    required this.averagePeriodDuration,
    required this.averageGapBetweenPeriods,
    required this.cycleVariationDays,
    required this.regularity,
    required this.estimatedNextStart,
    required this.daysUntilNextPeriod,
    required this.nextFromLastPeriod,
    required this.daysUntilNextFromLast,
    required this.nextFromLastBasis,
    required this.hasTwoNextDates,
    required this.currentCycleDay,
    required this.expectedCycleLength,
    required this.usingDefaultCycleLength,
    required this.fertileWindowStart,
    required this.fertileWindowEnd,
    required this.ovulationDate,
    required this.currentPhase,
    required this.currentConceiveChance,
    required this.spans,
    required this.intervals,
    required this.loggedPeriodDays,
    required this.nonPeriodLogDays,
    required this.notesCount,
  });

  final DateTime? lastPeriodStart;
  final DateTime? lastPeriodEnd;
  final int? averageCycleLength;
  final int? averagePeriodDuration;
  final int? averageGapBetweenPeriods;
  final int? cycleVariationDays;
  final RegularityStatus regularity;
  final DateTime? estimatedNextStart;
  final int? daysUntilNextPeriod;
  final DateTime? nextFromLastPeriod;
  final int? daysUntilNextFromLast;
  final String? nextFromLastBasis;
  final bool hasTwoNextDates;
  final int? currentCycleDay;
  final int expectedCycleLength;
  final bool usingDefaultCycleLength;
  final DateTime? fertileWindowStart;
  final DateTime? fertileWindowEnd;
  final DateTime? ovulationDate;
  final CyclePhase currentPhase;
  final ConceiveChance currentConceiveChance;
  final List<PeriodSpan> spans;
  final List<CycleInterval> intervals;
  final int loggedPeriodDays;
  final int nonPeriodLogDays;
  final int notesCount;

  /// True only when at least 2 period start dates exist and the pattern is irregular.
  bool get isIrregular => regularity == RegularityStatus.irregular;

  /// Returns estimated phase for any calendar [date] relative to known cycle history.
  CyclePhase phaseForDate(DateTime date) {
    final target = normalizeDate(date);
    for (final span in spans) {
      if (!target.isBefore(span.start) && !target.isAfter(span.end)) {
        return CyclePhase.menstrual;
      }
    }
    final start = lastPeriodStart;
    if (start == null || ovulationDate == null || fertileWindowStart == null || fertileWindowEnd == null) {
      return CyclePhase.unknown;
    }

    if (target == ovulationDate) return CyclePhase.ovulation;
    if (!target.isBefore(fertileWindowStart!) && !target.isAfter(fertileWindowEnd!)) {
      return CyclePhase.fertile;
    }
    if (target.isAfter(start) && target.isBefore(fertileWindowStart!)) {
      return CyclePhase.follicular;
    }
    if (target.isAfter(fertileWindowEnd!) &&
        estimatedNextStart != null &&
        target.isBefore(estimatedNextStart!)) {
      return CyclePhase.luteal;
    }
    return CyclePhase.unknown;
  }

  /// Returns estimated conception chance label for any calendar [date].
  ConceiveChance conceiveChanceForDate(DateTime date) {
    final target = normalizeDate(date);
    final phase = phaseForDate(target);
    if (phase == CyclePhase.unknown) return ConceiveChance.unknown;
    if (phase == CyclePhase.menstrual) return ConceiveChance.low;
    if (phase == CyclePhase.ovulation) return ConceiveChance.peak;
    if (phase == CyclePhase.fertile) {
      final ov = ovulationDate!;
      final diff = ov.difference(target).inDays;
      if (diff == 1 || diff == 2 || diff == -1) return ConceiveChance.high;
      return ConceiveChance.medium;
    }
    return ConceiveChance.low;
  }

  bool isFertileDate(DateTime date) {
    final phase = phaseForDate(date);
    return phase == CyclePhase.fertile || phase == CyclePhase.ovulation;
  }
}

/// Computes exact calendar days from [from] to [to] independent of DST/timezones.
int _daysBetween(DateTime from, DateTime to) {
  final a = DateTime.utc(from.year, from.month, from.day);
  final b = DateTime.utc(to.year, to.month, to.day);
  return b.difference(a).inDays;
}

/// Groups bleeding entries into chronological [PeriodSpan] records,
/// honoring explicit [BleedingTag.start] and [BleedingTag.end] markers.
List<PeriodSpan> extractPeriodSpans(Iterable<MensesEntry> entries) {
  final periodEntries = entries.where((e) => e.isPeriod).toList()
    ..sort((a, b) => a.date.compareTo(b.date));

  if (periodEntries.isEmpty) return const <PeriodSpan>[];

  final spans = <PeriodSpan>[];
  var currentStart = periodEntries.first.date;
  var currentEnd = periodEntries.first.date;
  var hasStart = periodEntries.first.isBleedingStart;
  var hasEnd = periodEntries.first.isBleedingEnd;
  var count = 1;

  for (var i = 1; i < periodEntries.length; i++) {
    final entry = periodEntries[i];
    final gap = _daysBetween(currentEnd, entry.date);

    // An explicit End tag always closes the preceding open span so it is never
    // misinterpreted as the start of a new period.
    final closesOpenSpan = !hasEnd && entry.isBleedingEnd;
    final startNewSpan =
        entry.isBleedingStart ||
        hasEnd ||
        (!closesOpenSpan && gap >= kMinGapDaysForNewCycle);

    if (startNewSpan) {
      spans.add(
        PeriodSpan(
          start: currentStart,
          end: currentEnd,
          loggedDays: count,
          hasExplicitStart: hasStart,
          hasExplicitEnd: hasEnd,
        ),
      );
      currentStart = entry.date;
      currentEnd = entry.date;
      hasStart = entry.isBleedingStart;
      hasEnd = entry.isBleedingEnd;
      count = 1;
    } else {
      currentEnd = entry.date;
      if (entry.isBleedingEnd) hasEnd = true;
      count++;
    }
  }

  spans.add(
    PeriodSpan(
      start: currentStart,
      end: currentEnd,
      loggedDays: count,
      hasExplicitStart: hasStart,
      hasExplicitEnd: hasEnd,
    ),
  );
  return spans;
}

/// Computes local cycle insights, intervals, fertile window, and phase estimate.
CycleSummary computeCycleSummary(
  Iterable<MensesEntry> entries, {
  DateTime? asOfDate,
}) {
  final today = normalizeDate(asOfDate ?? DateTime.now());
  final all = entries.toList();
  final spans = extractPeriodSpans(all);
  final loggedPeriodDays = all.where((e) => e.isPeriod).length;
  final nonPeriodLogDays = all.where((e) => !e.isPeriod && e.hasAnyData).length;
  final notesCount = all.where((e) => e.hasNote).length;

  if (spans.isEmpty) {
    return CycleSummary(
      lastPeriodStart: null,
      lastPeriodEnd: null,
      averageCycleLength: null,
      averagePeriodDuration: null,
      averageGapBetweenPeriods: null,
      cycleVariationDays: null,
      regularity: RegularityStatus.notEnoughData,
      estimatedNextStart: null,
      daysUntilNextPeriod: null,
      nextFromLastPeriod: null,
      daysUntilNextFromLast: null,
      nextFromLastBasis: null,
      hasTwoNextDates: false,
      currentCycleDay: null,
      expectedCycleLength: kDefaultEstimatedCycleDays,
      usingDefaultCycleLength: true,
      fertileWindowStart: null,
      fertileWindowEnd: null,
      ovulationDate: null,
      currentPhase: CyclePhase.unknown,
      currentConceiveChance: ConceiveChance.unknown,
      spans: const <PeriodSpan>[],
      intervals: const <CycleInterval>[],
      loggedPeriodDays: 0,
      nonPeriodLogDays: nonPeriodLogDays,
      notesCount: notesCount,
    );
  }

  final lastSpan = spans.last;
  final lastStart = lastSpan.start;
  final lastEnd = lastSpan.end;
  final totalDuration = spans.fold<int>(0, (sum, span) => sum + span.lengthDays);
  final avgDuration = (totalDuration / spans.length).round();

  final intervals = <CycleInterval>[];
  for (var i = 1; i < spans.length; i++) {
    final prev = spans[i - 1];
    final next = spans[i];
    final cycleLen = _daysBetween(prev.start, next.start);
    final gapBetween = _daysBetween(prev.end, next.start) - 1;
    if (cycleLen > 0) {
      intervals.add(
        CycleInterval(
          previousStart: prev.start,
          previousEnd: prev.end,
          nextStart: next.start,
          cycleLengthDays: cycleLen,
          gapBetweenDays: gapBetween < 0 ? 0 : gapBetween,
          previousDurationDays: prev.lengthDays,
        ),
      );
    }
  }

  int? avgCycleLength;
  int? avgGap;
  int? variation;
  var regularity = RegularityStatus.notEnoughData;

  if (intervals.isNotEmpty) {
    final cycleSum = intervals.fold<int>(0, (s, item) => s + item.cycleLengthDays);
    avgCycleLength = (cycleSum / intervals.length).round();
    final gapSum = intervals.fold<int>(0, (s, item) => s + item.gapBetweenDays);
    avgGap = (gapSum / intervals.length).round();

    final lengths = intervals.map((i) => i.cycleLengthDays).toList()..sort();
    variation = lengths.last - lengths.first;
    final hasOutOfRange = intervals.any((i) => !i.isTypical);

    if (hasOutOfRange || variation > 7) {
      regularity = RegularityStatus.irregular;
    } else if (variation > 4) {
      regularity = RegularityStatus.slightlyVaried;
    } else {
      regularity = RegularityStatus.regular;
    }
  }

  final expectedCycle = avgCycleLength ?? kDefaultEstimatedCycleDays;
  final usingDefault = avgCycleLength == null;

  final estimatedNext = DateTime(
    lastStart.year,
    lastStart.month,
    lastStart.day + expectedCycle,
  );
  final daysUntilNext = _daysBetween(today, estimatedNext);

  DateTime? nextFromLast;
  int? daysUntilFromLast;
  String? nextFromLastBasis;
  if (intervals.isNotEmpty) {
    final latestInterval = intervals.last;
    if (lastSpan.hasExplicitEnd) {
      nextFromLast = DateTime(
        lastEnd.year,
        lastEnd.month,
        lastEnd.day + latestInterval.gapBetweenDays + 1,
      );
      nextFromLastBasis = 'After ${latestInterval.gapBetweenDays}d gap';
    } else {
      nextFromLast = DateTime(
        lastStart.year,
        lastStart.month,
        lastStart.day + latestInterval.cycleLengthDays,
      );
      nextFromLastBasis = 'Last ${latestInterval.cycleLengthDays}d cycle';
    }
    daysUntilFromLast = _daysBetween(today, nextFromLast);
  }

  final hasTwoNextDates = nextFromLast != null &&
      lastSpan.hasExplicitEnd &&
      (spans.length > 2 || (spans.length >= 2 && nextFromLast != estimatedNext));

  final rawCycleDay = _daysBetween(lastStart, today) + 1;
  final currentCycleDay = rawCycleDay >= 1 ? rawCycleDay : null;

  final ovulationDate = DateTime(
    estimatedNext.year,
    estimatedNext.month,
    estimatedNext.day - 14,
  );
  final fertileStart = DateTime(
    ovulationDate.year,
    ovulationDate.month,
    ovulationDate.day - 5,
  );
  final fertileEnd = DateTime(
    ovulationDate.year,
    ovulationDate.month,
    ovulationDate.day + 1,
  );

  // Build temporary summary to evaluate phase/chance for today consistently.
  final summary = CycleSummary(
    lastPeriodStart: lastStart,
    lastPeriodEnd: lastEnd,
    averageCycleLength: avgCycleLength,
    averagePeriodDuration: avgDuration,
    averageGapBetweenPeriods: avgGap,
    cycleVariationDays: variation,
    regularity: regularity,
    estimatedNextStart: estimatedNext,
    daysUntilNextPeriod: daysUntilNext,
    nextFromLastPeriod: nextFromLast,
    daysUntilNextFromLast: daysUntilFromLast,
    nextFromLastBasis: nextFromLastBasis,
    hasTwoNextDates: hasTwoNextDates,
    currentCycleDay: currentCycleDay,
    expectedCycleLength: expectedCycle,
    usingDefaultCycleLength: usingDefault,
    fertileWindowStart: fertileStart,
    fertileWindowEnd: fertileEnd,
    ovulationDate: ovulationDate,
    currentPhase: CyclePhase.unknown,
    currentConceiveChance: ConceiveChance.unknown,
    spans: spans,
    intervals: intervals.reversed.toList(),
    loggedPeriodDays: loggedPeriodDays,
    nonPeriodLogDays: nonPeriodLogDays,
    notesCount: notesCount,
  );

  final currentPhase = summary.phaseForDate(today);
  final currentChance = summary.conceiveChanceForDate(today);

  return CycleSummary(
    lastPeriodStart: summary.lastPeriodStart,
    lastPeriodEnd: summary.lastPeriodEnd,
    averageCycleLength: summary.averageCycleLength,
    averagePeriodDuration: summary.averagePeriodDuration,
    averageGapBetweenPeriods: summary.averageGapBetweenPeriods,
    cycleVariationDays: summary.cycleVariationDays,
    regularity: summary.regularity,
    estimatedNextStart: summary.estimatedNextStart,
    daysUntilNextPeriod: summary.daysUntilNextPeriod,
    nextFromLastPeriod: summary.nextFromLastPeriod,
    daysUntilNextFromLast: summary.daysUntilNextFromLast,
    nextFromLastBasis: summary.nextFromLastBasis,
    hasTwoNextDates: summary.hasTwoNextDates,
    currentCycleDay: summary.currentCycleDay,
    expectedCycleLength: summary.expectedCycleLength,
    usingDefaultCycleLength: summary.usingDefaultCycleLength,
    fertileWindowStart: summary.fertileWindowStart,
    fertileWindowEnd: summary.fertileWindowEnd,
    ovulationDate: summary.ovulationDate,
    currentPhase: currentPhase,
    currentConceiveChance: currentChance,
    spans: summary.spans,
    intervals: summary.intervals,
    loggedPeriodDays: summary.loggedPeriodDays,
    nonPeriodLogDays: summary.nonPeriodLogDays,
    notesCount: summary.notesCount,
  );
}
