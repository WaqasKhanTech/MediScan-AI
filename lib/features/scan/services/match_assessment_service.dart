import '../models/match_assessment.dart';
import '../models/medicine_identification_match.dart';

/// Assesses ranked medicine name matches using transparent rules.
class MatchAssessmentService {
  final double closeMatchMargin;

  MatchAssessmentService({this.closeMatchMargin = 0.05}) {
    if (!closeMatchMargin.isFinite ||
        closeMatchMargin < 0 ||
        closeMatchMargin > 1) {
      throw ArgumentError('Close match margin must be between 0 and 1.');
    }
  }

  // ================= ASSESSMENT METHOD =================

  MatchAssessment assess(Iterable<MedicineIdentificationMatch> matches) {
    // Copy the input so the original list remains unchanged.
    final rankedMatches = matches.toList();

    // Ensure the results are correctly ranked.
    rankedMatches.sort((a, b) {
      final comparison = b.similarity.compareTo(a.similarity);

      if (comparison != 0) {
        return comparison;
      }

      return a.medicine.id.compareTo(b.medicine.id);
    });

    // Step 1: Handle no matches.
    if (rankedMatches.isEmpty) {
      return MatchAssessment(
        status: MatchStatus.noMatch,
        rankedMatches: rankedMatches,
        scoreMargin: null,
        hasCloseAlternative: false,
      );
    }

    // Step 2: Calculate score margin, if possible.
    final double? scoreMargin;

    if (rankedMatches.length >= 2) {
      scoreMargin = rankedMatches[0].similarity - rankedMatches[1].similarity;
    } else {
      scoreMargin = null;
    }

    // Small tolerance for floating-point arithmetic.
    const epsilon = 0.000000001;

    final hasCloseAlternative =
        scoreMargin != null && scoreMargin <= closeMatchMargin + epsilon;

    // Step 3: Count exact matches.
    final exactMatchCount = rankedMatches
        .where((match) => match.isExact)
        .length;

    // Step 4: Determine the status.
    final MatchStatus status;

    if (exactMatchCount > 1) {
      status = MatchStatus.ambiguousExact;
    } else if (exactMatchCount == 1) {
      status = MatchStatus.uniqueExact;
    } else if (hasCloseAlternative) {
      status = MatchStatus.ambiguousFuzzy;
    } else {
      status = MatchStatus.fuzzySuggestion;
    }

    // Step 5: Return the assessment.
    return MatchAssessment(
      status: status,
      rankedMatches: rankedMatches,
      scoreMargin: scoreMargin,
      hasCloseAlternative: hasCloseAlternative,
    );
  }
}
