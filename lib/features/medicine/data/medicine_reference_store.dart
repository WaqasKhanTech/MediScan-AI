import 'package:flutter/services.dart';
import 'package:sqflite/sqflite.dart';

import '../../../core/database/database_helper.dart';
import '../../../core/database/medicine_reference_schema.dart';
import '../models/medicine_model.dart';
import '../models/medicine_reference_catalog.dart';

class MedicineReferenceStore {
  static const assetPath = 'assets/catalog/openfda_us_reference.json';
  final DatabaseHelper _databaseHelper;

  MedicineReferenceStore({DatabaseHelper? databaseHelper})
    : _databaseHelper = databaseHelper ?? DatabaseHelper.instance;

  /// Validate the entire bundled catalog before replacing any stored records.
  /// The revision and records are committed together, including on upgrades.
  Future<void> initialize({String? jsonContent}) async {
    final content = jsonContent ?? await rootBundle.loadString(assetPath);
    final catalog = MedicineReferenceCatalog.fromJson(content);
    final db = await _databaseHelper.database;
    await db.transaction((txn) async {
      final metadata = await txn.query(MedicineReferenceSchema.metadataTable);
      final count = Sqflite.firstIntValue(
        await txn.rawQuery(
          'SELECT COUNT(*) FROM ${MedicineReferenceSchema.table}',
        ),
      );
      if (metadata.isNotEmpty &&
          metadata.first['revision'] == catalog.revision &&
          metadata.first['record_count'] == catalog.records.length &&
          count == catalog.records.length) {
        return;
      }

      await txn.delete(MedicineReferenceSchema.table);
      await txn.delete(MedicineReferenceSchema.metadataTable);
      final batch = txn.batch();
      for (final record in catalog.records) {
        batch.insert(
          MedicineReferenceSchema.table,
          record.toRow(),
          conflictAlgorithm: ConflictAlgorithm.abort,
        );
      }
      await batch.commit(noResult: true);
      await txn.insert(MedicineReferenceSchema.metadataTable, {
        'singleton_id': 1,
        'revision': catalog.revision,
        'record_count': catalog.records.length,
      });
    });
  }

  Future<List<Medicine>> getAllMedicines() async {
    final db = await _databaseHelper.database;
    final rows = await db.query(
      MedicineReferenceSchema.table,
      orderBy: 'brand_name, source_record_id',
    );
    return rows
        .map((row) => MedicineReference.fromRow(row).toMedicine())
        .toList();
  }

  Future<List<Medicine>> searchMedicines(String query) async {
    final term = query.trim();
    if (term.isEmpty) return [];
    final escaped = term
        .replaceAll('!', '!!')
        .replaceAll('%', '!%')
        .replaceAll('_', '!_');
    final pattern = '%$escaped%';
    final db = await _databaseHelper.database;
    final rows = await db.query(
      MedicineReferenceSchema.table,
      where:
          "brand_name LIKE ? ESCAPE '!' OR generic_name LIKE ? ESCAPE '!' "
          "OR manufacturer LIKE ? ESCAPE '!' OR product_ndc LIKE ? ESCAPE '!'",
      whereArgs: [pattern, pattern, pattern, pattern],
      orderBy: 'brand_name, source_record_id',
      limit: 50,
    );
    return rows
        .map((row) => MedicineReference.fromRow(row).toMedicine())
        .toList();
  }
}
