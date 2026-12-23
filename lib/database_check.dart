import 'features/medicine/data/medicine_repository.dart';
import 'package:sqflite/sqflite.dart';
import 'package:flutter/material.dart';
import 'app/app.dart';
import 'core/database/database_helper.dart';
import 'core/database/database_constants.dart';
import 'core/database/medicine_seeder.dart';
import 'features/medicine/data/medicine_dao.dart';
import 'features/medicine/models/medicine_model.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // 1. Initialize database
  final db = await DatabaseHelper.instance.database;

  // 2. Check database path
  debugPrint('Database path: ${db.path}');

  // 3. Check database version
  final version = await db.getVersion();
  debugPrint('Database version: $version');

  // 4. Verify medicines table
  final tables = await db.query(
    'sqlite_master',
    columns: ['name'],
    where: 'type = ? AND name = ?',
    whereArgs: [
      'table',
      DatabaseConstants.medicinesTable,
    ],
  );

  if (tables.isEmpty) {
    throw StateError('Medicines table was not found.');
  }

  debugPrint('Medicines table exists!');

  // 5. Seed sample data
  await MedicineSeeder.seed(db);

  debugPrint('Sample data seeding completed!');

  // 6. Count medicine records
  final result = await db.rawQuery(
    'SELECT COUNT(*) AS total '
        'FROM ${DatabaseConstants.medicinesTable}',
  );

  debugPrint("Total medicines: ${result.first['total']}");

  // 7. Test Medicine DAO (NEW CODE)
  final medicineDao = MedicineDao();

  final medicines = await medicineDao.getAllMedicines();

  for (final medicine in medicines) {
    debugPrint(medicine.brandName);
  }

  debugPrint('DAO returned ${medicines.length} medicines');
  // Test an existing medicine
  final foundMedicine = await medicineDao.getMedicineById('demo-03');

  if (foundMedicine != null) {
    debugPrint('Medicine found: ${foundMedicine.brandName}');
    debugPrint('Generic name: ${foundMedicine.genericName}');
    debugPrint('Medicine ID: ${foundMedicine.id}');
  } else {
    debugPrint('Medicine not found');
  }

// Test a medicine that does not exist
  final missingMedicine = await medicineDao.getMedicineById('demo-99');

  if (missingMedicine == null) {
    debugPrint('Missing medicine test passed!');
  }
  // Test Medicine Search
  final searchTests = {
    'Medicine 03': 1,
    'Generic 05': 1,
    'Demo Company': 10,
    'demo medicine 07': 1,
    'Unknown Medicine': 0,
    '': 0,
    '%': 0,
  };

  for (final test in searchTests.entries) {
    final results = await medicineDao.searchMedicines(test.key);

    debugPrint(
      'Search "${test.key}": ${results.length} results',
    );

    if (results.length != test.value) {
      throw StateError('Search test failed: ${test.key}');
    }
  }

  debugPrint('All medicine search checks passed!');
  // Create a fictional medicine for insertion testing
  final testId =
      'dao-test-${DateTime.now().microsecondsSinceEpoch}';

  final testMedicine = Medicine(
    id: testId,
    brandName: 'DAO Insert Test',
    genericName: 'Fictional Generic',
    activeIngredients: ['Fictional Ingredient'],
    company: 'DAO Test Company',
    category: 'Test Category',
    uses: 'Testing only',
    dosageInfo: 'Not applicable',
    sideEffects: 'Not evaluated',
    warnings: 'Fictional data. Not for medical use.',
    expiryInfo: 'Check packaging',
    isVerified: false,
    dataSource: 'Sample Dataset',
  );

// Insert the medicine
  await medicineDao.insertMedicine(testMedicine);

  try {
    debugPrint('Medicine inserted successfully!');

    // Retrieve the newly inserted record
    final savedMedicine =
    await medicineDao.getMedicineById(testId);

    if (savedMedicine == null ||
        savedMedicine.brandName != testMedicine.brandName ||
        savedMedicine.isVerified) {
      throw StateError('Medicine insertion test failed');
    }

    debugPrint('Saved medicine: ${savedMedicine.brandName}');
    debugPrint('Medicine insertion test passed!');
    // Test medicine update
    final updatedMedicine = testMedicine.copyWith(
      brandName: 'DAO Updated Test',
      company: 'Updated DAO Test Company',
    );

// Update the existing record
    final affectedRows =
    await medicineDao.updateMedicine(updatedMedicine);

    debugPrint('Updated rows: $affectedRows');

// Retrieve the updated medicine
    final changedMedicine =
    await medicineDao.getMedicineById(testId);

    if (affectedRows != 1 ||
        changedMedicine == null ||
        changedMedicine.brandName != updatedMedicine.brandName ||
        changedMedicine.company != updatedMedicine.company) {
      throw StateError('Medicine update test failed');
    }

    debugPrint('Updated name: ${changedMedicine.brandName}');
    debugPrint('Updated company: ${changedMedicine.company}');
    debugPrint('Medicine update test passed!');

// Test a nonexistent record
    final missingUpdateCount = await medicineDao.updateMedicine(
      updatedMedicine.copyWith(id: '$testId-missing'),
    );

    if (missingUpdateCount != 0) {
      throw StateError('Missing medicine update test failed');
    }

    debugPrint('Missing medicine update test passed!');
    // Test medicine deletion
    final deletedRows = await medicineDao.deleteMedicine(testId);

    debugPrint('Deleted rows: $deletedRows');

// Try to retrieve the deleted medicine
    final deletedMedicine =
    await medicineDao.getMedicineById(testId);

    if (deletedRows != 1 || deletedMedicine != null) {
      throw StateError('Medicine deletion test failed');
    }

    debugPrint('Medicine deletion test passed!');

// Try deleting the same medicine again
    final missingDeleteCount =
    await medicineDao.deleteMedicine(testId);

    if (missingDeleteCount != 0) {
      throw StateError('Missing medicine deletion test failed');
    }

    debugPrint('Missing medicine deletion test passed!');
  } finally {
    await medicineDao.deleteMedicine(testId);

    debugPrint('Temporary test cleanup completed.');
  }
  final remainingMedicines =
  await medicineDao.getAllMedicines();

  debugPrint(
    'Final medicine count: ${remainingMedicines.length}',
  );

  if (remainingMedicines.length != 10) {
    throw StateError('Unexpected medicine record count');
  }

  debugPrint('All Medicine DAO checks passed!');
  // Test Medicine Repository
  final repository = MedicineRepository();

// Test retrieving all medicines
  final repositoryMedicines =
  await repository.getAllMedicines();

  if (repositoryMedicines.length != 10) {
    throw StateError('Repository get all test failed');
  }

  debugPrint(
    'Repository returned ${repositoryMedicines.length} medicines',
  );

// Test retrieving medicine by ID
  final repositoryMedicine =
  await repository.getMedicineById('demo-03');

  if (repositoryMedicine?.id != 'demo-03') {
    throw StateError('Repository ID test failed');
  }

  debugPrint(
    'Repository medicine: ${repositoryMedicine?.brandName}',
  );

// Test medicine search
  final repositorySearch =
  await repository.searchMedicines('Generic 05');

  if (repositorySearch.length != 1 ||
      repositorySearch.first.id != 'demo-05') {
    throw StateError('Repository search test failed');
  }

  debugPrint(
    'Repository search found ${repositorySearch.length} medicine',
  );

  debugPrint('All Medicine Repository checks passed!');

  // 8. Start MediScan AI
  runApp(const MediScanApp());
}