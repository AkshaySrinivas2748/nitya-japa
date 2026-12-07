import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import '../../../domain/models/daily_japa_log.dart';
import '../../../domain/models/japa_preset.dart';
import '../../../domain/models/japa_type.dart';

class CountDb {
  static const String _dbName = 'count_local.db';
  static const int _dbVersion = 1;

  static const String tableJapaTypes = 'japa_types';
  static const String tableDailyJapaLogs = 'daily_japa_logs';

  Database? _db;

  Future<Database> get database async {
    if (_db != null && _db!.isOpen) return _db!;
    _db = await _initDatabase();
    return _db!;
  }

  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, _dbName);

    return openDatabase(
      path,
      version: _dbVersion,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON;');
      },
      onCreate: createTables,
    );
  }

  Future<void> createTables(Database db, int version) async {
    await db.execute('''
      CREATE TABLE $tableJapaTypes (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL UNIQUE,
        mantra_text TEXT,
        beads_per_mala INTEGER NOT NULL DEFAULT 108,
        has_pradakshine INTEGER NOT NULL DEFAULT 0,
        is_active INTEGER NOT NULL DEFAULT 1,
        created_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE $tableDailyJapaLogs (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        japa_type_id INTEGER NOT NULL,
        log_date TEXT NOT NULL,
        japa_count INTEGER NOT NULL DEFAULT 0,
        mala_count INTEGER NOT NULL DEFAULT 0,
        pradakshine_count INTEGER DEFAULT NULL,
        notes TEXT,
        updated_at TEXT NOT NULL,
        FOREIGN KEY (japa_type_id) REFERENCES $tableJapaTypes (id) ON DELETE CASCADE,
        UNIQUE (japa_type_id, log_date)
      )
    ''');

    await db.execute('''
      CREATE INDEX idx_daily_japa_logs_date
      ON $tableDailyJapaLogs (log_date, japa_type_id)
    ''');
  }

  /// Formats a [DateTime] into `'YYYY-MM-DD'` for consistent SQLite sorting.
  static String formatLogDate(DateTime date) {
    final year = date.year.toString().padLeft(4, '0');
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '$year-$month-$day';
  }

  /// Adds a new Japa type and returns the created [JapaType] with its `id`.
  Future<JapaType> addJapaType({
    required String name,
    Map<String, String>? localizedMantras,
    String? mantraText,
    int beadsPerMala = 108,
    bool hasPradakshine = false,
  }) async {
    final db = await database;
    final now = DateTime.now();

    final resolvedMantras = <String, String>{};
    if (localizedMantras != null) {
      localizedMantras.forEach((code, text) {
        final key = code.trim();
        final val = text.trim();
        if (key.isNotEmpty && val.isNotEmpty) {
          resolvedMantras[key] = val;
        }
      });
    }

    final plainMantra = mantraText?.trim();
    if (plainMantra != null && plainMantra.isNotEmpty) {
      resolvedMantras.putIfAbsent('en', () => plainMantra);
    }

    final japaType = JapaType(
      name: name.trim(),
      localizedMantras: resolvedMantras,
      beadsPerMala: beadsPerMala,
      hasPradakshine: hasPradakshine,
      isActive: true,
      createdAt: now,
    );

    final id = await db.insert(
      tableJapaTypes,
      japaType.toMap(),
      conflictAlgorithm: ConflictAlgorithm.abort,
    );

    return japaType.copyWith(id: id);
  }

  /// Returns all active Japa types ordered by name.
  Future<List<JapaType>> getJapaTypes({bool includeInactive = false}) async {
    final db = await database;
    final rows = await db.query(
      tableJapaTypes,
      where: includeInactive ? null : 'is_active = ?',
      whereArgs: includeInactive ? null : [1],
      orderBy: 'name ASC',
    );
    return rows.map(JapaType.fromMap).toList();
  }

  /// Increments day-specific Japa count (and optional Pradakshine count)
  /// and returns the updated [DailyJapaLog] for that Japa type and date.
  Future<DailyJapaLog> addJapaCount({
    required int japaTypeId,
    required DateTime date,
    required int japaDelta,
    int? pradakshineDelta,
    String? notes,
  }) async {
    final db = await database;
    final logDate = formatLogDate(date);
    final now = DateTime.now().toIso8601String();

    return db.transaction((txn) async {
      final typeRows = await txn.query(
        tableJapaTypes,
        columns: ['beads_per_mala', 'has_pradakshine'],
        where: 'id = ?',
        whereArgs: [japaTypeId],
        limit: 1,
      );

      if (typeRows.isEmpty) {
        throw ArgumentError('Japa type with id $japaTypeId does not exist.');
      }

      final beadsPerMala = (typeRows.first['beads_per_mala'] as int?) ?? 108;
      final hasPradakshine = (typeRows.first['has_pradakshine'] as int?) == 1;
      final divisor = beadsPerMala > 0 ? beadsPerMala : 108;

      final initialPradakshine =
          pradakshineDelta ?? (hasPradakshine ? 0 : null);

      await txn.rawInsert(
        '''
        INSERT INTO $tableDailyJapaLogs (
          japa_type_id,
          log_date,
          japa_count,
          mala_count,
          pradakshine_count,
          notes,
          updated_at
        )
        VALUES (?, ?, ?, ?, ?, ?, ?)
        ON CONFLICT(japa_type_id, log_date) DO UPDATE SET
          japa_count = japa_count + excluded.japa_count,
          mala_count = (japa_count + excluded.japa_count) / ?,
          pradakshine_count = CASE
            WHEN excluded.pradakshine_count IS NULL THEN pradakshine_count
            ELSE COALESCE(pradakshine_count, 0) + excluded.pradakshine_count
          END,
          notes = COALESCE(excluded.notes, notes),
          updated_at = excluded.updated_at
      ''',
        [
          japaTypeId,
          logDate,
          japaDelta,
          japaDelta ~/ divisor,
          initialPradakshine,
          notes,
          now,
          divisor,
        ],
      );

      final updatedRows = await txn.rawQuery(
        '''
        SELECT
          l.*,
          t.name AS japa_name,
          t.mantra_text,
          t.beads_per_mala,
          t.has_pradakshine
        FROM $tableDailyJapaLogs l
        INNER JOIN $tableJapaTypes t ON t.id = l.japa_type_id
        WHERE l.japa_type_id = ? AND l.log_date = ?
        LIMIT 1
      ''',
        [japaTypeId, logDate],
      );

      return DailyJapaLog.fromMap(updatedRows.first);
    });
  }

  /// Sets exact day-specific counts and returns the updated [DailyJapaLog].
  Future<DailyJapaLog> setDailyJapaLog({
    required int japaTypeId,
    required DateTime date,
    required int japaCount,
    int? pradakshineCount,
    String? notes,
  }) async {
    final db = await database;
    final logDate = formatLogDate(date);
    final now = DateTime.now().toIso8601String();

    return db.transaction((txn) async {
      final typeRows = await txn.query(
        tableJapaTypes,
        columns: ['beads_per_mala'],
        where: 'id = ?',
        whereArgs: [japaTypeId],
        limit: 1,
      );

      if (typeRows.isEmpty) {
        throw ArgumentError('Japa type with id $japaTypeId does not exist.');
      }

      final beadsPerMala = (typeRows.first['beads_per_mala'] as int?) ?? 108;
      final malaCount = beadsPerMala > 0 ? japaCount ~/ beadsPerMala : 0;

      await txn.rawInsert(
        '''
        INSERT INTO $tableDailyJapaLogs (
          japa_type_id,
          log_date,
          japa_count,
          mala_count,
          pradakshine_count,
          notes,
          updated_at
        )
        VALUES (?, ?, ?, ?, ?, ?, ?)
        ON CONFLICT(japa_type_id, log_date) DO UPDATE SET
          japa_count = excluded.japa_count,
          mala_count = excluded.mala_count,
          pradakshine_count = excluded.pradakshine_count,
          notes = excluded.notes,
          updated_at = excluded.updated_at
      ''',
        [
          japaTypeId,
          logDate,
          japaCount,
          malaCount,
          pradakshineCount,
          notes,
          now,
        ],
      );

      final updatedRows = await txn.rawQuery(
        '''
        SELECT
          l.*,
          t.name AS japa_name,
          t.mantra_text,
          t.beads_per_mala,
          t.has_pradakshine
        FROM $tableDailyJapaLogs l
        INNER JOIN $tableJapaTypes t ON t.id = l.japa_type_id
        WHERE l.japa_type_id = ? AND l.log_date = ?
        LIMIT 1
      ''',
        [japaTypeId, logDate],
      );

      return DailyJapaLog.fromMap(updatedRows.first);
    });
  }

  /// Fetches all [DailyJapaLog] entries for a given [date] with Japa details.
  Future<List<DailyJapaLog>> getLogsForDate(DateTime date) async {
    final db = await database;
    final logDate = formatLogDate(date);

    final rows = await db.rawQuery(
      '''
      SELECT
        l.*,
        t.name AS japa_name,
        t.mantra_text,
        t.beads_per_mala,
        t.has_pradakshine
      FROM $tableDailyJapaLogs l
      INNER JOIN $tableJapaTypes t ON t.id = l.japa_type_id
      WHERE l.log_date = ?
      ORDER BY t.name ASC
    ''',
      [logDate],
    );

    return rows.map(DailyJapaLog.fromMap).toList();
  }

  /// Fetches historical [DailyJapaLog] entries joined with [JapaType] details,
  /// ordered newest-first (`log_date DESC, t.name ASC`).
  Future<List<DailyJapaLog>> getLogHistory({
    int? japaTypeId,
    DateTime? startDate,
    DateTime? endDate,
    int? limit,
  }) async {
    final db = await database;
    final whereClauses = <String>[];
    final whereArgs = <Object?>[];

    if (japaTypeId != null) {
      whereClauses.add('l.japa_type_id = ?');
      whereArgs.add(japaTypeId);
    }
    if (startDate != null) {
      whereClauses.add('l.log_date >= ?');
      whereArgs.add(formatLogDate(startDate));
    }
    if (endDate != null) {
      whereClauses.add('l.log_date <= ?');
      whereArgs.add(formatLogDate(endDate));
    }

    final whereSql = whereClauses.isEmpty
        ? ''
        : 'WHERE ${whereClauses.join(' AND ')}';
    final limitSql = limit != null ? 'LIMIT ?' : '';
    if (limit != null) {
      whereArgs.add(limit);
    }

    final rows = await db.rawQuery('''
    SELECT
      l.*,
      t.name AS japa_name,
      t.mantra_text,
      t.beads_per_mala,
      t.has_pradakshine
    FROM $tableDailyJapaLogs l
    INNER JOIN $tableJapaTypes t ON t.id = l.japa_type_id
    $whereSql
    ORDER BY l.log_date DESC, t.name ASC
    $limitSql
  ''', whereArgs);

    return rows.map(DailyJapaLog.fromMap).toList();
  }

  /// Deletes a specific daily log entry by its row `id`.
  Future<void> deleteDailyLog(int id) async {
    final db = await database;
    await db.delete(tableDailyJapaLogs, where: 'id = ?', whereArgs: [id]);
  }

  /// Updates an existing [JapaType] row in SQLite and returns the updated model.
  Future<JapaType> updateJapaType(JapaType japaType) async {
    if (japaType.id == null) {
      throw ArgumentError('Cannot update a JapaType without an id.');
    }

    final db = await database;
    await db.update(
      tableJapaTypes,
      japaType.toMap(),
      where: 'id = ?',
      whereArgs: [japaType.id],
    );

    final rows = await db.query(
      tableJapaTypes,
      where: 'id = ?',
      whereArgs: [japaType.id],
      limit: 1,
    );

    return JapaType.fromMap(rows.first);
  }

  // Inside CountDb:

  Future<String> getDatabaseFilePath() async {
    final dbPath = await getDatabasesPath();
    return join(dbPath, _dbName);
  }

  Future<void> closeDatabase() async {
    final current = _db;
    _db = null;
    if (current != null && current.isOpen) {
      await current.close();
    }
  }

  /// Flushes WAL changes (if active), closes the DB, and returns the `.db` [File].
  Future<File> prepareDatabaseExportFile() async {
    final db = await database;
    // Ensures WAL frames are flushed into the main SQLite file when using WAL mode.
    await db.rawQuery('PRAGMA wal_checkpoint(TRUNCATE);');
    await closeDatabase();

    final path = await getDatabaseFilePath();
    final file = File(path);
    if (!await file.exists()) {
      throw StateError('Database file does not exist at $path');
    }

    // Reopen so the app remains ready immediately if the user cancels sharing.
    _db = await _initDatabase();
    return file;
  }

  /// Restores `count_local.db` from [backupFilePath] and reopens the database.
  Future<void> restoreDatabaseFromFile(String backupFilePath) async {
    final sourceFile = File(backupFilePath);
    if (!await sourceFile.exists()) {
      throw ArgumentError(
        'Selected backup file does not exist: $backupFilePath',
      );
    }

    // Validate SQLite header ("SQLite format 3\0") before overwriting live data.
    final bytes = await sourceFile
        .openRead(0, 16)
        .fold<List<int>>(<int>[], (acc, chunk) => acc..addAll(chunk));
    const sqliteHeader = 'SQLite format 3\x00';
    final header = String.fromCharCodes(bytes);
    if (bytes.length < 16 || header != sqliteHeader) {
      throw FormatException('Selected file is not a valid SQLite database.');
    }

    await closeDatabase();

    final targetPath = await getDatabaseFilePath();
    // Remove leftover WAL/SHM sidecar files so stale pages do not mix with restored DB.
    for (final suffix in const ['-wal', '-shm', '-journal']) {
      final sidecar = File('$targetPath$suffix');
      if (await sidecar.exists()) {
        await sidecar.delete();
      }
    }

    await sourceFile.copy(targetPath);
    _db = await _initDatabase();
  }

  // Inside CountDb:

  // Inside CountDb:
  Future<int> addJapaPresets(
    List<DefaultJapaPreset> presets, {
    String languageCode = 'en',
  }) async {
    final db = await database;
    final now = DateTime.now().toIso8601String();
    int addedCount = 0;

    await db.transaction((txn) async {
      for (final preset in presets) {
        final cleanedMantras = <String, String>{
          for (final entry in preset.localizedMantras.entries)
            if (entry.key.trim().isNotEmpty && entry.value.trim().isNotEmpty)
              entry.key.trim(): entry.value.trim(),
        };

        final encodedMantra = cleanedMantras.isNotEmpty
            ? jsonEncode(cleanedMantras)
            : preset.mantraForLocale(languageCode).trim();

        final rowId = await txn.insert(tableJapaTypes, {
          'name': preset.name.trim(),
          'mantra_text': encodedMantra.isEmpty ? null : encodedMantra,
          'beads_per_mala': preset.beadsPerMala,
          'has_pradakshine': preset.hasPradakshine ? 1 : 0,
          'is_active': 1,
          'created_at': now,
        }, conflictAlgorithm: ConflictAlgorithm.ignore);
        if (rowId > 0) {
          addedCount++;
        }
      }
    });

    return addedCount;
  }

  Future<List<DailyJapaLog>> getAllLogs() async {
    final db = await database;
    final rows = await db.query(
      tableDailyJapaLogs,
      orderBy: 'log_date DESC, updated_at DESC, id DESC',
    );
    return rows.map(DailyJapaLog.fromMap).toList();
  }
}
