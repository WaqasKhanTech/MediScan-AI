import 'package:flutter_test/flutter_test.dart';

import 'package:mediscan_ai/features/scan/models/medicine_candidate.dart';
import 'package:mediscan_ai/features/scan/services/medicine_candidate_extractor.dart';

void main() {
  const extractor = MedicineCandidateExtractor();

  List<String> texts(List<MedicineCandidate> candidates) {
    return candidates.map((candidate) => candidate.text).toList();
  }

  group('MedicineCandidateExtractor', () {
    test('Extracts a medicine name phrase', () {
      final result = extractor.extract(['PANADOL ADVANCE']);

      expect(texts(result.nameCandidates), ['panadol advance']);
    });

    test('Separates a name from a strength', () {
      final result = extractor.extract(['PARACETAMOL 500 mg']);

      expect(texts(result.nameCandidates), ['paracetamol']);

      expect(texts(result.strengthCandidates), ['500 mg']);
    });

    test('Recognizes strength without a space', () {
      final result = extractor.extract(['500mg']);

      expect(texts(result.strengthCandidates), ['500mg']);

      expect(result.nameCandidates, isEmpty);
    });

    test('Preserves decimal strength', () {
      final result = extractor.extract(['0.5 mg']);

      expect(texts(result.strengthCandidates), ['0.5 mg']);
    });

    test('Recognizes concentration expressions', () {
      final result = extractor.extract(['250 mg/5 mL']);

      expect(texts(result.strengthCandidates), ['250 mg/5 ml']);
    });

    test('Recognizes multiple strength expressions', () {
      final result = extractor.extract(['500 mg + 65 mg']);

      expect(texts(result.strengthCandidates), ['500 mg', '65 mg']);

      expect(result.nameCandidates, isEmpty);
    });

    test('Filters common packaging metadata', () {
      final result = extractor.extract([
        'BATCH NO ABC123',
        'LOT 123456',
        'EXP 12/2027',
        'STORE BELOW 25 C',
        'MRP 100',
      ]);

      expect(result.isEmpty, isTrue);
    });

    test('Filters standalone dosage forms and quantities', () {
      final result = extractor.extract([
        'FILM COATED TABLETS',
        '50 TABLETS',
        'CAPSULES',
        'ORAL SOLUTION',
      ]);

      expect(result.isEmpty, isTrue);
    });

    test('Removes a common dosage form suffix', () {
      final result = extractor.extract(['ExampleMed Plus Tablets']);

      expect(texts(result.nameCandidates), ['examplemed plus']);
    });

    test('Removes duplicate name candidates', () {
      final result = extractor.extract(['PANADOL', 'panadol', '  PANADOL  ']);

      expect(texts(result.nameCandidates), ['panadol']);
    });

    test('Removes duplicate strength candidates', () {
      final result = extractor.extract(['500 mg', '500 mg']);

      expect(texts(result.strengthCandidates), ['500 mg']);
    });

    test('Preserves product name modifiers', () {
      final result = extractor.extract([
        'ExampleMed Advance',
        'ExampleMed Plus',
        'ExampleMed XR',
      ]);

      expect(texts(result.nameCandidates), [
        'examplemed advance',
        'examplemed plus',
        'examplemed xr',
      ]);
    });

    test('Preserves the original OCR source line', () {
      final result = extractor.extract(['PARACETAMOL   500 mg']);

      expect(result.nameCandidates.first.sourceLine, 'PARACETAMOL   500 mg');

      expect(
        result.strengthCandidates.first.sourceLine,
        'PARACETAMOL   500 mg',
      );
    });

    test('Does not guess malformed OCR strength characters', () {
      final result = extractor.extract(['S00 mg', 'S00mg']);

      expect(result.isEmpty, isTrue);
    });

    test('Does not automatically correct OCR name errors', () {
      final result = extractor.extract(['PARACEIAMOL']);

      expect(texts(result.nameCandidates), ['paraceiamol']);
    });

    test('Does not extract partial malformed numeric strength', () {
      final result = extractor.extract(['1,000 mg', '1/2 mg']);

      expect(result.strengthCandidates, isEmpty);
    });

    test('Handles empty input', () {
      final result = extractor.extract(['', '   ']);

      expect(result.isEmpty, isTrue);
      expect(result.hasNameCandidates, isFalse);
    });

    test('Returns immutable candidate lists', () {
      final result = extractor.extract(['PANADOL']);

      expect(() => result.nameCandidates.clear(), throwsUnsupportedError);
    });

    test('Processes a complete medicine packaging example', () {
      final result = extractor.extract([
        'PANADOL ADVANCE',
        'PARACETAMOL 500 mg',
        'FILM COATED TABLETS',
        '50 TABLETS',
        'BATCH NO ABC123',
      ]);

      expect(texts(result.nameCandidates), ['panadol advance', 'paracetamol']);

      expect(texts(result.strengthCandidates), ['500 mg']);

      expect(result.hasNameCandidates, isTrue);
      expect(result.isEmpty, isFalse);
    });
  });
}
