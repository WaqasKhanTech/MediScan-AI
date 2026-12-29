import 'package:flutter_test/flutter_test.dart';

import 'package:mediscan_ai/features/medicine/models/medicine_model.dart';

import 'package:mediscan_ai/features/scan/models/medicine_candidate.dart';

import 'package:mediscan_ai/features/scan/models/medicine_identification_match.dart';

import 'package:mediscan_ai/features/scan/services/medicine_identification_service.dart';

void main() {
  const testMedicine = Medicine(
    id: 'test-01',
    brandName: 'ExampleMed',
    genericName: 'Fictional Ingredient',
    activeIngredients: ['Fictional Ingredient'],
    company: 'Test Company',
    category: 'Test Category',
    uses: 'Testing only',
    dosageInfo: 'Not applicable',
    sideEffects: 'Not evaluated',
    warnings: 'Fictional data. Not for medical use.',
    expiryInfo: 'Check packaging',
    isVerified: false,
    dataSource: 'Test Dataset',
  );

  MedicineCandidate candidate(String text) {
    return MedicineCandidate(text: text, sourceLine: text);
  }

  group('Demo identifier regression', () {
    final service = MedicineIdentificationService(
      loadMedicines: () async => List.generate(10, (i) {
        final id = (i + 1).toString().padLeft(2, '0');
        return testMedicine.copyWith(
          id: 'demo-$id',
          brandName: 'Demo Medicine $id',
          genericName: 'Demo Generic $id',
        );
      }),
    );

    test('Unknown 99 returns no demo brand or generic suggestion', () async {
      final results = await service.identify([
        candidate('DEMO MEDICINE 99'),
        candidate('DEMO GENERIC 99'),
      ]);
      expect(results, isEmpty);
    });

    test(
      'Keeps the matching ID and removes conflicting alternatives',
      () async {
        final results = await service.identify([candidate('Demo Medicine 09')]);
        expect(results.single.medicine.id, 'demo-09');
        expect(results.single.isExact, isTrue);
      },
    );

    test('Preserves a fuzzy spelling match with the correct ID', () async {
      final results = await service.identify([candidate('DEMO MED1CINE 03')]);
      expect(results.single.medicine.id, 'demo-03');
      expect(results.single.isExact, isFalse);
    });

    test('One conflict does not discard a different valid pair', () async {
      final results = await service.identify([
        candidate('Demo Medicine 99'),
        candidate('Demo Generic 05'),
      ]);
      expect(results.single.medicine.id, 'demo-05');
      expect(results.single.matchedField, MedicineNameField.generic);
    });
  });

  group('MedicineIdentificationService', () {
    test('Finds an exact brand name match', () async {
      final service = MedicineIdentificationService(
        loadMedicines: () async => [testMedicine],
      );

      final results = await service.identify([candidate('examplemed')]);

      expect(results.length, 1);
      expect(results.first.medicine.id, 'test-01');
      expect(results.first.isExact, isTrue);

      expect(results.first.matchedField, MedicineNameField.brand);
    });

    test('Finds an exact generic name match', () async {
      final service = MedicineIdentificationService(
        loadMedicines: () async => [testMedicine],
      );

      final results = await service.identify([
        candidate('fictional ingredient'),
      ]);

      expect(results.length, 1);

      expect(results.first.matchedField, MedicineNameField.generic);
    });

    test('Finds a fuzzy name suggestion', () async {
      final service = MedicineIdentificationService(
        loadMedicines: () async => [testMedicine],
      );

      final results = await service.identify([candidate('examplem3d')]);

      expect(results.length, 1);
      expect(results.first.isExact, isFalse);

      expect(results.first.similarity, closeTo(0.9, 0.000001));
    });

    test('Preserves different records with the same generic name', () async {
      final secondMedicine = testMedicine.copyWith(
        id: 'test-02',
        brandName: 'ExampleMed Plus',
      );

      final service = MedicineIdentificationService(
        loadMedicines: () async => [testMedicine, secondMedicine],
      );

      final results = await service.identify([
        candidate('fictional ingredient'),
      ]);

      expect(results.length, 2);

      expect(
        results.map((result) => result.medicine.id),
        containsAll(['test-01', 'test-02']),
      );
    });

    test('Preserves the strongest evidence for a record', () async {
      final service = MedicineIdentificationService(
        loadMedicines: () async => [testMedicine],
      );

      final results = await service.identify([
        candidate('examplem3d'),
        candidate('examplemed'),
      ]);

      expect(results.length, 1);
      expect(results.first.similarity, 1.0);
      expect(results.first.isExact, isTrue);
    });

    test('Does not return unrelated medicines', () async {
      final service = MedicineIdentificationService(
        loadMedicines: () async => [testMedicine],
      );

      final results = await service.identify([candidate('qwertyz')]);

      expect(results, isEmpty);
    });

    test('Does not load the database for empty candidates', () async {
      var loadCount = 0;

      final service = MedicineIdentificationService(
        loadMedicines: () async {
          loadCount++;
          return [testMedicine];
        },
      );

      final results = await service.identify([]);

      expect(results, isEmpty);
      expect(loadCount, 0);
    });

    test('Handles an empty medicine database', () async {
      final service = MedicineIdentificationService(
        loadMedicines: () async => <Medicine>[],
      );

      final results = await service.identify([candidate('examplemed')]);

      expect(results, isEmpty);
    });

    test('Does not hide database failures', () async {
      final service = MedicineIdentificationService(
        loadMedicines: () async {
          throw StateError('Database unavailable');
        },
      );

      await expectLater(
        service.identify([candidate('examplemed')]),
        throwsStateError,
      );
    });

    test('Preserves the unverified medicine status', () async {
      final service = MedicineIdentificationService(
        loadMedicines: () async => [testMedicine],
      );

      final results = await service.identify([candidate('examplemed')]);

      expect(results.first.medicine.isVerified, isFalse);

      expect(results.first.medicine.dataSource, 'Test Dataset');
    });
  });
}
