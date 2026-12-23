import 'package:mediscan_ai/core/database/database_helper.dart';
import 'package:mediscan_ai/core/database/database_constants.dart';
import 'package:mediscan_ai/features/medicine/models/medicine_model.dart';
import 'package:sqflite/sqflite.dart';

class MedicineDao {
  final DatabaseHelper _databaseHelper;

  MedicineDao({DatabaseHelper? databaseHelper})
      : _databaseHelper =
      databaseHelper ?? DatabaseHelper.instance;

  // Retrieve all medicines
  Future<List<Medicine>> getAllMedicines() async {
    final db = await _databaseHelper.database;

    final rows = await db.query(
      DatabaseConstants.medicinesTable,
      orderBy: DatabaseConstants.brandName,
    );

    return rows.map((row) {
      return Medicine.fromJson(row);
    }).toList();
  }

  // Retrieve a specific medicine by ID
  Future<Medicine?> getMedicineById(String id) async {
    final db = await _databaseHelper.database;

    final rows = await db.query(
      DatabaseConstants.medicinesTable,
      where: '${DatabaseConstants.id} = ?',
      whereArgs: [id],
      limit: 1,
    );

    if (rows.isEmpty) {
      return null;
    }

    return Medicine.fromJson(rows.first);
  }
  Future<List<Medicine>> searchMedicines(String keyword) async {
    final searchTerm = keyword.trim();

    if (searchTerm.isEmpty) {
      return [];
    }

    final db = await _databaseHelper.database;

    final escaped = searchTerm
        .replaceAll('!', '!!')
        .replaceAll('%', '!%')
        .replaceAll('_', '!_');

    final pattern = '%$escaped%';

    final rows = await db.query(
      DatabaseConstants.medicinesTable,
      where: "${DatabaseConstants.brandName} LIKE ? ESCAPE '!' OR "
          "${DatabaseConstants.genericName} LIKE ? ESCAPE '!' OR "
          "${DatabaseConstants.company} LIKE ? ESCAPE '!'",
      whereArgs: [pattern, pattern, pattern],
      orderBy: DatabaseConstants.brandName,
      limit: 50,
    );

    return rows.map((row) {
      return Medicine.fromJson(row);
    }).toList();
  }
  Map<String, Object?> _toDatabaseMap(Medicine medicine) {
    medicine.validate();

    return {
      DatabaseConstants.id: medicine.id,
      DatabaseConstants.brandName: medicine.brandName,
      DatabaseConstants.genericName: medicine.genericName,
      DatabaseConstants.activeIngredients:
      medicine.activeIngredients.join(', '),
      DatabaseConstants.company: medicine.company,
      DatabaseConstants.category: medicine.category,
      DatabaseConstants.uses: medicine.uses,
      DatabaseConstants.dosageInfo: medicine.dosageInfo,
      DatabaseConstants.sideEffects: medicine.sideEffects,
      DatabaseConstants.warnings: medicine.warnings,
      DatabaseConstants.isVerified: medicine.isVerified ? 1 : 0,
      DatabaseConstants.dataSource: medicine.dataSource,
    };
  }
  Future<void> insertMedicine(Medicine medicine) async {
    final values = _toDatabaseMap(medicine);

    final db = await _databaseHelper.database;

    await db.insert(
      DatabaseConstants.medicinesTable,
      values,
      conflictAlgorithm: ConflictAlgorithm.abort,
    );
  }
  Future<int> updateMedicine(Medicine medicine) async {
    final values = _toDatabaseMap(medicine);

    values.remove(DatabaseConstants.id);

    final db = await _databaseHelper.database;

    return await db.update(
      DatabaseConstants.medicinesTable,
      values,
      where: '${DatabaseConstants.id} = ?',
      whereArgs: [medicine.id],
      conflictAlgorithm: ConflictAlgorithm.abort,
    );
  }
  Future<int> deleteMedicine(String id) async {
    if (id.trim().isEmpty) {
      throw ArgumentError('Medicine ID cannot be empty');
    }

    final db = await _databaseHelper.database;

    return await db.delete(
      DatabaseConstants.medicinesTable,
      where: '${DatabaseConstants.id} = ?',
      whereArgs: [id],
    );
  }
}