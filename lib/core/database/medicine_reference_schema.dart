import 'package:sqflite/sqflite.dart';

class MedicineReferenceSchema {
  static const table = 'medicine_reference_catalog';

  static const metadataTable = 'medicine_reference_metadata';

  static Future<void> create(DatabaseExecutor db) async {
    // Create medicine reference table.
    await db.execute('''
      CREATE TABLE IF NOT EXISTS $table (
        source_record_id TEXT NOT NULL PRIMARY KEY,
        brand_name TEXT NOT NULL,
        generic_name TEXT NOT NULL,
        manufacturer TEXT NOT NULL,
        product_ndc TEXT NOT NULL,
        route TEXT NOT NULL,
        listed_substances TEXT NOT NULL
      )
    ''');

    // Create catalog metadata table.
    await db.execute('''
      CREATE TABLE IF NOT EXISTS $metadataTable (
        singleton_id INTEGER NOT NULL PRIMARY KEY
          CHECK (singleton_id = 1),

        revision TEXT NOT NULL,

        record_count INTEGER NOT NULL
          CHECK (record_count > 0)
      )
    ''');
  }
}
