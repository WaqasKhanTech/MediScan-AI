import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';

import 'app/app.dart';
import 'core/database/database_helper.dart';
import 'core/database/medicine_seeder.dart';

Future<void> main() async {
  // Initialize Flutter before accessing plugins.
  WidgetsFlutterBinding.ensureInitialized();

  // Insert fictional sample data only in debug mode.
  if (kDebugMode) {
    try {
      final db = await DatabaseHelper.instance.database;

      await MedicineSeeder.seed(db);

      debugPrint('Development database initialized successfully.');
      debugPrint('Sample medicine seeding completed.');
    } catch (error) {
      debugPrint('Development database initialization failed: $error');
    }
  }

  // Start the application.
  runApp(const MediScanApp());
}