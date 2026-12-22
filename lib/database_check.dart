import 'package:sqflite/sqflite.dart';
import 'core/database/medicine_seeder.dart';
import 'package:flutter/material.dart';

import 'app/app.dart';
import 'core/database/database_helper.dart';
import 'core/database/database_constants.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize the database
  final db = await DatabaseHelper.instance.database;

  // Check database path
  debugPrint('Database path: ${db.path}');

  // Check database version
  final version = await db.getVersion();

  debugPrint('Database version: $version');

  // Verify medicines table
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
  await MedicineSeeder.seed(db);

  debugPrint('Sample data seeding completed!');

  // Count medicine records
  final result = await db.rawQuery(
    'SELECT COUNT(*) AS total '
        'FROM ${DatabaseConstants.medicinesTable}',
  );

  debugPrint(
    "Total medicines: ${result.first['total']}",
  );

  // Start the existing MediScan AI application
  runApp(const MediScanApp());
}
