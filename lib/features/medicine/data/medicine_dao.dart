import 'package:mediscan_ai/core/database/database_helper.dart';
import 'package:mediscan_ai/core/database/database_constants.dart';
import 'package:mediscan_ai/features/medicine/models/medicine_model.dart';

class MedicineDao {
  final DatabaseHelper _databaseHelper = DatabaseHelper.instance;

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
}