import '../models/medicine_model.dart';
import 'medicine_dao.dart';

class MedicineRepository {
  final MedicineDao _medicineDao;

  MedicineRepository({MedicineDao? medicineDao})
      : _medicineDao = medicineDao ?? MedicineDao();

  // Retrieve all medicines
  Future<List<Medicine>> getAllMedicines() {
    return _medicineDao.getAllMedicines();
  }

  // Retrieve medicine by ID
  Future<Medicine?> getMedicineById(String id) {
    return _medicineDao.getMedicineById(id);
  }

  // Search medicines
  Future<List<Medicine>> searchMedicines(String keyword) {
    return _medicineDao.searchMedicines(keyword);
  }
}