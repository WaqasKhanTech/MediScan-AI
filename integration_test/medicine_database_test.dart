import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import 'package:mediscan_ai/core/database/database_helper.dart';
import 'package:mediscan_ai/core/database/database_constants.dart';
import 'package:mediscan_ai/core/database/medicine_seeder.dart';
import 'package:mediscan_ai/core/errors/app_exception.dart';
import 'package:mediscan_ai/features/medicine/data/medicine_dao.dart';
import 'package:mediscan_ai/features/medicine/data/medicine_repository.dart';
import 'package:mediscan_ai/features/medicine/models/medicine_model.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  late Database database;
  late MedicineDao medicineDao;

  // Reusable fictional medicine for testing.
  const testMedicine = Medicine(
    id: 'test-001',
    brandName: 'Test Medicine',
    genericName: 'Test Generic',
    activeIngredients: ['Fictional Ingredient'],
    company: 'Test Company',
    category: 'Test Category',
    uses: 'Testing only',
    dosageInfo: 'Not applicable',
    sideEffects: 'Not evaluated',
    warnings: 'Fictional data. Not for medical use.',
    expiryInfo: 'Check packaging',
    isVerified: false,
    dataSource: 'Test Dataset',
  );

  // Create an isolated database before every test.
  setUp(() async {
    final directory = await getDatabasesPath();

    final testPath = join(
      directory,
      'mediscan_test_${DateTime.now().microsecondsSinceEpoch}.db',
    );

    final helper = DatabaseHelper.forTesting(testPath);

    database = await helper.database;

    addTearDown(() async {
      await database.close();
      await deleteDatabase(testPath);
    });

    medicineDao = MedicineDao(databaseHelper: helper);
  });

  group('Medicine Database Tests', () {
    // TEST 1: Database initialization
    testWidgets('Database initializes successfully', (tester) async {
      expect(database.isOpen, isTrue);

      final tables = await database.query(
        'sqlite_master',
        where: 'type = ? AND name = ?',
        whereArgs: ['table', DatabaseConstants.medicinesTable],
      );

      expect(tables.length, 1);

      final medicines = await medicineDao.getAllMedicines();

      expect(medicines, isEmpty);
    });

    // TEST 2: Database seeding
    testWidgets('Seeding inserts 10 records without duplicates', (
      tester,
    ) async {
      await MedicineSeeder.seed(database);

      expect((await medicineDao.getAllMedicines()).length, 10);

      await MedicineSeeder.seed(database);

      final medicines = await medicineDao.getAllMedicines();

      expect(medicines.length, 10);

      expect(medicines.every((medicine) => !medicine.isVerified), isTrue);
    });

    // TEST 3: Search and ID lookup
    testWidgets('Search and ID lookup return correct results', (tester) async {
      await MedicineSeeder.seed(database);

      final results = await medicineDao.searchMedicines('Demo Generic 05');

      expect(results.length, 1);
      expect(results.first.id, 'demo-05');

      final medicine = await medicineDao.getMedicineById('demo-05');

      expect(medicine, isNotNull);
      expect(medicine?.brandName, 'Demo Medicine 05');

      final missing = await medicineDao.getMedicineById('nonexistent-id');

      expect(missing, isNull);

      expect(await medicineDao.searchMedicines('   '), isEmpty);
    });

    // TEST 4: Insert medicine
    testWidgets('Insert medicine successfully', (tester) async {
      await medicineDao.insertMedicine(testMedicine);

      final result = await medicineDao.getMedicineById(testMedicine.id);

      expect(result, isNotNull);
      expect(result?.brandName, testMedicine.brandName);
      expect(result?.genericName, testMedicine.genericName);
      expect(result?.company, testMedicine.company);
      expect(result?.activeIngredients, testMedicine.activeIngredients);
      expect(result?.isVerified, isFalse);
      expect(result?.dataSource, 'Test Dataset');

      final medicines = await medicineDao.getAllMedicines();

      expect(medicines.length, 1);
    });

    // TEST 5: Update medicine
    testWidgets('Update existing medicine successfully', (tester) async {
      await medicineDao.insertMedicine(testMedicine);

      final updatedMedicine = testMedicine.copyWith(
        brandName: 'Updated Test Medicine',
        company: 'Updated Company',
      );

      final updatedRows = await medicineDao.updateMedicine(updatedMedicine);

      expect(updatedRows, 1);

      final result = await medicineDao.getMedicineById(testMedicine.id);

      expect(result?.brandName, 'Updated Test Medicine');
      expect(result?.company, 'Updated Company');
      expect(result?.id, testMedicine.id);

      // Updating a missing record must not insert it.
      final missingRows = await medicineDao.updateMedicine(
        testMedicine.copyWith(id: 'missing-id'),
      );

      expect(missingRows, 0);
      expect(await medicineDao.getMedicineById('missing-id'), isNull);
    });

    // TEST 6: Delete medicine
    testWidgets('Delete existing medicine successfully', (tester) async {
      await medicineDao.insertMedicine(testMedicine);

      final deletedRows = await medicineDao.deleteMedicine(testMedicine.id);

      expect(deletedRows, 1);

      final result = await medicineDao.getMedicineById(testMedicine.id);

      expect(result, isNull);
      expect(await medicineDao.getAllMedicines(), isEmpty);

      // Deleting an already missing record.
      expect(await medicineDao.deleteMedicine(testMedicine.id), 0);
    });

    // TEST 7: Duplicate ID prevention
    testWidgets('Duplicate medicine ID is rejected', (tester) async {
      await medicineDao.insertMedicine(testMedicine);

      await expectLater(
        medicineDao.insertMedicine(
          testMedicine.copyWith(brandName: 'Duplicate Test Medicine'),
        ),
        throwsA(isA<DatabaseException>()),
      );

      final medicines = await medicineDao.getAllMedicines();

      expect(medicines.length, 1);
      expect(medicines.first.brandName, testMedicine.brandName);
    });

    // TEST 8: Invalid data validation
    testWidgets('Invalid medicine data is rejected', (tester) async {
      final invalidMedicines = [
        testMedicine.copyWith(id: ''),
        testMedicine.copyWith(brandName: ''),
        testMedicine.copyWith(genericName: ''),
        testMedicine.copyWith(activeIngredients: []),
      ];

      for (final medicine in invalidMedicines) {
        await expectLater(
          medicineDao.insertMedicine(medicine),
          throwsA(isA<ValidationException>()),
        );
      }

      await expectLater(medicineDao.deleteMedicine('   '), throwsArgumentError);

      expect(await medicineDao.getAllMedicines(), isEmpty);
    });

    // TEST 9: SQL wildcard handling
    testWidgets('Search treats wildcard characters as literal text', (
      tester,
    ) async {
      await MedicineSeeder.seed(database);

      final specialMedicine = testMedicine.copyWith(
        brandName: "Test 100%_! O'Example",
      );

      await medicineDao.insertMedicine(specialMedicine);

      for (final keyword in ['%', '_', '!', "O'Example"]) {
        final results = await medicineDao.searchMedicines(keyword);

        expect(results.length, 1);
        expect(results.first.id, testMedicine.id);
      }

      expect(await medicineDao.searchMedicines('Unknown Medicine'), isEmpty);
    });

    // TEST 10: Repository integration
    testWidgets('Repository retrieves medicines through the DAO', (
      tester,
    ) async {
      await MedicineSeeder.seed(database);

      final repository = MedicineRepository(medicineDao: medicineDao);

      final medicines = await repository.getAllMedicines();

      expect(medicines.length, 10);

      final medicine = await repository.getMedicineById('demo-03');

      expect(medicine, isNotNull);
      expect(medicine?.brandName, 'Demo Medicine 03');

      final results = await repository.searchMedicines('Demo Generic 05');

      expect(results.length, 1);
      expect(results.first.id, 'demo-05');
    });
  });
}
