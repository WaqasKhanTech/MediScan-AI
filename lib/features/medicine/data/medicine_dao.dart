import 'package:mediscan_ai/core/database/database_helper.dart';
import 'package:mediscan_ai/core/database/database_constants.dart';
import 'package:mediscan_ai/features/medicine/models/medicine_model.dart';

class MedicineDao {
  final DatabaseHelper _databaseHelper = DatabaseHelper.instance;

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
}