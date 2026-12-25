import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:path/path.dart' show join;
import 'package:sqflite/sqflite.dart';

import 'package:mediscan_ai/core/database/database_constants.dart';
import 'package:mediscan_ai/core/database/database_helper.dart';

import 'package:mediscan_ai/features/medicine/data/medicine_label_candidate_dao.dart';
import 'package:mediscan_ai/features/medicine/data/medicine_label_importer.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  late Database database;
  late MedicineLabelImporter importer;
  late MedicineLabelCandidateDao dao;
  late String testPath;

  // Create fictional medicine label records for testing.
  Map<String, dynamic> createRecord({
    required String id,
    required String brand,
    required String generic,
    required String manufacturer,
  }) {
    return {
      'identity': {
        'brand_names': [brand],
        'generic_names': [generic],
        'manufacturers': [manufacturer],
      },
      'search': {
        'brand_names': [brand.toLowerCase()],
        'generic_names': [generic.toLowerCase()],
        'manufacturers': [manufacturer.toLowerCase()],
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

  // Convert test records into the expected dataset format.
  String createDataset(List<Map<String, dynamic>> records) {
    return jsonEncode({
      'schema_version': 1,
      'source_file': 'openfda_targeted_raw.json',
      'record_count': records.length,
      'records': records,
    });
  }

  // Insert controlled test records.
  Future<void> seedCandidates() async {
    final records = [
      createRecord(
        id: 'label-001',
        brand: 'Example Alpha',
        generic: 'Ingredient Alpha',
        manufacturer: 'Example Labs',
      ),
      createRecord(
        id: 'label-002',
        brand: 'Example Beta',
        generic: 'Ingredient Alpha',
        manufacturer: 'Example Labs',
      ),
      createRecord(
        id: 'label-003',
        brand: 'Demo Gamma',
        generic: 'Ingredient Gamma',
        manufacturer: 'Demo Pharma',
      ),
    ];

    await importer.importJson(createDataset(records));
  }

  // Create a fresh database before every test.
  setUp(() async {
    final directory = await getDatabasesPath();

    testPath = join(
      directory,
      'label_dao_test_'
      '${DateTime.now().microsecondsSinceEpoch}.db',
    );

    final helper = DatabaseHelper.forTesting(testPath);

    database = await helper.database;

    importer = MedicineLabelImporter(databaseHelper: helper);

    dao = MedicineLabelCandidateDao(databaseHelper: helper);
  });

  // Remove the temporary database after every test.
  tearDown(() async {
    await database.close();
    await deleteDatabase(testPath);
  });

  group('Medicine Label Candidate DAO Tests', () {
    setUp(() async {
      await seedCandidates();
    });

    // TEST 1
    testWidgets('Retrieves all medicine label candidates', (tester) async {
      final records = await dao.getAllCandidates();

      expect(records.length, 3);

      expect(
        records.map((candidate) => candidate.sourceRecordId),
        orderedEquals(['label-001', 'label-002', 'label-003']),
      );
    });

    // TEST 2
    testWidgets('Retrieves candidate by source record ID', (tester) async {
      final candidate = await dao.getCandidateById('label-001');

      expect(candidate, isNotNull);

      expect(candidate!.sourceRecordId, 'label-001');

      expect(candidate.brandNames, contains('Example Alpha'));
    });

    // TEST 3
    testWidgets('Searches candidates by brand name', (tester) async {
      final results = await dao.searchCandidates('Example Alpha');

      expect(results.length, 1);

      expect(results.first.sourceRecordId, 'label-001');
    });

    // TEST 4
    testWidgets('Searches candidates by generic name', (tester) async {
      final results = await dao.searchCandidates('Ingredient Alpha');

      expect(results.length, 2);

      expect(
        results.map((candidate) => candidate.sourceRecordId),
        unorderedEquals(['label-001', 'label-002']),
      );
    });

    // TEST 5
    testWidgets('Searches candidates by manufacturer', (tester) async {
      final results = await dao.searchCandidates('Example Labs');

      expect(results.length, 2);

      expect(
        results.map((candidate) => candidate.sourceRecordId),
        unorderedEquals(['label-001', 'label-002']),
      );
    });

    // TEST 6
    testWidgets('Supports partial name matching', (tester) async {
      final results = await dao.searchCandidates('Gamma');

      expect(results.length, 1);

      expect(results.first.sourceRecordId, 'label-003');
    });

    // TEST 7
    testWidgets('Supports case-insensitive search', (tester) async {
      final results = await dao.searchCandidates('EXAMPLE BETA');

      expect(results.length, 1);

      expect(results.first.sourceRecordId, 'label-002');
    });

    // TEST 8
    testWidgets('Normalizes extra whitespace', (tester) async {
      final results = await dao.searchCandidates('   Example     Alpha   ');

      expect(results.length, 1);

      expect(results.first.sourceRecordId, 'label-001');
    });

    // TEST 9
    testWidgets('Returns null for an unknown source ID', (tester) async {
      final candidate = await dao.getCandidateById('unknown-record-id');

      expect(candidate, isNull);

      final emptyId = await dao.getCandidateById('');

      expect(emptyId, isNull);
    });

    // TEST 10
    testWidgets('Handles empty and unknown search queries', (tester) async {
      final emptyResults = await dao.searchCandidates('');

      final whitespaceResults = await dao.searchCandidates('   ');

      final unknownResults = await dao.searchCandidates('Nonexistent Medicine');

      expect(emptyResults, isEmpty);
      expect(whitespaceResults, isEmpty);
      expect(unknownResults, isEmpty);
    });

    // TEST 11
    testWidgets('Returns the correct candidate count', (tester) async {
      final count = await dao.getCandidateCount();

      expect(count, 3);
    });

    // TEST 12
    testWidgets('Candidate queries do not modify medicine records', (
      tester,
    ) async {
      // Add a fictional sentinel record to the
      // main medicine table.
      await database.insert(DatabaseConstants.medicinesTable, {
        DatabaseConstants.id: 'test-medicine-001',
        DatabaseConstants.brandName: 'Test Medicine',
        DatabaseConstants.genericName: 'Test Generic',
        DatabaseConstants.activeIngredients: '["Test Ingredient"]',
        DatabaseConstants.isVerified: 0,
        DatabaseConstants.dataSource: 'test-fixture',
      });

      final before = await database.query(DatabaseConstants.medicinesTable);

      await dao.getAllCandidates();

      await dao.getCandidateById('label-001');

      await dao.searchCandidates('Example');

      await dao.getCandidateCount();

      final after = await database.query(DatabaseConstants.medicinesTable);

      expect(after.length, 1);

      expect(after, equals(before));
    });

    // TEST 13
    testWidgets('Preserves unreviewed candidate safety status', (tester) async {
      final records = await dao.getAllCandidates();

      expect(records.length, 3);

      for (final candidate in records) {
        expect(candidate.verificationStatus, 'unreviewed');

        expect(candidate.clinicalUseAllowed, isFalse);

        expect(candidate.sourceName, 'openFDA');

        expect(candidate.sourceMarket, 'US');
      }
    });
  });

  // TEST 14
  // This test uses an empty temporary database.
  testWidgets('Handles an empty candidate database correctly', (tester) async {
    final records = await dao.getAllCandidates();

    final count = await dao.getCandidateCount();

    final results = await dao.searchCandidates('Example');

    final candidate = await dao.getCandidateById('label-001');

    expect(records, isEmpty);
    expect(count, 0);
    expect(results, isEmpty);
    expect(candidate, isNull);
  });
}
