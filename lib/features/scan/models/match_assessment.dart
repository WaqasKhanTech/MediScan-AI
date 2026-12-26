import 'medicine_identification_match.dart';

/// Describes the available name-match evidence.
/// None of these statuses confirms medicine identity.
enum MatchStatus {
  noMatch,
  uniqueExact,
  ambiguousExact,
  fuzzySuggestion,
  ambiguousFuzzy,
}

/// Represents an assessment of possible medicine matches.
class MatchAssessment {
  final MatchStatus status;

  final List<MedicineIdentificationMatch> rankedMatches;

  final double? scoreMargin;

  final bool hasCloseAlternative;

  MatchAssessment({
    required this.status,
    required List<MedicineIdentificationMatch> rankedMatches,
    required this.scoreMargin,
    required this.hasCloseAlternative,
  }) : rankedMatches = List.unmodifiable(rankedMatches);

  // ================= GETTERS =================

  bool get hasMatches => rankedMatches.isNotEmpty;

  bool get isAmbiguous =>
      status == MatchStatus.ambiguousExact ||
      status == MatchStatus.ambiguousFuzzy;

  /// Returns a leading suggestion only when the assessment
  /// does not identify an ambiguous set of results.
  MedicineIdentificationMatch? get leadingMatch {
    if (!hasMatches || isAmbiguous) {
      return null;
    }

    return rankedMatches.first;
  }

  /// Number of exact name matches.
  int get exactMatchCount {
    return rankedMatches.where((match) => match.isExact).length;
  }

  /// Difference between the two highest scores,
  /// expressed in percentage points.
  double? get scoreMarginPercentagePoints {
    final margin = scoreMargin;

    if (margin == null) {
      return null;
    }

    return margin * 100;
  }

  /// All returned name matches still require verification.
  bool get requiresUserVerification => hasMatches;

  /// Human-readable assessment label.
  String get statusLabel {
    switch (status) {
      case MatchStatus.noMatch:
        return 'No matching records';

      case MatchStatus.uniqueExact:
        return 'Unique exact name match';

      case MatchStatus.ambiguousExact:
        return 'Multiple exact name matches';

      case MatchStatus.fuzzySuggestion:
        return 'Fuzzy name suggestion';

      case MatchStatus.ambiguousFuzzy:
        return 'Ambiguous fuzzy matches';
    }
  }
}
