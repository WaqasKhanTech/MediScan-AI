import 'package:flutter_test/flutter_test.dart';
import 'package:mediscan_ai/features/scan/services/numeric_matcher.dart';

void main() {
  const matcher = NumericMatcher();

  test('Normalizes whitespace and keeps leading zeros', () {
    expect(
      matcher.compare(' DEMO   GENERIC 09 ', 'Demo Generic 09'),
      NumericAssessment.compatible,
    );
  });

  test('Checks the suffix even with a digit inside the OCR word', () {
    expect(
      matcher.compare('DEMO MED1CINE 99', 'Demo Medicine 09'),
      NumericAssessment.conflict,
    );
  });

  test('Missing or unrelated numbers do not establish agreement', () {
    for (final text in ['Demo Medicine', 'Demo Medicine 9', 'Demo 2.5 mg']) {
      expect(
        matcher.compare(text, 'Demo Medicine 09'),
        NumericAssessment.insufficientInformation,
      );
    }
    expect(
      matcher.compare('PANAD0L', 'PANADOL'),
      NumericAssessment.insufficientInformation,
    );
    expect(
      matcher.compare('Example 20', 'Example 10'),
      NumericAssessment.insufficientInformation,
    );
  });
}
