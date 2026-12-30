import 'package:sqflite/sqflite.dart';

import 'database_constants.dart';

class MedicineSeeder {
  MedicineSeeder._();

  static Future<void> seed(Database db) async {
    final batch = db.batch();

    for (int i = 1; i <= 10; i++) {
      final number = i.toString().padLeft(2, '0');

      batch.insert(
        DatabaseConstants.medicinesTable,
        {
          DatabaseConstants.id: 'demo-$number',
          DatabaseConstants.brandName: 'Demo Medicine $number',
          DatabaseConstants.genericName: 'Demo Generic $number',
          DatabaseConstants.activeIngredients: 'Fictional Ingredient $number',
          DatabaseConstants.company: 'Demo Company',
          DatabaseConstants.category: 'Test Category',
          DatabaseConstants.uses: 'Testing only',
          DatabaseConstants.dosageInfo: 'Not applicable',
          DatabaseConstants.sideEffects: 'Not evaluated',
          DatabaseConstants.warnings: 'Fictional data. Not for medical use.',
          DatabaseConstants.isVerified: 0,
          DatabaseConstants.dataSource: 'Sample Dataset',
        },
        conflictAlgorithm: ConflictAlgorithm.ignore,
      );
    }

    await batch.commit(noResult: true);
  }
}
