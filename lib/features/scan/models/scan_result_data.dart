import 'ocr_result.dart';
import 'medicine_candidate.dart';
import 'match_assessment.dart';

/// Contains the completed data required by the scan results screen.
class ScanResultData {
  final OcrResult ocrResult;

  final String normalizedText;

  final MedicineCandidateResult candidateResult;

  final List<String> searchTerms;

  // Null means the database lookup failed.
  final MatchAssessment? assessment;

  ScanResultData({
    required this.ocrResult,
    required this.normalizedText,
    required this.candidateResult,
    required List<String> searchTerms,
    required this.assessment,
  }) : searchTerms = List.unmodifiable(searchTerms);

  bool get databaseLookupFailed => assessment == null;
}
