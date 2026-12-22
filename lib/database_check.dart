import 'package:sqflite/sqflite.dart';
import 'package:flutter/material.dart';

import 'app/app.dart';
import 'core/database/database_helper.dart';
import 'core/database/database_constants.dart';
import 'core/database/medicine_seeder.dart';
import 'features/medicine/data/medicine_dao.dart';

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

  // 8. Start MediScan AI
  runApp(const MediScanApp());
}