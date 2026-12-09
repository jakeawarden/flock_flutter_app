import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../models.dart';

/// SQLite persistence for checklists and their observations.
class DbHelper {
  DbHelper._();
  static final DbHelper instance = DbHelper._();

  Database? _db;

  Future<Database> get database async => _db ??= await _open();

  Future<Database> _open() async {
    final path = p.join(await getDatabasesPath(), 'flock.db');
    return openDatabase(
      path,
      version: 1,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE checklists (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            submission_id TEXT NOT NULL,
            user_id TEXT NOT NULL,
            location TEXT NOT NULL,
            latitude REAL,
            longitude REAL,
            date TEXT NOT NULL,
            source TEXT NOT NULL DEFAULT 'manual',
            comments TEXT NOT NULL DEFAULT ''
          )
        ''');
        await db.execute('''
          CREATE TABLE observations (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            checklist_id INTEGER NOT NULL
              REFERENCES checklists(id) ON DELETE CASCADE,
            common_name TEXT NOT NULL,
            scientific_name TEXT NOT NULL DEFAULT '',
            count INTEGER NOT NULL DEFAULT 1
          )
        ''');
        await db.execute(
            'CREATE UNIQUE INDEX idx_checklist_unique ON checklists(user_id, submission_id)');
        await db.execute(
            'CREATE INDEX idx_obs_checklist ON observations(checklist_id)');
        await db.execute(
            'CREATE INDEX idx_obs_name ON observations(common_name)');
      },
    );
  }

  /// All checklists (newest first) for [userId], with observations attached.
  Future<List<Checklist>> getChecklists(String userId) async {
    final db = await database;
    final rows = await db.query(
      'checklists',
      where: 'user_id = ?',
      whereArgs: [userId],
      orderBy: 'date DESC, id DESC',
    );
    final obsRows = await db.rawQuery('''
      SELECT o.* FROM observations o
      JOIN checklists c ON c.id = o.checklist_id
      WHERE c.user_id = ?
      ORDER BY o.count DESC
    ''', [userId]);

    final byChecklist = <int, List<Observation>>{};
    for (final r in obsRows) {
      final id = r['checklist_id'] as int;
      byChecklist.putIfAbsent(id, () => []).add(Observation.fromMap(r));
    }
    return rows
        .map((r) => Checklist.fromMap(r, byChecklist[r['id'] as int] ?? []))
        .toList();
  }

  /// Inserts checklists, skipping any whose submission id is already stored
  /// for this user. Returns how many were actually added.
  Future<int> importChecklists(String userId, List<Checklist> list) async {
    final db = await database;
    final existing = (await db.query(
      'checklists',
      columns: ['submission_id'],
      where: 'user_id = ?',
      whereArgs: [userId],
    ))
        .map((r) => r['submission_id'] as String)
        .toSet();

    var added = 0;
    await db.transaction((txn) async {
      for (final c in list) {
        if (existing.contains(c.submissionId)) continue;
        final id = await txn.insert('checklists', c.toMap());
        final batch = txn.batch();
        for (final o in c.observations) {
          batch.insert('observations', o.toMap(id));
        }
        await batch.commit(noResult: true);
        existing.add(c.submissionId);
        added++;
      }
    });
    return added;
  }

  Future<void> deleteChecklist(int id) async {
    final db = await database;
    await db.delete('checklists', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> deleteAllForUser(String userId) async {
    final db = await database;
    await db.delete('checklists', where: 'user_id = ?', whereArgs: [userId]);
  }
}
