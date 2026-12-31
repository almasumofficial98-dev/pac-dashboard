import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../models/menses_entry.dart';
import 'cycle_repository.dart';

/// On-device SQLite implementation of [CycleRepository].
///
/// All records stay strictly inside the app's private Android database file.
class SqliteCycleRepository implements CycleRepository {
  SqliteCycleRepository({this.databaseName = 'menses_tracker_local.db'});

  static const String _tableEntries = 'entries';
  static const int _dbVersion = 1;

  final String databaseName;
  Database? _database;

  Future<Database> _getDb() async {
    final existing = _database;
    if (existing != null) return existing;

    final dbPath = p.join(await getDatabasesPath(), databaseName);
    final opened = await openDatabase(
      dbPath,
      version: _dbVersion,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE $_tableEntries (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            date_key TEXT NOT NULL UNIQUE,
            is_period INTEGER NOT NULL DEFAULT 1,
            flow TEXT NOT NULL DEFAULT 'medium',
            note TEXT NOT NULL DEFAULT '',
            updated_at TEXT NOT NULL
          )
        ''');
      },
    );
    _database = opened;
    return opened;
  }

  @override
  Future<List<MensesEntry>> getAllEntries() async {
    final db = await _getDb();
    final rows = await db.query(
      _tableEntries,
      orderBy: 'date_key DESC',
    );
    return rows.map(MensesEntry.fromMap).toList();
  }

  @override
  Future<MensesEntry?> getEntryByDate(DateTime date) async {
    final db = await _getDb();
    final rows = await db.query(
      _tableEntries,
      where: 'date_key = ?',
      whereArgs: <Object>[formatDateKey(date)],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return MensesEntry.fromMap(rows.first);
  }

  @override
  Future<void> upsertEntry(MensesEntry entry) async {
    final db = await _getDb();
    await db.insert(
      _tableEntries,
      entry.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<void> deleteEntryByDate(DateTime date) async {
    final db = await _getDb();
    await db.delete(
      _tableEntries,
      where: 'date_key = ?',
      whereArgs: <Object>[formatDateKey(date)],
    );
  }

  @override
  Future<void> deleteAllEntries() async {
    final db = await _getDb();
    await db.delete(_tableEntries);
  }
}
