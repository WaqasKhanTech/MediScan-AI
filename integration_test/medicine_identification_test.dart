import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import 'package:mediscan_ai/core/database/database_helper.dart';
import 'package:mediscan_ai/core/database/medicine_seeder.dart';

import 'package:mediscan_ai/features/medicine/data/medicine_dao.dart';
import 'package:mediscan_ai/features/medicine/data/medicine_repository.dart';

import 'package:mediscan_ai/features/scan/models/medicine_identification_match.dart';
import 'package:mediscan_ai/features/scan/services/medicine_candidate_extractor.dart';
import 'package:mediscan_ai/features/scan/services/medicine_identification_service.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  late Database database;

  late MedicineIdentificationService identificationService;

  const extractor = MedicineCandidateExtractor();

  // ================= TEST DATABASE SETUP =================

  setUp(() async {
    final directory = await getDatabasesPath();

    final testPath = join(
      directory,
      'identification_test_'
      '${DateTime.now().microsecondsSinceEpoch}.db',
    );

    final helper = DatabaseHelper.forTesting(testPath);

    database = await helper.database;

    addTearDown(() async {
      await database.close();
      await deleteDatabase(testPath);
    });

    // Populate isolated database with fictional sample records.
    await MedicineSeeder.seed(database);

    final dao = MedicineDao(databaseHelper: helper);

    final repository = MedicineRepository(medicineDao: dao);

    identificationService = MedicineIdentificationService(
      loadMedicines: repository.getAllMedicines,
    );
  });

  // ================= INTEGRATION TESTS =================

  group('SQLite Medicine Identification', () {
    // TEST 1: Exact brand name identification.
    testWidgets('Finds exact brand name in SQLite', (tester) async {
      final candidates = extractor.extract(['DEMO MEDICINE 03']);

      final results = await identificationService.identify(
        candidates.nameCandidates,
      );

      expect(results, isNotEmpty);

      expect(results.first.medicine.id, 'demo-03');

      expect(results.first.isExact, isTrue);

      expect(results.first.similarity, 1.0);

      expect(results.first.matchedField, MedicineNameField.brand);
    });

    // TEST 2: Exact generic name identification.
    testWidgets('Finds exact generic name in SQLite', (tester) async {
      final candidates = extractor.extract(['DEMO GENERIC 05']);

      final results = await identificationService.identify(
        candidates.nameCandidates,
      );

      expect(results, isNotEmpty);

      expect(results.first.medicine.id, 'demo-05');

      expect(results.first.isExact, isTrue);

      expect(results.first.matchedField, MedicineNameField.generic);
    });

    // TEST 3: Fuzzy medicine name matching.
    testWidgets('Returns fuzzy SQLite suggestions', (tester) async {
      final candidates = extractor.extract(['DEMO MED1CINE 03']);

      final results = await identificationService.identify(
        candidates.nameCandidates,
      );

      expect(results, isNotEmpty);

      expect(results.first.medicine.id, 'demo-03');

      expect(results.first.isExact, isFalse);

      expect(results.first.similarity, greaterThan(0.8));
    });

    // TEST 4: Unknown medicine.
    testWidgets('Returns no match for unrelated text', (tester) async {
      final candidates = extractor.extract(['XYZABC QWERTY']);

      final results = await identificationService.identify(
        candidates.nameCandidates,
      );

      expect(results, isEmpty);
    });

    // TEST 5: Preserve unverified database status.
    testWidgets('Preserves sample data verification status', (tester) async {
      final candidates = extractor.extract(['DEMO MEDICINE 03']);

      final results = await identificationService.identify(
        candidates.nameCandidates,
      );

      expect(results, isNotEmpty);

      expect(results.first.medicine.isVerified, isFalse);

      expect(results.first.medicine.dataSource, 'Sample Dataset');
    });
  });
}
