import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:menses_tracker/data/cycle_repository.dart';
import 'package:menses_tracker/main.dart';
import 'package:menses_tracker/models/menses_entry.dart';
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

      final map = original.toMap();
      expect(map['bleeding_tag'], 'start');
      expect(map['flow'], 'heavy');
      expect(map['note'], 'Day 1');

      final restored = MensesEntry.fromMap(map);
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
      expect(legacy.symptoms, isEmpty);
      expect(legacy.moods, isEmpty);
    });
  });

  group('extractPeriodSpans & computeCycleSummary', () {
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
        MensesEntry(
          date: DateTime(2026, 10, 27),
          isPeriod: true,
          bleedingTag: BleedingTag.start,
          flow: FlowLevel.heavy,
        ),
        MensesEntry(
          date: DateTime(2026, 10, 30),
          isPeriod: true,
          bleedingTag: BleedingTag.end,
          flow: FlowLevel.spotting,
        ),
      ];

      final summary = computeCycleSummary(
        entries,
        asOfDate: DateTime(2026, 11, 10),
      );
      expect(summary.spans.length, 3);
      expect(summary.averageCycleLength, 28);
      expect(summary.averagePeriodDuration, 4);
      expect(summary.averageGapBetweenPeriods, 24);
      expect(summary.cycleVariationDays, 0);
      expect(summary.regularity, RegularityStatus.regular);
      expect(summary.currentCycleDay, 15); // Oct 27 -> Nov 10 = day 15
      expect(summary.estimatedNextStart, DateTime(2026, 11, 24));
      expect(summary.ovulationDate, DateTime(2026, 11, 10));
      expect(summary.currentPhase, CyclePhase.ovulation);
      expect(summary.currentConceiveChance, ConceiveChance.peak);
    });

    test('detects irregular cycles when intervals vary widely', () {
      final entries = <MensesEntry>[
        MensesEntry(
          date: DateTime(2026, 8, 1),
          isPeriod: true,
          bleedingTag: BleedingTag.start,
          flow: FlowLevel.medium,
        ),
        MensesEntry(
          date: DateTime(2026, 8, 22), // 21d
          isPeriod: true,
          bleedingTag: BleedingTag.start,
          flow: FlowLevel.medium,
        ),
        MensesEntry(
          date: DateTime(2026, 10, 1), // 40d
          isPeriod: true,
          bleedingTag: BleedingTag.start,
          flow: FlowLevel.medium,
        ),
      ];
      final summary = computeCycleSummary(
        entries,
        asOfDate: DateTime(2026, 10, 10),
      );
      expect(summary.regularity, RegularityStatus.irregular);
      expect(summary.cycleVariationDays, 19);
    });
  });

  group('CycleNote 4-tab UI flows', () {
    testWidgets('logs Start of bleeding with symptom, mood, and note; filters and undoes', (tester) async {
      final repo = InMemoryCycleRepository();
      await tester.pumpWidget(MensesTrackerApp(repository: repo));
      await tester.pumpAndSettle();

      expect(find.text('CycleNote'), findsOneWidget);
      expect(find.text('Home'), findsOneWidget);
      expect(find.text('Care'), findsOneWidget);

      await tester.tap(find.text('Log today'));
      await tester.pumpAndSettle();

      await tester.tap(find.widgetWithText(ChoiceChip, 'Start of bleeding'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.widgetWithText(ChoiceChip, 'Heavy'));
      await tester.tap(find.widgetWithText(ChoiceChip, 'Heavy'));
      await tester.ensureVisible(find.widgetWithText(FilterChip, 'Cramps'));
      await tester.tap(find.widgetWithText(FilterChip, 'Cramps'));
      await tester.ensureVisible(find.widgetWithText(FilterChip, 'Calm'));
      await tester.tap(find.widgetWithText(FilterChip, 'Calm'));
      await tester.ensureVisible(find.byType(TextField));
      await tester.enterText(find.byType(TextField), 'Day 1 check-in');
      await tester.tap(find.text('Save locally'));
      await tester.pumpAndSettle();

      // Switch to History tab and verify pills + Start / End filter
      await tester.tap(find.text('History'));
      await tester.pumpAndSettle();

      expect(find.text('Day 1 check-in'), findsOneWidget);
      expect(find.text('Start • Heavy'), findsOneWidget);
      expect(find.text('Cramps'), findsOneWidget);
      expect(find.text('Calm'), findsOneWidget);

      await tester.tap(find.widgetWithText(ChoiceChip, 'Start / End'));
      await tester.pumpAndSettle();
      expect(find.text('Day 1 check-in'), findsOneWidget);

      // Delete entry and restore with Undo
      await tester.tap(find.byTooltip('Delete entry'));
      await tester.pumpAndSettle();
      expect(find.text('Day 1 check-in'), findsNothing);
      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();
      expect(find.text('Day 1 check-in'), findsOneWidget);
    });

    testWidgets('Care tab displays eat, do, and regularity guidance', (tester) async {
      final repo = InMemoryCycleRepository();
      await tester.pumpWidget(MensesTrackerApp(repository: repo));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Care'));
      await tester.pumpAndSettle();

      expect(find.text('What to eat right now'), findsOneWidget);
      expect(find.text('What to do right now'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Maintaining regular cycles'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Maintaining regular cycles'), findsOneWidget);
    });

    testWidgets('prevents saving an empty daily check-in', (tester) async {
      final repo = InMemoryCycleRepository();
      await tester.pumpWidget(MensesTrackerApp(repository: repo));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Log today'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save locally'));
      await tester.pumpAndSettle();

      expect(
        find.text('Select a bleeding tag, symptom, mood, or add a note before saving.'),
        findsOneWidget,
      );
    });
  });
}
