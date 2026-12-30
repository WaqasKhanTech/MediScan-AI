import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:mediscan_ai/core/database/database_helper.dart';
import 'package:mediscan_ai/core/database/medicine_reference_schema.dart';
import 'package:mediscan_ai/features/medicine/data/medicine_reference_store.dart';
import 'package:mediscan_ai/features/scan/models/medicine_candidate.dart';
import 'package:mediscan_ai/features/scan/services/medicine_identification_service.dart';
import 'package:path/path.dart' show join;
import 'package:sqflite/sqflite.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  late String path;
  late DatabaseHelper helper;
  late MedicineReferenceStore store;

  setUp(() async {
    path = join(
      await getDatabasesPath(),
      'reference_test_${DateTime.now().microsecondsSinceEpoch}.db',
    );
    helper = DatabaseHelper.forTesting(path);
    store = MedicineReferenceStore(databaseHelper: helper);
  });

  tearDown(() async {
    final db = await helper.database;
    await db.close();
    await deleteDatabase(path);
  });

  testWidgets('bundled catalog initializes, searches and matches in SQLite', (
    tester,
  ) async {
    await store.initialize();
    await store.initialize();
    final medicines = await store.getAllMedicines();
    expect(medicines.length, 403);
    expect(medicines.every((medicine) => !medicine.isVerified), isTrue);
    expect(await store.searchMedicines('Betadine'), isNotEmpty);
    final percentResults = await store.searchMedicines('%');
    expect(
      percentResults.every(
        (m) => [
          m.brandName,
          m.genericName,
          m.company,
          m.dataSource,
        ].any((value) => value.contains('%')),
      ),
      isTrue,
    );
    expect(percentResults.map((m) => m.brandName), isNot(contains('Betadine')));
    final matches =
        await MedicineIdentificationService(
          loadMedicines: store.getAllMedicines,
        ).identify([
          const MedicineCandidate(text: 'Betadine', sourceLine: 'Betadine'),
        ]);
    expect(matches.any((match) => match.isExact), isTrue);
    final db = await helper.database;
    expect(await db.query(MedicineReferenceSchema.metadataTable), hasLength(1));
  });

  testWidgets('invalid replacement preserves the existing catalog', (
    tester,
  ) async {
    await store.initialize();
    final before = await store.getAllMedicines();
    await expectLater(
      store.initialize(
        jsonContent: jsonEncode({
          'schema_version': 1,
          'source_name': 'openFDA',
          'source_market': 'US',
          'verification_status': 'unreviewed',
          'clinical_use_allowed': true,
        }),
      ),
      throwsFormatException,
    );
    final after = await store.getAllMedicines();
    expect(after.map((m) => m.id), before.map((m) => m.id));
  });
}
