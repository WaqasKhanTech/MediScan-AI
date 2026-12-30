import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:path/path.dart' show join;
import 'package:sqflite/sqflite.dart';

import 'package:mediscan_ai/core/database/database_constants.dart';
import 'package:mediscan_ai/core/database/database_helper.dart';
import 'package:mediscan_ai/core/database/medicine_seeder.dart';
import 'package:mediscan_ai/core/database/medicine_reference_schema.dart';

import 'package:mediscan_ai/features/medicine/data/medicine_label_search_index.dart';
import 'package:mediscan_ai/features/medicine/models/medicine_label_candidate.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  late String testPath;

  Database? database;

  // Create a unique database path before each test.
  setUp(() async {
    final directory = await getDatabasesPath();

    testPath = join(
      directory,
      'migration_test_'
      '${DateTime.now().microsecondsSinceEpoch}.db',
    );

    database = null;
  });

  // Close and delete only the temporary test database.
  tearDown(() async {
    final db = database;

    if (db != null && db.isOpen) {
      await db.close();
    }

    await deleteDatabase(testPath);
  });

  // Create the current database.
  Future<Database> openCurrentDatabase() async {
    final helper = DatabaseHelper.forTesting(testPath);

    database = await helper.database;

    return database!;
  }

  // Reproduce the previous version 1 medicine table.
  Future<void> createLegacyMedicinesTable(Database db) async {
    await db.execute('''
      CREATE TABLE medicines (
        id TEXT NOT NULL PRIMARY KEY,
        brand_name TEXT NOT NULL,
        generic_name TEXT NOT NULL,
        active_ingredients TEXT NOT NULL,
        company TEXT,
        category TEXT,
        uses TEXT,
        dosage_info TEXT,
        side_effects TEXT,
        warnings TEXT,
        is_verified INTEGER NOT NULL DEFAULT 0
          CHECK (is_verified IN (0, 1)),
        data_source TEXT NOT NULL
      )
    ''');
  }

  // Reproduce the previous version 2 staging table.
  Future<void> createLegacyCandidatesTable(Database db) async {
    await db.execute('''
      CREATE TABLE medicine_label_candidates (
        source_record_id TEXT NOT NULL PRIMARY KEY,

        source_name TEXT NOT NULL,

        source_market TEXT NOT NULL,

        payload_json TEXT NOT NULL,

        verification_status TEXT NOT NULL
          DEFAULT 'unreviewed'
          CHECK (verification_status = 'unreviewed'),

        clinical_use_allowed INTEGER NOT NULL
          DEFAULT 0
          CHECK (clinical_use_allowed = 0)
      )
    ''');
  }

  // Create an old database for migration testing.
  Future<Database> openLegacyDatabase(int version) async {
    database = await openDatabase(
      testPath,
      version: version,
      onCreate: (db, version) async {
        await createLegacyMedicinesTable(db);

        if (version >= 2) {
          await createLegacyCandidatesTable(db);
        }
        if (version >= 3) {
          await MedicineLabelSearchIndex.createAndBackfill(db);
        }
      },
    );

    return database!;
  }

  // Upgrade the old database using the current helper.
  Future<Database> upgradeDatabase() async {
    final oldDatabase = database;

    if (oldDatabase != null && oldDatabase.isOpen) {
      await oldDatabase.close();
    }

    database = null;

    return openCurrentDatabase();
  }

  // Create a controlled fictional candidate.
  MedicineLabelCandidate createTestCandidate() {
    return MedicineLabelCandidate.fromJson({
      'identity': {
        'brand_names': ['Example Alpha', 'Example Beta'],
        'generic_names': ['Example Ingredient'],
        'manufacturers': ['Example Company'],
      },

      'search': {
        'brand_names': ['example alpha', 'example beta'],
        'generic_names': ['example ingredient'],
        'manufacturers': ['example company'],
      },

      'label_information': {
        'indications_and_usage': null,
        'dosage_and_administration': null,
        'warnings': null,
        'adverse_reactions': null,
        'drug_interactions': null,
        'contraindications': null,
      },

      'source': {
        'name': 'openFDA',
        'market': 'US',
        'record_id': 'test-label-001',
      },

      'verification_status': 'unreviewed',

      'clinical_use_allowed': false,
    });
  }

  // Insert a candidate using the old version 2 schema.
  Future<void> insertLegacyCandidate(Database db) async {
    final candidate = createTestCandidate();

    await db.insert(
      DatabaseConstants.labelCandidatesTable,
      candidate.toDatabaseMap(),
    );
  }

  // Retrieve all existing table names.
  Future<List<String>> getTableNames(Database db) async {
    final rows = await db.query(
      'sqlite_master',
      columns: ['name'],
      where: 'type = ?',
      whereArgs: ['table'],
    );

    return rows.map((row) => row['name'] as String).toList();
  }

  group('Database Version 4 Migration Tests', () {
    // TEST 1
    testWidgets('Fresh database uses schema version 4', (tester) async {
      final db = await openCurrentDatabase();

      expect(await db.getVersion(), 4);
    });

    // TEST 2
    testWidgets('Fresh database creates all required tables', (tester) async {
      final db = await openCurrentDatabase();

      final tableNames = await getTableNames(db);

      expect(
        tableNames,
        containsAll([
          DatabaseConstants.medicinesTable,
          DatabaseConstants.labelCandidatesTable,
          MedicineLabelSearchIndex.tableName,
          MedicineReferenceSchema.table,
          MedicineReferenceSchema.metadataTable,
        ]),
      );

      final candidates = await db.query(DatabaseConstants.labelCandidatesTable);

      final searchTerms = await db.query(MedicineLabelSearchIndex.tableName);

      expect(candidates, isEmpty);
      expect(searchTerms, isEmpty);

      // Verify that the search-term index exists.
      final indexes = await db.query(
        'sqlite_master',
        columns: ['name'],
        where: 'type = ? AND name = ?',
        whereArgs: ['index', 'idx_label_search_term'],
      );

      expect(indexes.length, 1);
    });

    // TEST 3
    testWidgets('Upgrades directly from version 1 to version 4', (
      tester,
    ) async {
      final oldDb = await openLegacyDatabase(1);

      expect(await oldDb.getVersion(), 1);

      final upgradedDb = await upgradeDatabase();

      expect(await upgradedDb.getVersion(), DatabaseConstants.databaseVersion);

      final tableNames = await getTableNames(upgradedDb);

      expect(
        tableNames,
        containsAll([
          DatabaseConstants.medicinesTable,
          DatabaseConstants.labelCandidatesTable,
          MedicineLabelSearchIndex.tableName,
          MedicineReferenceSchema.table,
          MedicineReferenceSchema.metadataTable,
        ]),
      );

      final searchTerms = await upgradedDb.query(
        MedicineLabelSearchIndex.tableName,
      );

      expect(searchTerms, isEmpty);
    });

    // TEST 4
    testWidgets('Upgrades from version 2 to version 4', (tester) async {
      final oldDb = await openLegacyDatabase(2);

      expect(await oldDb.getVersion(), 2);

      final oldTables = await getTableNames(oldDb);

      expect(oldTables, isNot(contains(MedicineLabelSearchIndex.tableName)));

      final upgradedDb = await upgradeDatabase();

      expect(await upgradedDb.getVersion(), DatabaseConstants.databaseVersion);

      final newTables = await getTableNames(upgradedDb);

      expect(
        newTables,
        containsAll([
          MedicineLabelSearchIndex.tableName,
          MedicineReferenceSchema.table,
          MedicineReferenceSchema.metadataTable,
        ]),
      );
    });

    // TEST 5
    testWidgets('Preserves existing medicine records during migration', (
      tester,
    ) async {
      final oldDb = await openLegacyDatabase(1);

      await MedicineSeeder.seed(oldDb);

      final beforeMigration = await oldDb.query(
        DatabaseConstants.medicinesTable,
        orderBy: DatabaseConstants.id,
      );

      expect(beforeMigration.length, 10);

      final upgradedDb = await upgradeDatabase();

      final afterMigration = await upgradedDb.query(
        DatabaseConstants.medicinesTable,
        orderBy: DatabaseConstants.id,
      );

      expect(afterMigration.length, 10);

      expect(afterMigration, equals(beforeMigration));
    });

    // TEST 6
    testWidgets('Preserves original candidate rows during migration', (
      tester,
    ) async {
      final oldDb = await openLegacyDatabase(2);

      await insertLegacyCandidate(oldDb);

      final beforeMigration = await oldDb.query(
        DatabaseConstants.labelCandidatesTable,
      );

      expect(beforeMigration.length, 1);

      final upgradedDb = await upgradeDatabase();

      final afterMigration = await upgradedDb.query(
        DatabaseConstants.labelCandidatesTable,
      );

      expect(afterMigration.length, 1);

      expect(afterMigration, equals(beforeMigration));
    });

    // TEST 7
    testWidgets('Generates normalized search terms during migration', (
      tester,
    ) async {
      final oldDb = await openLegacyDatabase(2);

      await insertLegacyCandidate(oldDb);

      final upgradedDb = await upgradeDatabase();

      final searchTerms = await upgradedDb.query(
        MedicineLabelSearchIndex.tableName,
      );

      // Two brand names, one generic name,
      // and one manufacturer.
      expect(searchTerms.length, 4);

      final normalizedValues = searchTerms.map(
        (row) => row[MedicineLabelSearchIndex.normalizedTerm],
      );

      expect(
        normalizedValues,
        unorderedEquals([
          'example alpha',
          'example beta',
          'example ingredient',
          'example company',
        ]),
      );

      expect(
        searchTerms.every(
          (row) => row[MedicineLabelSearchIndex.recordId] == 'test-label-001',
        ),
        isTrue,
      );

      final brandTerms = searchTerms.where(
        (row) => row[MedicineLabelSearchIndex.searchField] == 'brand',
      );

      expect(brandTerms.length, 2);
    });

    // TEST 8
    testWidgets('Preserves candidate safety constraints', (tester) async {
      final db = await openCurrentDatabase();

      final validRecord = createTestCandidate().toDatabaseMap();

      await db.insert(DatabaseConstants.labelCandidatesTable, validRecord);

      // Reject clinical use approval.
      await expectLater(
        db.insert(DatabaseConstants.labelCandidatesTable, {
          ...validRecord,
          DatabaseConstants.sourceRecordId: 'test-label-002',
          DatabaseConstants.clinicalUseAllowed: 1,
        }),
        throwsA(isA<DatabaseException>()),
      );

      // Reject verified status.
      await expectLater(
        db.insert(DatabaseConstants.labelCandidatesTable, {
          ...validRecord,
          DatabaseConstants.sourceRecordId: 'test-label-003',
          DatabaseConstants.verificationStatus: 'verified',
        }),
        throwsA(isA<DatabaseException>()),
      );

      final candidates = await db.query(DatabaseConstants.labelCandidatesTable);

      expect(candidates.length, 1);

      expect(
        candidates.first[DatabaseConstants.verificationStatus],
        'unreviewed',
      );

      expect(candidates.first[DatabaseConstants.clinicalUseAllowed], 0);

      final medicines = await db.query(DatabaseConstants.medicinesTable);

      expect(medicines, isEmpty);
    });

    // TEST 9
    testWidgets('Foreign keys reject orphan search terms', (tester) async {
      final db = await openCurrentDatabase();

      // Verify that foreign key enforcement is enabled.
      final foreignKeys = await db.rawQuery('PRAGMA foreign_keys');

      expect(Sqflite.firstIntValue(foreignKeys), 1);

      await expectLater(
        db.insert(MedicineLabelSearchIndex.tableName, {
          MedicineLabelSearchIndex.recordId: 'nonexistent-label',

          MedicineLabelSearchIndex.searchField: 'brand',

          MedicineLabelSearchIndex.normalizedTerm: 'example brand',
        }),
        throwsA(isA<DatabaseException>()),
      );

      final searchTerms = await db.query(MedicineLabelSearchIndex.tableName);

      expect(searchTerms, isEmpty);
    });

    // TEST 10
    testWidgets('Deleting a candidate cascades to its search terms', (
      tester,
    ) async {
      final oldDb = await openLegacyDatabase(2);

      await insertLegacyCandidate(oldDb);

      final db = await upgradeDatabase();

      final initialTerms = await db.query(MedicineLabelSearchIndex.tableName);

      expect(initialTerms.length, 4);

      // Delete the fictional test candidate.
      final deleted = await db.delete(
        DatabaseConstants.labelCandidatesTable,
        where: '${DatabaseConstants.sourceRecordId} = ?',
        whereArgs: ['test-label-001'],
      );

      expect(deleted, 1);

      final candidates = await db.query(DatabaseConstants.labelCandidatesTable);

      final searchTerms = await db.query(MedicineLabelSearchIndex.tableName);

      expect(candidates, isEmpty);

      // Search terms should be automatically deleted.
      expect(searchTerms, isEmpty);
    });

    // TEST 11
    testWidgets(
      'Version 3 upgrade preserves medicines, labels and search terms',
      (tester) async {
        final oldDb = await openLegacyDatabase(3);
        await MedicineSeeder.seed(oldDb);
        await insertLegacyCandidate(oldDb);
        final batch = oldDb.batch();
        MedicineLabelSearchIndex.addCandidateTerms(
          batch,
          createTestCandidate(),
        );
        await batch.commit(noResult: true);

        final medicines = await oldDb.query(DatabaseConstants.medicinesTable);
        final labels = await oldDb.query(
          DatabaseConstants.labelCandidatesTable,
        );
        final terms = await oldDb.query(MedicineLabelSearchIndex.tableName);
        expect(medicines, hasLength(10));
        expect(labels, hasLength(1));
        expect(terms, hasLength(4));

        final db = await upgradeDatabase();
        expect(await db.getVersion(), 4);
        expect(
          await db.query(DatabaseConstants.medicinesTable),
          unorderedEquals(medicines),
        );
        expect(
          await db.query(DatabaseConstants.labelCandidatesTable),
          unorderedEquals(labels),
        );
        expect(
          await db.query(MedicineLabelSearchIndex.tableName),
          unorderedEquals(terms),
        );
        expect(await db.query(MedicineReferenceSchema.table), isEmpty);
        expect(await db.query(MedicineReferenceSchema.metadataTable), isEmpty);
      },
    );
  });
}
