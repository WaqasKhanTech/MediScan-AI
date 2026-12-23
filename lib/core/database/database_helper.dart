import 'package:flutter/foundation.dart';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import 'package:mediscan_ai/core/errors/app_exception.dart';

import 'database_constants.dart';

class DatabaseHelper {
  final String? _testDatabasePath;

// Normal application constructor
  DatabaseHelper._() : _testDatabasePath = null;

// Constructor for automated database testing
  @visibleForTesting
  DatabaseHelper.forTesting(String databasePath)
      : _testDatabasePath = databasePath;

  // Singleton instance
  static final DatabaseHelper instance = DatabaseHelper._();

  // Cached database initialization
  Future<Database>? _databaseFuture;

  // Database getter
  Future<Database> get database {
    return _databaseFuture ??= _initializeDatabase();
  }

  // Initialize the SQLite database
  Future<Database> _initializeDatabase() async {
    try {
      final directory = await getDatabasesPath();

      final databaseName = kDebugMode
          ? 'debug_${DatabaseConstants.databaseName}'
          : 'release_${DatabaseConstants.databaseName}';

      final path = _testDatabasePath ??
          join(directory, databaseName);

      return await openDatabase(
        path,
        version: DatabaseConstants.databaseVersion,
        onCreate: _createDatabase,
      );
    } catch (error) {
      _databaseFuture = null;

      throw LocalDatabaseException(
        'Failed to initialize the database.',
        code: 'DB_INIT_FAILED',
        cause: error,
      );
    }
  }

  // Create database tables
  Future<void> _createDatabase(Database db, int version) async {
    await db.execute('''
      CREATE TABLE ${DatabaseConstants.medicinesTable} (
        ${DatabaseConstants.id} TEXT NOT NULL PRIMARY KEY,
        ${DatabaseConstants.brandName} TEXT NOT NULL,
        ${DatabaseConstants.genericName} TEXT NOT NULL,
        ${DatabaseConstants.activeIngredients} TEXT NOT NULL,
        ${DatabaseConstants.company} TEXT,
        ${DatabaseConstants.category} TEXT,
        ${DatabaseConstants.uses} TEXT,
        ${DatabaseConstants.dosageInfo} TEXT,
        ${DatabaseConstants.sideEffects} TEXT,
        ${DatabaseConstants.warnings} TEXT,
        ${DatabaseConstants.isVerified} INTEGER NOT NULL DEFAULT 0
          CHECK (${DatabaseConstants.isVerified} IN (0, 1)),
        ${DatabaseConstants.dataSource} TEXT NOT NULL
      )
    ''');
  }
}
