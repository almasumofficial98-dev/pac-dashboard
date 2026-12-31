import '../models/menses_entry.dart';

/// Contract for local-only persistence of menstrual date & note entries.
abstract class CycleRepository {
  Future<List<MensesEntry>> getAllEntries();
  Future<MensesEntry?> getEntryByDate(DateTime date);
  Future<void> upsertEntry(MensesEntry entry);
  Future<void> deleteEntryByDate(DateTime date);
  Future<void> deleteAllEntries();
}
