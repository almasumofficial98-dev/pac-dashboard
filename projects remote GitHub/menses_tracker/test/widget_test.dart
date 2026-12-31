import 'package:excel/excel.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:menses_tracker/data/cycle_repository.dart';
import 'package:menses_tracker/main.dart';
import 'package:menses_tracker/models/menses_entry.dart';
import 'package:menses_tracker/services/excel_export_service.dart';
import 'package:menses_tracker/utils/cycle_stats.dart';

class InMemoryCycleRepository implements CycleRepository {
  InMemoryCycleRepository([List<MensesEntry> seed = const <MensesEntry>[]]) {
    for (final entry in seed) {
      _store[entry.dateKey] = entry;
    }
  }

  final Map<String, MensesEntry> _store = <String, MensesEntry>{};

  @override
  Future<List<MensesEntry>> getAllEntries() async {
    final values = _store.values.toList()
      ..sort((a, b) => b.dateKey.compareTo(a.dateKey));
    return values;
  }

  @override
  Future<MensesEntry?> getEntryByDate(DateTime date) async {
    return _store[formatDateKey(date)];
  }

  @override
  Future<void> upsertEntry(MensesEntry entry) async {
    _store[entry.dateKey] = entry;
  }

  @override
  Future<void> deleteEntryByDate(DateTime date) async {
    _store.remove(formatDateKey(date));
  }

  @override
  Future<void> deleteAllEntries() async {
    _store.clear();
  }
}

void main() {
  group('MensesEntry v2 & legacy compatibility', () {
    test('round-trips BleedingTag, symptoms, moods, and note', () {
      final original = MensesEntry(
        id: 7,
        date: DateTime(2026, 12, 5, 18, 45),
        isPeriod: true,
        bleedingTag: BleedingTag.start,
        flow: FlowLevel.heavy,
        symptoms: const <String>['Cramps', 'Backache'],
        moods: const <String>['Tired'],
        note: '  Day 1  ',
      );

      final restored = MensesEntry.fromMap(original.toMap());
      expect(restored.bleedingTag, BleedingTag.start);
      expect(restored.isBleedingStart, true);
      expect(restored.symptoms, <String>['Cramps', 'Backache']);
      expect(restored.moods, <String>['Tired']);
      expect(restored.note, 'Day 1');
    });

    test('migrates legacy v1 map without bleeding_tag/symptoms/moods', () {
      final legacy = MensesEntry.fromMap(<String, Object?>{
        'id': 1,
        'date_key': '2026-11-01',
        'is_period': 1,
        'flow': 'light',
        'note': 'Legacy entry',
        'updated_at': '2026-11-01T10:00:00.000',
      });
      expect(legacy.isPeriod, true);
      expect(legacy.bleedingTag, BleedingTag.ongoing);
    });
  });

  group('extractPeriodSpans, irregularity & Excel export', () {
    test('honors explicit Start and End bleeding tags and computes middle gaps', () {
      final entries = <MensesEntry>[
        MensesEntry(
          date: DateTime(2026, 9, 1),
          isPeriod: true,
          bleedingTag: BleedingTag.start,
          flow: FlowLevel.medium,
        ),
        MensesEntry(
          date: DateTime(2026, 9, 4),
          isPeriod: true,
          bleedingTag: BleedingTag.end,
          flow: FlowLevel.spotting,
        ),
        MensesEntry(
          date: DateTime(2026, 9, 29),
          isPeriod: true,
          bleedingTag: BleedingTag.start,
          flow: FlowLevel.medium,
        ),
        MensesEntry(
          date: DateTime(2026, 10, 2),
          isPeriod: true,
          bleedingTag: BleedingTag.end,
          flow: FlowLevel.light,
        ),
      ];

      final summary = computeCycleSummary(
        entries,
        asOfDate: DateTime(2026, 10, 13),
      );
      expect(summary.spans.length, 2);
      expect(summary.averageCycleLength, 28);
      expect(summary.averageGapBetweenPeriods, 24);
      expect(summary.regularity, RegularityStatus.regular);
      expect(summary.isIrregular, false);
      expect(summary.estimatedNextStart, DateTime(2026, 10, 27));
    });

    test('detects irregularity from 2+ start dates and generates valid .xlsx bytes', () {
      final entries = <MensesEntry>[
        MensesEntry(
          date: DateTime(2026, 8, 1),
          isPeriod: true,
          bleedingTag: BleedingTag.start,
          flow: FlowLevel.medium,
          symptoms: const <String>['Cramps'],
          moods: const <String>['Tired'],
          note: 'First',
        ),
        MensesEntry(
          date: DateTime(2026, 9, 15), // 45d gap -> irregular
          isPeriod: true,
          bleedingTag: BleedingTag.start,
          flow: FlowLevel.heavy,
          note: 'Late start',
        ),
      ];

      final summary = computeCycleSummary(
        entries,
        asOfDate: DateTime(2026, 9, 20),
      );
      expect(summary.isIrregular, true);

      final bytes = ExcelExportService.buildExcelBytes(entries, summary);
      expect(bytes.isNotEmpty, true);
      expect(bytes[0], 0x50); // 'P'
      expect(bytes[1], 0x4B); // 'K' (ZIP / .xlsx)

      final workbook = Excel.decodeBytes(bytes);
      expect(workbook.tables.containsKey('Daily Logs'), true);
      expect(workbook.tables.containsKey('Cycle Intervals'), true);
      expect(workbook.tables.containsKey('Summary'), true);
      expect(workbook.tables['Daily Logs']!.maxRows, 3); // header + 2 entries
    });
  });

  group('CycleNote v1.2 playful UI flows', () {
    testWidgets('hides irregular Care button when 2 starts are regular', (tester) async {
      final today = normalizeDate(DateTime.now());
      final repo = InMemoryCycleRepository(<MensesEntry>[
        MensesEntry(
          date: DateTime(today.year, today.month, today.day - 35),
          isPeriod: true,
          bleedingTag: BleedingTag.start,
          flow: FlowLevel.medium,
        ),
        MensesEntry(
          date: DateTime(today.year, today.month, today.day - 7), // 28d cycle
          isPeriod: true,
          bleedingTag: BleedingTag.start,
          flow: FlowLevel.medium,
        ),
      ]);

      await tester.pumpWidget(MensesTrackerApp(repository: repo));
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Cycle feels off? Food & tips'), findsNothing);
      expect(find.text('Probable'), findsOneWidget);
      expect(find.text('Last + 28d'), findsOneWidget);
    });

    testWidgets('shows irregular Care button and navigates to Food & rhythm page', (tester) async {
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final today = normalizeDate(DateTime.now());
      final repo = InMemoryCycleRepository(<MensesEntry>[
        MensesEntry(
          date: DateTime(today.year, today.month, today.day - 50),
          isPeriod: true,
          bleedingTag: BleedingTag.start,
          flow: FlowLevel.medium,
        ),
        MensesEntry(
          date: DateTime(today.year, today.month, today.day - 6), // 44d cycle -> irregular
          isPeriod: true,
          bleedingTag: BleedingTag.start,
          flow: FlowLevel.medium,
        ),
      ]);

      await tester.pumpWidget(MensesTrackerApp(repository: repo));
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Cycle feels off? Food & tips'), findsOneWidget);
      await tester.ensureVisible(find.text('Cycle feels off? Food & tips'));
      await tester.pump(const Duration(milliseconds: 150));
      await tester.tap(find.text('Cycle feels off? Food & tips'));
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.text('Food & rhythm'), findsOneWidget);
      expect(find.text('Yummy helpers'), findsOneWidget);
    });

    testWidgets('opens inline calendar on Add, saves entry, sees Excel button in History', (tester) async {
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final repo = InMemoryCycleRepository();
      await tester.pumpWidget(MensesTrackerApp(repository: repo));
      await tester.pump(const Duration(milliseconds: 300));

      await tester.tap(find.text('Log a day'));
      await tester.pump(const Duration(milliseconds: 400));

      // Inline calendar is visible right inside the Add sheet
      expect(find.text('Hide dates'), findsOneWidget);

      await tester.ensureVisible(find.widgetWithText(ChoiceChip, 'Started!'));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.tap(find.widgetWithText(ChoiceChip, 'Started!'));
      await tester.pump(const Duration(milliseconds: 150));

      await tester.ensureVisible(find.widgetWithText(ChoiceChip, 'Heavy'));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.tap(find.widgetWithText(ChoiceChip, 'Heavy'));
      await tester.pump(const Duration(milliseconds: 100));

      await tester.ensureVisible(find.widgetWithText(FilterChip, 'Cramps'));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.tap(find.widgetWithText(FilterChip, 'Cramps'));
      await tester.pump(const Duration(milliseconds: 100));

      await tester.ensureVisible(find.byType(TextField));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.enterText(find.byType(TextField), 'Day 1 note');
      await tester.pump(const Duration(milliseconds: 100));
      await tester.tap(find.text('Save it'));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(const Duration(milliseconds: 400));

      // History tab has Excel export button and entry
      await tester.tap(find.text('History'));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Save as Excel'), findsOneWidget);
      expect(find.text('Day 1 note'), findsOneWidget);
      expect(find.text('Start · Heavy'), findsOneWidget);
    });

    testWidgets('shows both Probable and Last + 28d dates when 2+ starts exist', (tester) async {
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      // Period 1: Sep 1 -> Sep 4 (4d)
      // Period 2: Sep 29 -> Oct 2 (28d cycle, 24d gap, 4d)
      // Period 3: Oct 31 -> Nov 4 (32d cycle, 28d gap, 5d)
      // Probable (avg 30d): Oct 31 + 30 = 30 Nov
      // Last + 28d: Oct 31 + 28 = 28 Nov
      final entries = <MensesEntry>[
        MensesEntry(date: DateTime(2026, 9, 1), isPeriod: true, bleedingTag: BleedingTag.start, flow: FlowLevel.medium),
        MensesEntry(date: DateTime(2026, 9, 4), isPeriod: true, bleedingTag: BleedingTag.end, flow: FlowLevel.light),
        MensesEntry(date: DateTime(2026, 9, 29), isPeriod: true, bleedingTag: BleedingTag.start, flow: FlowLevel.medium),
        MensesEntry(date: DateTime(2026, 10, 2), isPeriod: true, bleedingTag: BleedingTag.end, flow: FlowLevel.light),
        MensesEntry(date: DateTime(2026, 10, 31), isPeriod: true, bleedingTag: BleedingTag.start, flow: FlowLevel.heavy),
        MensesEntry(date: DateTime(2026, 11, 4), isPeriod: true, bleedingTag: BleedingTag.end, flow: FlowLevel.spotting),
      ];

      final summary = computeCycleSummary(entries, asOfDate: DateTime(2026, 11, 10));
      expect(summary.hasTwoNextDates, true);
      expect(summary.estimatedNextStart, DateTime(2026, 11, 30));
      expect(summary.nextFromLastPeriod, DateTime(2026, 11, 28));
      expect(summary.nextFromLastBasis, 'Start + 28d');

      await tester.pumpWidget(MensesTrackerApp(repository: InMemoryCycleRepository(entries)));
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Probable'), findsOneWidget);
      expect(find.text('Last + 28d'), findsOneWidget);
      expect(find.text('30 Nov'), findsOneWidget);
      expect(find.text('28 Nov'), findsOneWidget);
    });

    test('never turns an explicit End tag into a Start even after >14 days', () {
      // Exact scenario from user screenshots:
      // Sep 30 (Start) -> Nov 6 (End) = 38d bleeding span
      // Clean gap Nov 7 -> Dec 14 = 38d
      // Dec 15 (Start) -> Dec 22 (End) = 8d bleeding span
      // Start-to-start cycle = 76d (NOT split into 37d and 39d!)
      // Probable = Dec 15 + 76d = Mar 1, 2027
      // Last + 28d = Dec 15 + 28d = Jan 12, 2027
      final entries = <MensesEntry>[
        MensesEntry(date: DateTime(2026, 9, 30), isPeriod: true, bleedingTag: BleedingTag.start, flow: FlowLevel.medium),
        MensesEntry(date: DateTime(2026, 11, 6), isPeriod: true, bleedingTag: BleedingTag.end, flow: FlowLevel.medium),
        MensesEntry(date: DateTime(2026, 12, 15), isPeriod: true, bleedingTag: BleedingTag.start, flow: FlowLevel.medium),
        MensesEntry(date: DateTime(2026, 12, 22), isPeriod: true, bleedingTag: BleedingTag.end, flow: FlowLevel.medium),
      ];

      final summary = computeCycleSummary(entries, asOfDate: DateTime(2026, 12, 31));
      expect(summary.spans.length, 2);
      expect(summary.spans[0].start, DateTime(2026, 9, 30));
      expect(summary.spans[0].end, DateTime(2026, 11, 6));
      expect(summary.spans[0].lengthDays, 38);
      expect(summary.spans[1].start, DateTime(2026, 12, 15));
      expect(summary.spans[1].end, DateTime(2026, 12, 22));
      expect(summary.spans[1].lengthDays, 8);
      expect(summary.averageCycleLength, 76);
      expect(summary.averageGapBetweenPeriods, 38);
      expect(summary.currentCycleDay, 17);
      expect(summary.estimatedNextStart, DateTime(2027, 3, 1));
      expect(summary.nextFromLastPeriod, DateTime(2027, 1, 12));
      expect(summary.daysUntilNextFromLast, 12);
      expect(summary.hasTwoNextDates, true);
      expect(summary.isIrregular, true);
    });
  });
}
