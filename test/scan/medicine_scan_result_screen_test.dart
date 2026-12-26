import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:mediscan_ai/features/medicine/models/medicine_model.dart';

import 'package:mediscan_ai/features/scan/models/ocr_result.dart';
import 'package:mediscan_ai/features/scan/models/medicine_candidate.dart';
import 'package:mediscan_ai/features/scan/models/name_match.dart';
import 'package:mediscan_ai/features/scan/models/medicine_identification_match.dart';
import 'package:mediscan_ai/features/scan/models/match_assessment.dart';
import 'package:mediscan_ai/features/scan/models/scan_result_data.dart';

import 'package:mediscan_ai/features/scan/services/match_assessment_service.dart';
import 'package:mediscan_ai/features/scan/medicine_scan_result_screen.dart';

void main() {
  const medicine = Medicine(
    id: 'demo-03',
    brandName: 'Demo Medicine 03',
    genericName: 'Demo Generic 03',
    activeIngredients: ['Fictional Ingredient'],
    company: 'Demo Company',
    category: 'Test Category',
    uses: 'Testing only',
    dosageInfo: 'Not applicable',
    sideEffects: 'Not evaluated',
    warnings: 'Fictional data. Not for medical use.',
    expiryInfo: 'Check packaging',
    isVerified: false,
    dataSource: 'Sample Dataset',
  );

  MedicineIdentificationMatch createMatch({
    String id = 'demo-03',
    String brand = 'Demo Medicine 03',
    bool exact = true,
  }) {
    return MedicineIdentificationMatch(
      medicine: medicine.copyWith(
        id: id,
        brandName: brand,
      ),

      candidate: const MedicineCandidate(
        text: 'demo medicine 03',
        sourceLine: 'DEMO MEDICINE 03',
      ),

      nameMatch: NameMatch(
        query: 'demo medicine 03',
        referenceName: brand,
        editDistance: exact ? 0 : 1,
        similarity: exact ? 1.0 : 0.9375,
      ),

      matchedField: MedicineNameField.brand,
    );
  }

  ScanResultData createData({
    required MatchAssessment? assessment,
    bool hasNameCandidates = true,
  }) {
    return ScanResultData(
      ocrResult: OcrResult(
        rawText: 'DEMO MEDICINE 03',
        lines: ['DEMO MEDICINE 03'],
        imagePath: 'test_image.jpg',
        processingTimeMs: 100,
      ),

      normalizedText: 'demo medicine 03',

      candidateResult: MedicineCandidateResult(
        nameCandidates: hasNameCandidates
            ? const [
          MedicineCandidate(
            text: 'demo medicine 03',
            sourceLine: 'DEMO MEDICINE 03',
          ),
        ]
            : const [],

        strengthCandidates: const [],
      ),

      searchTerms: ['demo medicine 03'],

      assessment: assessment,
    );
  }

  Future<void> pumpResult(
      WidgetTester tester,
      ScanResultData data,
      ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: MedicineScanResultScreen(
          data: data,
        ),
      ),
    );

    await tester.pumpAndSettle();
  }

  group('MedicineScanResultScreen', () {
    testWidgets('Displays a unique exact name match', (
        tester,
        ) async {
      final assessment = MatchAssessmentService().assess([
        createMatch(),
      ]);

      await pumpResult(
        tester,
        createData(assessment: assessment),
      );

      expect(find.text('Scan Results'), findsOneWidget);

      expect(
        find.text('Unique exact name match'),
        findsOneWidget,
      );

      expect(
        find.text('Leading name match'),
        findsOneWidget,
      );

      expect(
        find.text('Demo Medicine 03'),
        findsOneWidget,
      );
    });

    testWidgets('Displays fuzzy suggestion status', (
        tester,
        ) async {
      final assessment = MatchAssessmentService().assess([
        createMatch(
          id: 'demo-03',
          brand: 'Demo Medicine 03',
          exact: false,
        ),
      ]);

      await pumpResult(
        tester,
        createData(assessment: assessment),
      );

      expect(
        find.text('Fuzzy name suggestion'),
        findsWidgets,
      );
    });

    testWidgets('Does not select a leader for ambiguous results', (
        tester,
        ) async {
      final assessment = MatchAssessmentService().assess([
        createMatch(),
        createMatch(
          id: 'demo-04',
          brand: 'Demo Medicine 04',
        ),
      ]);

      await pumpResult(
        tester,
        createData(assessment: assessment),
      );

      expect(
        find.text('Multiple exact name matches'),
        findsOneWidget,
      );

      expect(
        find.text('Leading name match'),
        findsNothing,
      );

      expect(
        find.text('Possible matches (2)'),
        findsOneWidget,
      );
    });

    testWidgets('Displays no-match status', (tester) async {
      final assessment = MatchAssessmentService().assess([]);

      await pumpResult(
        tester,
        createData(assessment: assessment),
      );

      expect(
        find.text('No matching records'),
        findsOneWidget,
      );

      expect(
        find.text('Leading name match'),
        findsNothing,
      );
    });

    testWidgets('Displays database failure independently', (
        tester,
        ) async {
      await pumpResult(
        tester,
        createData(assessment: null),
      );

      expect(
        find.text('Database lookup unavailable'),
        findsOneWidget,
      );

      expect(
        find.text('No matching records'),
        findsNothing,
      );
    });

    testWidgets('Displays missing name candidate message', (
        tester,
        ) async {
      final assessment = MatchAssessmentService().assess([]);

      await pumpResult(
        tester,
        createData(
          assessment: assessment,
          hasNameCandidates: false,
        ),
      );

      expect(
        find.text('No readable name candidates'),
        findsOneWidget,
      );
    });

    testWidgets('Expands and displays original OCR evidence', (
        tester,
        ) async {
      await pumpResult(
        tester,
        createData(assessment: null),
      );

      final evidence = find.text('OCR evidence');

      await tester.scrollUntilVisible(
        evidence,
        200,
      );

      await tester.tap(evidence);

      await tester.pumpAndSettle();

      expect(
        find.text('Raw OCR Text'),
        findsOneWidget,
      );

      expect(
        find.text('DEMO MEDICINE 03'),
        findsOneWidget,
      );
    });
  });
}