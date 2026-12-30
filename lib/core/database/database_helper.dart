import 'package:flutter/foundation.dart';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import 'package:mediscan_ai/core/errors/app_exception.dart';

import '../../features/medicine/data/medicine_label_search_index.dart';
import 'database_constants.dart';
import 'medicine_reference_schema.dart';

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

      final path = _testDatabasePath ?? join(directory, databaseName);

      return await openDatabase(
        path,
        version: DatabaseConstants.databaseVersion,
        onConfigure: (db) async {
          await db.execute('PRAGMA foreign_keys = ON');
        },
        onCreate: _createDatabase,
        onUpgrade: _upgradeDatabase,
        onDowngrade: onDatabaseVersionChangeError,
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

  // Create all required tables for a fresh installation
  Future<void> _createDatabase(Database db, int version) async {
    await _createMedicinesTable(db);

    if (version >= 2) {
      await _createLabelCandidatesTable(db);
    }

    if (version >= 3) {
      await MedicineLabelSearchIndex.createAndBackfill(db);
    }

    if (version >= 4) {
      await MedicineReferenceSchema.create(db);
    }
  }

  // Upgrade an existing database safely
  Future<void> _upgradeDatabase(
    Database db,
    int oldVersion,
    int newVersion,
  ) async {
    if (oldVersion < 2 && newVersion >= 2) {
      await _createLabelCandidatesTable(db);
    }

    if (oldVersion < 3 && newVersion >= 3) {
      await MedicineLabelSearchIndex.createAndBackfill(db);
    }

    if (oldVersion < 4 && newVersion >= 4) {
      await MedicineReferenceSchema.create(db);
    }
  }

  // Existing medicine table
  Future<void> _createMedicinesTable(Database db) async {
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

  // New staging table for unreviewed labeling records
  Future<void> _createLabelCandidatesTable(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS
      ${DatabaseConstants.labelCandidatesTable} (
        ${DatabaseConstants.sourceRecordId}
          TEXT NOT NULL PRIMARY KEY,

        ${DatabaseConstants.sourceName}
          TEXT NOT NULL,

        ${DatabaseConstants.sourceMarket}
          TEXT NOT NULL,

        ${DatabaseConstants.payloadJson}
          TEXT NOT NULL,

        ${DatabaseConstants.verificationStatus}
          TEXT NOT NULL DEFAULT 'unreviewed'
          CHECK (
            ${DatabaseConstants.verificationStatus}
            = 'unreviewed'
          ),

        ${DatabaseConstants.clinicalUseAllowed}
          INTEGER NOT NULL DEFAULT 0
          CHECK (
            ${DatabaseConstants.clinicalUseAllowed} = 0
          )
      )
    ''');
  }
}
