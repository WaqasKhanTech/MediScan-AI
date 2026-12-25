import 'package:mediscan_ai/features/medicine/data/medicine_label_search_index.dart';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:path/path.dart' show join;
import 'package:sqflite/sqflite.dart';

import 'package:mediscan_ai/core/database/database_constants.dart';
import 'package:mediscan_ai/core/database/database_helper.dart';

import 'package:mediscan_ai/features/medicine/data/medicine_label_importer.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  late Database database;
  late MedicineLabelImporter importer;
  late String testPath;

  Map<String, dynamic> createRecord(
    String id, {
    String brand = 'Example Brand',
  }) {
    return {
      'identity': {
        'brand_names': [brand],
        'generic_names': ['Example Ingredient'],
        'manufacturers': ['Example Company'],
      },
      'search': {
        'brand_names': [brand.toLowerCase()],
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
      'source': {'name': 'openFDA', 'market': 'US', 'record_id': id},
      'verification_status': 'unreviewed',
      'clinical_use_allowed': false,
    };
  }

  String createDataset(
    List<Map<String, dynamic>> records, {
    String sourceFile = 'openfda_targeted_raw.json',
  }) {
    return jsonEncode({
      'schema_version': 1,
      'source_file': sourceFile,
      'record_count': records.length,
      'records': records,
    });
  }

  setUp(() async {
    final directory = await getDatabasesPath();

    testPath = join(
      directory,
      'label_import_test_'
      '${DateTime.now().microsecondsSinceEpoch}.db',
    );

    final helper = DatabaseHelper.forTesting(testPath);

    database = await helper.database;

    importer = MedicineLabelImporter(databaseHelper: helper);
  });

  tearDown(() async {
    await database.close();
    await deleteDatabase(testPath);
  });

  group('Medicine Label Importer Tests', () {
    testWidgets('Rolls back candidate and search term writes on conflict', (
      tester,
    ) async {
      await importer.importJson(createDataset([createRecord('label-001')]));

      final originalTerms = await database.query(
        MedicineLabelSearchIndex.tableName,
      );

      expect(originalTerms.length, 3);

      final conflictingContent = createDataset([
        createRecord('label-002'),
        createRecord('label-001', brand: 'Changed Example Brand'),
      ]);

      await expectLater(
        importer.importJson(conflictingContent),
        throwsA(isA<StateError>()),
      );

      final candidates = await database.query(
        DatabaseConstants.labelCandidatesTable,
      );

      final searchTerms = await database.query(
        MedicineLabelSearchIndex.tableName,
      );

      expect(candidates.length, 1);
      expect(searchTerms.length, 3);

      expect(candidates.first[DatabaseConstants.sourceRecordId], 'label-001');

      expect(
        searchTerms.every(
          (row) => row[MedicineLabelSearchIndex.recordId] == 'label-001',
        ),
        isTrue,
      );
    });
    testWidgets('Synchronizes search terms and repairs missing terms', (
      tester,
    ) async {
      final content = createDataset([createRecord('label-001')]);

      final firstResult = await importer.importJson(content);

      expect(firstResult.insertedRecords, 1);

      final initialTerms = await database.query(
        MedicineLabelSearchIndex.tableName,
      );

      expect(initialTerms.length, 3);

      // Simulate missing derived search terms
      // in our temporary testing database.
      await database.delete(
        MedicineLabelSearchIndex.tableName,
        where: '${MedicineLabelSearchIndex.recordId} = ?',
        whereArgs: ['label-001'],
      );

      final missingTerms = await database.query(
        MedicineLabelSearchIndex.tableName,
      );

      expect(missingTerms, isEmpty);

      // Reimport the identical candidate.
      final secondResult = await importer.importJson(content);

      expect(secondResult.insertedRecords, 0);
      expect(secondResult.skippedRecords, 1);

      final restoredTerms = await database.query(
        MedicineLabelSearchIndex.tableName,
      );

      expect(restoredTerms.length, 3);

      final candidates = await database.query(
        DatabaseConstants.labelCandidatesTable,
      );

      expect(candidates.length, 1);

      // Another import must not create duplicate terms.
      await importer.importJson(content);

      final finalTerms = await database.query(
        MedicineLabelSearchIndex.tableName,
      );

      expect(finalTerms.length, 3);
    });
    testWidgets('Rolls back conflicting expanded dataset imports', (
      tester,
    ) async {
      // Insert one original record.
      await importer.importJson(createDataset([createRecord('label-001')]));

      // Expanded dataset includes a new record
      // and a changed existing record.
      final expandedContent = createDataset([
        createRecord('label-002'),
        createRecord('label-001', brand: 'Changed Example Brand'),
      ], sourceFile: 'openfda_expanded_raw.json');

      await expectLater(
        importer.importJson(expandedContent),
        throwsA(isA<StateError>()),
      );

      final rows = await database.query(DatabaseConstants.labelCandidatesTable);

      expect(rows.length, 1);

      expect(rows.first[DatabaseConstants.sourceRecordId], 'label-001');
    });
    testWidgets('Rejects unsupported dataset source filenames', (tester) async {
      final content = createDataset([
        createRecord('label-001'),
      ], sourceFile: 'unknown_dataset.json');

      await expectLater(
        importer.importJson(content),
        throwsA(isA<FormatException>()),
      );

      final rows = await database.query(DatabaseConstants.labelCandidatesTable);

      expect(rows, isEmpty);
    });
    testWidgets('Accepts expanded dataset without duplicating records', (
      tester,
    ) async {
      // Import the original dataset.
      await importer.importJson(createDataset([createRecord('label-001')]));

      // Import an expanded dataset containing an
      // existing record and a new record.
      final expandedContent = createDataset([
        createRecord('label-001'),
        createRecord('label-002'),
      ], sourceFile: 'openfda_expanded_raw.json');

      final result = await importer.importJson(expandedContent);

      expect(result.totalRecords, 2);
      expect(result.insertedRecords, 1);
      expect(result.skippedRecords, 1);

      final rows = await database.query(DatabaseConstants.labelCandidatesTable);

      expect(rows.length, 2);
    });

    testWidgets('Imports valid labeling records', (tester) async {
      final content = createDataset([
        createRecord('label-001'),
        createRecord('label-002'),
      ]);

      final result = await importer.importJson(content);

      expect(result.totalRecords, 2);
      expect(result.insertedRecords, 2);
      expect(result.skippedRecords, 0);

      final rows = await database.query(DatabaseConstants.labelCandidatesTable);

      expect(rows.length, 2);

      // The main medicines table must remain unchanged.
      final medicines = await database.query(DatabaseConstants.medicinesTable);

      expect(medicines, isEmpty);
    });

    testWidgets('Repeated imports do not create duplicates', (tester) async {
      final content = createDataset([
        createRecord('label-001'),
        createRecord('label-002'),
      ]);

      await importer.importJson(content);

      final result = await importer.importJson(content);

      expect(result.insertedRecords, 0);
      expect(result.skippedRecords, 2);

      final rows = await database.query(DatabaseConstants.labelCandidatesTable);

      expect(rows.length, 2);
    });

    testWidgets('Rejects repeated IDs in incoming dataset', (tester) async {
      final content = createDataset([
        createRecord('label-001'),
        createRecord('label-001'),
      ]);

      await expectLater(
        importer.importJson(content),
        throwsA(isA<FormatException>()),
      );

      final rows = await database.query(DatabaseConstants.labelCandidatesTable);

      expect(rows, isEmpty);
    });

    testWidgets('Rejects invalid clinical use status', (tester) async {
      final invalid = createRecord('label-002');

      invalid['clinical_use_allowed'] = true;

      final content = createDataset([createRecord('label-001'), invalid]);

      await expectLater(
        importer.importJson(content),
        throwsA(isA<FormatException>()),
      );

      final rows = await database.query(DatabaseConstants.labelCandidatesTable);

      expect(rows, isEmpty);
    });

    testWidgets('Rolls back import when existing record conflicts', (
      tester,
    ) async {
      await importer.importJson(createDataset([createRecord('label-001')]));

      final conflictingContent = createDataset([
        createRecord('label-002'),
        createRecord('label-001', brand: 'Different Example Brand'),
      ]);

      await expectLater(
        importer.importJson(conflictingContent),
        throwsA(isA<StateError>()),
      );

      final rows = await database.query(DatabaseConstants.labelCandidatesTable);

      expect(rows.length, 1);

      expect(rows.first[DatabaseConstants.sourceRecordId], 'label-001');
    });
  });
}
