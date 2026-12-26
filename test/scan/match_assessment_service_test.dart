import 'package:flutter_test/flutter_test.dart';

import 'package:mediscan_ai/features/medicine/models/medicine_model.dart';

import 'package:mediscan_ai/features/scan/models/medicine_candidate.dart';
import 'package:mediscan_ai/features/scan/models/medicine_identification_match.dart';
import 'package:mediscan_ai/features/scan/models/name_match.dart';
import 'package:mediscan_ai/features/scan/models/match_assessment.dart';

import 'package:mediscan_ai/features/scan/services/match_assessment_service.dart';

void main() {
  final service = MatchAssessmentService();

  const sampleMedicine = Medicine(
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

  // Creates controlled match evidence for assessment tests.
  MedicineIdentificationMatch createMatch({
    required String id,
    required double similarity,
    bool exact = false,
  }) {
    return MedicineIdentificationMatch(
      medicine: sampleMedicine.copyWith(id: id),

      candidate: const MedicineCandidate(
        text: 'examplemed',
        sourceLine: 'EXAMPLEMED',
      ),

      nameMatch: NameMatch(
        query: 'examplemed',
        referenceName: 'ExampleMed',
        editDistance: exact ? 0 : 1,
        similarity: similarity,
      ),

      matchedField: MedicineNameField.brand,
    );
  }

  group('MatchAssessmentService', () {
    test('Returns no-match status for empty results', () {
      final result = service.assess([]);

      expect(result.status, MatchStatus.noMatch);
      expect(result.hasMatches, isFalse);
      expect(result.leadingMatch, isNull);
      expect(result.scoreMargin, isNull);
    });

    test('Recognizes a unique exact name match', () {
      final result = service.assess([
        createMatch(id: '01', similarity: 1.0, exact: true),
      ]);

      expect(result.status, MatchStatus.uniqueExact);
      expect(result.leadingMatch?.medicine.id, '01');
      expect(result.exactMatchCount, 1);
    });

    test('Detects multiple exact name matches', () {
      final result = service.assess([
        createMatch(id: '01', similarity: 1.0, exact: true),
        createMatch(id: '02', similarity: 1.0, exact: true),
      ]);

      expect(result.status, MatchStatus.ambiguousExact);
      expect(result.isAmbiguous, isTrue);
      expect(result.leadingMatch, isNull);
    });

    test('Recognizes a single fuzzy suggestion', () {
      final result = service.assess([createMatch(id: '01', similarity: 0.90)]);

      expect(result.status, MatchStatus.fuzzySuggestion);
      expect(result.leadingMatch?.medicine.id, '01');
      expect(result.scoreMargin, isNull);
    });

    test('Detects ambiguous fuzzy matches', () {
      final result = service.assess([
        createMatch(id: '01', similarity: 0.92),
        createMatch(id: '02', similarity: 0.90),
      ]);

      expect(result.status, MatchStatus.ambiguousFuzzy);
      expect(result.hasCloseAlternative, isTrue);
      expect(result.leadingMatch, isNull);
    });

    test('Recognizes a fuzzy suggestion with a larger margin', () {
      final result = service.assess([
        createMatch(id: '01', similarity: 0.95),
        createMatch(id: '02', similarity: 0.82),
      ]);

      expect(result.status, MatchStatus.fuzzySuggestion);
      expect(result.hasCloseAlternative, isFalse);
    });

    test('Calculates the score margin correctly', () {
      final result = service.assess([
        createMatch(id: '01', similarity: 1.0, exact: true),
        createMatch(id: '02', similarity: 0.9375),
      ]);

      expect(result.scoreMargin, closeTo(0.0625, 0.000001));

      expect(result.scoreMarginPercentagePoints, closeTo(6.25, 0.000001));
    });

    test('Prioritizes exact match and retains close alternatives', () {
      final result = service.assess([
        createMatch(id: '01', similarity: 1.0, exact: true),
        createMatch(id: '02', similarity: 0.98),
      ]);

      expect(result.status, MatchStatus.uniqueExact);
      expect(result.hasCloseAlternative, isTrue);
      expect(result.rankedMatches.length, 2);
    });

    test('Ranks unsorted input without changing original list', () {
      final input = [
        createMatch(id: '02', similarity: 0.85),
        createMatch(id: '01', similarity: 1.0, exact: true),
      ];

      final result = service.assess(input);

      expect(result.rankedMatches.first.medicine.id, '01');
      expect(input.first.medicine.id, '02');
    });

    test('Handles threshold boundary consistently', () {
      final result = service.assess([
        createMatch(id: '01', similarity: 0.95),
        createMatch(id: '02', similarity: 0.90),
      ]);

      expect(result.hasCloseAlternative, isTrue);
      expect(result.status, MatchStatus.ambiguousFuzzy);
    });

    test('Requires verification even for exact name matches', () {
      final result = service.assess([
        createMatch(id: '01', similarity: 1.0, exact: true),
      ]);

      expect(result.requiresUserVerification, isTrue);

      expect(result.leadingMatch?.medicine.isVerified, isFalse);
    });

    test('Rejects invalid assessment thresholds', () {
      expect(
        () => MatchAssessmentService(closeMatchMargin: -0.1),
        throwsArgumentError,
      );

      expect(
        () => MatchAssessmentService(closeMatchMargin: 1.5),
        throwsArgumentError,
      );
    });
  });
}
