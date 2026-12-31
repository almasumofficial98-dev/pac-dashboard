import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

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
  group('MensesEntry & date helpers', () {
    test('normalizes date and round-trips through map', () {
      final original = MensesEntry(
        id: 7,
        date: DateTime(2026, 12, 5, 18, 45),
        isPeriod: true,
        flow: FlowLevel.heavy,
        note: '  Mild cramps  ',
      );

      final map = original.toMap();
      expect(map['date_key'], '2026-12-05');
      expect(map['is_period'], 1);
      expect(map['flow'], 'heavy');
      expect(map['note'], 'Mild cramps');

      final restored = MensesEntry.fromMap(map);
      expect(restored.id, 7);
      expect(restored.date, DateTime(2026, 12, 5));
      expect(restored.isPeriod, true);
      expect(restored.flow, FlowLevel.heavy);
      expect(restored.note, 'Mild cramps');
    });

    test('forces FlowLevel.none when isPeriod is false', () {
      final noteOnly = MensesEntry(
        date: DateTime(2026, 12, 10),
        isPeriod: false,
        flow: FlowLevel.heavy,
        note: 'Headache',
      );
      expect(noteOnly.flow, FlowLevel.none);
      expect(noteOnly.hasNote, true);
    });
  });

  group('computeCycleSummary', () {
    test('returns nulls for empty entries', () {
      final summary = computeCycleSummary(const <MensesEntry>[]);
      expect(summary.lastPeriodStart, isNull);
      expect(summary.averageCycleLength, isNull);
      expect(summary.averagePeriodDuration, isNull);
      expect(summary.estimatedNextStart, isNull);
      expect(summary.loggedPeriodDays, 0);
      expect(summary.notesCount, 0);
    });

    test('calculates averages across two cycles and ignores note-only entries', () {
      final entries = <MensesEntry>[
        MensesEntry(date: DateTime(2026, 10, 1), isPeriod: true, flow: FlowLevel.medium),
        MensesEntry(date: DateTime(2026, 10, 2), isPeriod: true, flow: FlowLevel.heavy),
        MensesEntry(date: DateTime(2026, 10, 3), isPeriod: true, flow: FlowLevel.light),
        MensesEntry(
          date: DateTime(2026, 10, 15),
          isPeriod: false,
          flow: FlowLevel.none,
          note: 'Good energy',
        ),
        MensesEntry(date: DateTime(2026, 10, 29), isPeriod: true, flow: FlowLevel.medium),
        MensesEntry(date: DateTime(2026, 10, 30), isPeriod: true, flow: FlowLevel.medium),
        MensesEntry(date: DateTime(2026, 10, 31), isPeriod: true, flow: FlowLevel.light),
      ];

      final summary = computeCycleSummary(entries);
      expect(summary.lastPeriodStart, DateTime(2026, 10, 29));
      expect(summary.averageCycleLength, 28);
      expect(summary.averagePeriodDuration, 3);
      expect(summary.estimatedNextStart, DateTime(2026, 11, 26));
      expect(summary.loggedPeriodDays, 6);
      expect(summary.notesCount, 1);
    });
  });

  group('CycleNote widget flows', () {
    testWidgets('logs a day with note, views in history, deletes and undoes', (tester) async {
      final repo = InMemoryCycleRepository();
      await tester.pumpWidget(MensesTrackerApp(repository: repo));
      await tester.pumpAndSettle();

      expect(find.text('CycleNote'), findsOneWidget);
      expect(find.text('Offline'), findsOneWidget);

      // Open editor via FAB
      await tester.tap(find.text('Log day'));
      await tester.pumpAndSettle();

      // Enter note and select Heavy chip
      await tester.tap(find.widgetWithText(ChoiceChip, 'Heavy'));
      await tester.enterText(find.byType(TextField), 'Day 1 cramps');
      await tester.tap(find.text('Save locally'));
      await tester.pumpAndSettle();

      // Saved note appears on the selected day card (scroll down on compact test viewport)
      await tester.scrollUntilVisible(
        find.text('Menses • Heavy'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Menses • Heavy'), findsOneWidget);
      expect(find.text('Day 1 cramps'), findsOneWidget);

      // Switch to History tab
      await tester.tap(find.text('History'));
      await tester.pumpAndSettle();

      expect(find.text('Day 1 cramps'), findsOneWidget);

      // Delete entry and undo
      await tester.tap(find.byTooltip('Delete entry'));
      await tester.pumpAndSettle();
      expect(find.text('Day 1 cramps'), findsNothing);
      expect(find.text('Undo'), findsOneWidget);

      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();
      expect(find.text('Day 1 cramps'), findsOneWidget);
    });

    testWidgets('prevents saving an empty note-only day', (tester) async {
      final repo = InMemoryCycleRepository();
      await tester.pumpWidget(MensesTrackerApp(repository: repo));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Log day'));
      await tester.pumpAndSettle();

      await tester.tap(find.byType(Switch));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Save locally'));
      await tester.pumpAndSettle();

      expect(
        find.text('Turn on Menses day or add a note before saving.'),
        findsOneWidget,
      );
    });
  });
}
