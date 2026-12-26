import 'package:flutter_test/flutter_test.dart';

import 'package:mediscan_ai/features/scan/services/text_normalizer.dart';

void main() {
  const normalizer = TextNormalizer();

  group('TextNormalizer', () {
    test('Removes leading and trailing whitespace', () {
      expect(normalizer.normalizeLine('   Panadol   '), 'panadol');
    });

    test('Converts uppercase text to lowercase', () {
      expect(normalizer.normalizeLine('PANADOL'), 'panadol');
    });

    test('Normalizes repeated whitespace', () {
      expect(normalizer.normalizeLine('Panadol    Advance'), 'panadol advance');
    });

    test('Normalizes tab characters', () {
      expect(normalizer.normalizeLine('Panadol\tAdvance'), 'panadol advance');
    });

    test('Handles empty and whitespace-only strings', () {
      expect(normalizer.normalizeLine(''), '');
      expect(normalizer.normalizeLine('   '), '');
    });

    test('Preserves individual text lines', () {
      expect(
        normalizer.normalizeText('PANADOL\n500 mg\nPARACETAMOL'),
        'panadol\n500 mg\nparacetamol',
      );
    });

    test('Supports different line endings', () {
      expect(
        normalizer.normalizeText('PANADOL\r\n500 mg\rPARACETAMOL'),
        'panadol\n500 mg\nparacetamol',
      );
    });

    test('Removes empty lines', () {
      expect(normalizer.normalizeLines(['PANADOL', '', '   ', '500 mg']), [
        'panadol',
        '500 mg',
      ]);
    });

    test('Preserves numbers and decimal points', () {
      expect(normalizer.normalizeLine('0.5 mg'), '0.5 mg');
    });

    test('Preserves units and separators', () {
      expect(normalizer.normalizeLine('5 mg/mL'), '5 mg/ml');
    });

    test('Does not guess incorrect strength characters', () {
      expect(normalizer.normalizeLine('S00 mg'), 's00 mg');
    });

    test('Does not automatically correct OCR spelling errors', () {
      expect(normalizer.normalizeLine('PARACEIAMOL'), 'paraceiamol');
    });

    test('Preserves important punctuation in medicine names', () {
      expect(normalizer.normalizeLine('Example-Med+'), 'example-med+');
    });

    test('Tokenizes normalized text', () {
      expect(normalizer.tokenizeLine('PANADOL   Advance'), [
        'panadol',
        'advance',
      ]);
    });

    test('Returns no tokens for empty input', () {
      expect(normalizer.tokenizeLine('   '), isEmpty);
    });

    test('Removes duplicate search terms', () {
      expect(
        normalizer.buildSearchTerms([
          'PANADOL',
          'panadol',
          ' Panadol ',
          'Advance',
        ]),
        ['panadol', 'advance'],
      );
    });

    test('Returns no search terms for empty input', () {
      expect(normalizer.buildSearchTerms(['', '   ']), isEmpty);
    });
  });
}
