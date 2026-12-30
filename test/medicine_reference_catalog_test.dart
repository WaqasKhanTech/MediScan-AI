import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mediscan_ai/features/medicine/data/medicine_reference_store.dart';
import 'package:mediscan_ai/features/medicine/models/medicine_reference_catalog.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Map<String, dynamic> fixture() => {
    'schema_version': 1,
    'revision': List.filled(64, 'a').join(),
    'source_name': 'openFDA',
    'source_market': 'US',
    'verification_status': 'unreviewed',
    'clinical_use_allowed': false,
    'records': [
      {
        'source_record_id': 'label-1',
        'brand_name': 'Example Brand',
        'generic_name': 'Example Generic',
        'manufacturer': 'Example Company',
        'product_ndc': '12345-678',
        'route': 'ORAL',
        'listed_substances': ['Example Substance'],
      },
    ],
  };

  test('bundled catalog is valid and remains reference-only', () async {
    final content = await rootBundle.loadString(
      MedicineReferenceStore.assetPath,
    );
    final catalog = MedicineReferenceCatalog.fromJson(content);
    final json = jsonDecode(content) as Map<String, dynamic>;
    expect(catalog.records.length, 403);
    expect(
      catalog.records.length +
          (json['excluded'] as Map).values.cast<int>().fold<int>(
            0,
            (sum, count) => sum + count,
          ),
      json['input_records'],
    );
    for (final reference in catalog.records) {
      final medicine = reference.toMedicine();
      expect(medicine.isVerified, isFalse);
      expect(medicine.dataSource, contains('US'));
      expect(medicine.dosageInfo, 'Not reviewed');
    }
  });

  test('reference rows round trip without changing identity', () {
    final reference = MedicineReferenceCatalog.fromJson(
      jsonEncode(fixture()),
    ).records.single;
    final restored = MedicineReference.fromRow(reference.toRow());
    expect(restored.toRow(), reference.toRow());
    expect(restored.toMedicine().id, 'openfda:label-1');
  });

  test('rejects clinical approval, other markets, and duplicate IDs', () {
    final approved = fixture()..['clinical_use_allowed'] = true;
    final otherMarket = fixture()..['source_market'] = 'PK';
    final duplicate = fixture();
    (duplicate['records'] as List).add((duplicate['records'] as List).first);
    for (final invalid in [approved, otherMarket, duplicate]) {
      expect(
        () => MedicineReferenceCatalog.fromJson(jsonEncode(invalid)),
        throwsFormatException,
      );
    }
  });

  test('rejects incomplete identity evidence', () {
    final invalid = fixture();
    ((invalid['records'] as List).first as Map)['listed_substances'] = [];
    expect(
      () => MedicineReferenceCatalog.fromJson(jsonEncode(invalid)),
      throwsFormatException,
    );
  });
}
