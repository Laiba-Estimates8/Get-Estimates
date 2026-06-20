import 'dart:convert';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

import '../models/error_event.dart';
import '../utils/logger.dart';

/// Local SQLite queue for error storage
class LocalQueue {
  final String appName;
  late Database _db;
  late MonitoringLogger _logger;

  static const String _tableName = 'error_queue';
  static const String _dbName = 'error_monitoring.db';

  LocalQueue({required this.appName});

  /// Initialize the database
  Future<void> init() async {
    try {
      _logger = MonitoringLogger(appName: appName);

      final databasesPath = await getDatabasesPath();
      final path = join(databasesPath, _dbName);

      _db = await openDatabase(
        path,
        version: 1,
        onCreate: _onCreate,
      );

      _logger.info('LocalQueue initialized');
    } catch (e, stackTrace) {
      _logger.error('Failed to initialize LocalQueue', error: e, stackTrace: stackTrace);
      rethrow;
    }
  }

  /// Create table on first run
  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS $_tableName (
        id TEXT PRIMARY KEY,
        message TEXT NOT NULL,
        severity TEXT NOT NULL,
        errorType TEXT NOT NULL,
        stackTrace TEXT,
        timestamp TEXT NOT NULL,
        userId TEXT,
        customData TEXT,
        context TEXT,
        isSynced INTEGER DEFAULT 0,
        createdAt TEXT NOT NULL
      )
    ''');

    // Create index for faster queries
    await db.execute('''
      CREATE INDEX idx_timestamp ON $_tableName(timestamp)
    ''');

    await db.execute('''
      CREATE INDEX idx_isSynced ON $_tableName(isSynced)
    ''');

    _logger.info('Database table created');
  }

  /// Add error to queue
  Future<void> addError(ErrorEvent error) async {
    try {
      await _db.insert(
        _tableName,
        {
          'id': error.id,
          'message': error.message,
          'severity': error.severity.toString(),
          'errorType': error.errorType,
          'stackTrace': error.stackTrace,
          'timestamp': error.timestamp.toIso8601String(),
          'userId': error.userId,
          'customData': jsonEncode(error.customData),
          'context': error.context != null ? jsonEncode(error.context) : null,
          'isSynced': 0,
          'createdAt': DateTime.now().toIso8601String(),
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );

      _logger.debug('Error added to queue', data: {'errorId': error.id});
    } catch (e, stackTrace) {
      _logger.error('Failed to add error to queue', error: e, stackTrace: stackTrace);
    }
  }

  /// Get pending errors (not synced)
  Future<List<ErrorEvent>> getPendingErrors({int limit = 50}) async {
    try {
      final maps = await _db.query(
        _tableName,
        where: 'isSynced = ?',
        whereArgs: [0],
        limit: limit,
        orderBy: 'timestamp ASC',
      );

      return maps.map(_mapToErrorEvent).toList();
    } catch (e, stackTrace) {
      _logger.error('Failed to get pending errors', error: e, stackTrace: stackTrace);
      return [];
    }
  }

  /// Get count of pending errors
  Future<int> getPendingErrorCount() async {
    try {
      final count = await _db.rawQueryNumEntries(
        _tableName,
        where: 'isSynced = ?',
        whereArgs: [0],
      );
      return count;
    } catch (e, stackTrace) {
      _logger.error('Failed to get pending error count', error: e, stackTrace: stackTrace);
      return 0;
    }
  }

  /// Get total error count
  Future<int> getTotalErrorCount() async {
    try {
      final count = await _db.rawQueryNumEntries(_tableName);
      return count;
    } catch (e, stackTrace) {
      _logger.error('Failed to get total error count', error: e, stackTrace: stackTrace);
      return 0;
    }
  }

  /// Mark errors as synced
  Future<void> markErrorsAsSynced(List<String> errorIds) async {
    try {
      final placeholders = List.filled(errorIds.length, '?').join(',');
      await _db.update(
        _tableName,
        {'isSynced': 1},
        where: 'id IN ($placeholders)',
        whereArgs: errorIds,
      );

      _logger.debug('Errors marked as synced', data: {'count': errorIds.length});
    } catch (e, stackTrace) {
      _logger.error('Failed to mark errors as synced', error: e, stackTrace: stackTrace);
    }
  }

  /// Delete errors older than given duration
  Future<void> deleteErrorsOlderThan(Duration duration) async {
    try {
      final cutoffDate = DateTime.now().subtract(duration);
      await _db.delete(
        _tableName,
        where: 'timestamp < ?',
        whereArgs: [cutoffDate.toIso8601String()],
      );

      _logger.info('Old errors deleted');
    } catch (e, stackTrace) {
      _logger.error('Failed to delete old errors', error: e, stackTrace: stackTrace);
    }
  }

  /// Clear all errors
  Future<void> clearAll() async {
    try {
      await _db.delete(_tableName);
      _logger.info('All errors cleared');
    } catch (e, stackTrace) {
      _logger.error('Failed to clear errors', error: e, stackTrace: stackTrace);
    }
  }

  /// Map database row to ErrorEvent
  ErrorEvent _mapToErrorEvent(Map<String, dynamic> map) {
    return ErrorEvent(
      id: map['id'] as String,
      message: map['message'] as String,
      severity: map['severity'] as String,
      errorType: map['errorType'] as String,
      stackTrace: map['stackTrace'] as String? ?? '',
      timestamp: DateTime.parse(map['timestamp'] as String),
      userId: map['userId'] as String?,
      customData: map['customData'] != null
          ? jsonDecode(map['customData'] as String) as Map<String, dynamic>
          : {},
      context: map['context'] != null
          ? jsonDecode(map['context'] as String) as Map<String, dynamic>
          : null,
      isSynced: (map['isSynced'] as int) == 1,
    );
  }

  /// Close database connection
  Future<void> close() async {
    try {
      await _db.close();
      _logger.info('LocalQueue closed');
    } catch (e, stackTrace) {
      _logger.error('Failed to close LocalQueue', error: e, stackTrace: stackTrace);
    }
  }
}
