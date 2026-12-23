import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import 'package:mediscan_ai/core/database/database_helper.dart';
import 'package:mediscan_ai/core/database/database_constants.dart';
import 'package:mediscan_ai/core/database/medicine_seeder.dart';
import 'package:mediscan_ai/features/medicine/data/medicine_dao.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  late Database database;
  late MedicineDao medicineDao;

  setUp(() async {
    final directory = await getDatabasesPath();

    final testPath = join(
      directory,
      'mediscan_test_${DateTime.now().microsecondsSinceEpoch}.db',
    );

    final helper = DatabaseHelper.forTesting(testPath);

    database = await helper.database;

    addTearDown(() async {
      await database.close();
      await deleteDatabase(testPath);
    });

    medicineDao = MedicineDao(
      databaseHelper: helper,
    );
  });

  group('Medicine Database Tests', () {
    testWidgets(
      'Database initializes successfully',
          (tester) async {
        expect(database.isOpen, isTrue);

        final tables = await database.query(
          'sqlite_master',
          where: 'type = ? AND name = ?',
          whereArgs: [
            'table',
            DatabaseConstants.medicinesTable,
          ],
        );

        expect(tables.length, 1);

        final medicines = await medicineDao.getAllMedicines();

        expect(medicines, isEmpty);
      },
    );

    testWidgets(
      'Seeding inserts 10 records without duplicates',
          (tester) async {
        await MedicineSeeder.seed(database);

        var medicines = await medicineDao.getAllMedicines();

        expect(medicines.length, 10);

        // Run the same seeding operation again.
        await MedicineSeeder.seed(database);

        medicines = await medicineDao.getAllMedicines();

        expect(medicines.length, 10);

        expect(
          medicines.every((medicine) => !medicine.isVerified),
          isTrue,
        );
      },
    );

    testWidgets(
      'Search and ID lookup return correct results',
          (tester) async {
        await MedicineSeeder.seed(database);

        final results = await medicineDao.searchMedicines(
          'Demo Generic 05',
        );

        expect(results.length, 1);
        expect(results.first.id, 'demo-05');

        final medicine = await medicineDao.getMedicineById(
          'demo-05',
        );

        expect(medicine, isNotNull);
        expect(medicine?.brandName, 'Demo Medicine 05');

        final missing = await medicineDao.getMedicineById(
          'nonexistent-id',
        );

        expect(missing, isNull);

        final emptyResults =
        await medicineDao.searchMedicines('   ');

        expect(emptyResults, isEmpty);
      },
    );
  });
}