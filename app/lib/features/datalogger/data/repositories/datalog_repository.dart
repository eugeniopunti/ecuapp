import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../../../../core/models/connection_models.dart';
import '../../domain/models/datalog_models.dart';

class DatalogRepository {
  Database? _database;

  Future<Database> get _db async {
    final existing = _database;
    if (existing != null) return existing;

    if (Platform.isWindows || Platform.isLinux) {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
    }
    final basePath = await getDatabasesPath();
    final db = await openDatabase(
      p.join(basePath, 'eculera_datalog.db'),
      version: 1,
      onCreate: (db, _) async {
        await db.execute('''
          CREATE TABLE sessions (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            started_at INTEGER NOT NULL,
            ended_at INTEGER,
            transport TEXT NOT NULL,
            device_name TEXT NOT NULL
          )
        ''');
        await db.execute('''
          CREATE TABLE events (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            session_id INTEGER NOT NULL,
            timestamp INTEGER NOT NULL,
            sequence INTEGER NOT NULL,
            command INTEGER NOT NULL,
            raw_value INTEGER NOT NULL,
            engineering_value REAL NOT NULL,
            row_index INTEGER,
            column_index INTEGER,
            FOREIGN KEY(session_id) REFERENCES sessions(id)
          )
        ''');
        await db.execute(
          'CREATE INDEX events_session_time ON events(session_id, timestamp)',
        );
      },
    );
    _database = db;
    return db;
  }

  Future<DatalogSession> startSession(EcuConnectionInfo info) async {
    final db = await _db;
    final startedAt = DateTime.now();
    final id = await db.insert('sessions', {
      'started_at': startedAt.microsecondsSinceEpoch,
      'transport': (info.type ?? ConnectionType.mock).name,
      'device_name': info.device?.name ?? 'ECU',
    });
    return DatalogSession(
      id: id,
      startedAt: startedAt,
      transport: info.type ?? ConnectionType.mock,
      deviceName: info.device?.name ?? 'ECU',
    );
  }

  Future<void> endSession(int sessionId) async {
    final db = await _db;
    await db.update(
      'sessions',
      {'ended_at': DateTime.now().microsecondsSinceEpoch},
      where: 'id = ?',
      whereArgs: [sessionId],
    );
  }

  Future<void> insertPoints(List<DatalogPoint> points) async {
    if (points.isEmpty) return;
    final db = await _db;
    final batch = db.batch();
    for (final point in points) {
      batch.insert('events', {
        'session_id': point.sessionId,
        'timestamp': point.timestamp.microsecondsSinceEpoch,
        'sequence': point.sequence,
        'command': point.command,
        'raw_value': point.rawValue,
        'engineering_value': point.engineeringValue,
        'row_index': point.row,
        'column_index': point.column,
      });
    }
    await batch.commit(noResult: true);
  }

  Future<List<DatalogSession>> sessions() async {
    final db = await _db;
    final rows = await db.query('sessions', orderBy: 'started_at DESC');
    return rows.map(_sessionFromRow).toList();
  }

  Future<List<DatalogPoint>> points(
    int sessionId, {
    int? command,
    int limit = 10000,
  }) async {
    final db = await _db;
    final rows = await db.query(
      'events',
      where:
          command == null ? 'session_id = ?' : 'session_id = ? AND command = ?',
      whereArgs: command == null ? [sessionId] : [sessionId, command],
      orderBy: 'timestamp ASC',
      limit: limit,
    );
    return rows.map(_pointFromRow).toList();
  }

  Future<File> exportCsv(int sessionId) async {
    final values = await points(sessionId, limit: 1000000);
    final buffer = StringBuffer(
      'timestamp_iso,sequence,command_hex,raw_value,engineering_value,row,column\n',
    );
    for (final point in values) {
      buffer.writeln(
        '${point.timestamp.toIso8601String()},${point.sequence},'
        '0x${point.command.toRadixString(16).padLeft(2, '0').toUpperCase()},'
        '${point.rawValue},${point.engineeringValue},'
        '${point.row ?? ''},${point.column ?? ''}',
      );
    }
    final directory = await getTemporaryDirectory();
    final file = File(p.join(directory.path, 'eculera_session_$sessionId.csv'));
    await file.writeAsString(buffer.toString(), flush: true);
    return file;
  }

  DatalogSession _sessionFromRow(Map<String, Object?> row) {
    final transportName = row['transport'] as String;
    final transport = ConnectionType.values.firstWhere(
      (value) => value.name == transportName,
      orElse: () => ConnectionType.mock,
    );
    final ended = row['ended_at'] as int?;
    return DatalogSession(
      id: row['id'] as int,
      startedAt: DateTime.fromMicrosecondsSinceEpoch(row['started_at'] as int),
      endedAt:
          ended == null ? null : DateTime.fromMicrosecondsSinceEpoch(ended),
      transport: transport,
      deviceName: row['device_name'] as String,
    );
  }

  DatalogPoint _pointFromRow(Map<String, Object?> row) {
    return DatalogPoint(
      sessionId: row['session_id'] as int,
      timestamp: DateTime.fromMicrosecondsSinceEpoch(row['timestamp'] as int),
      sequence: row['sequence'] as int,
      command: row['command'] as int,
      rawValue: row['raw_value'] as int,
      engineeringValue: (row['engineering_value'] as num).toDouble(),
      row: row['row_index'] as int?,
      column: row['column_index'] as int?,
    );
  }
}
