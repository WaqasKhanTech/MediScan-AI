import 'dart:math' as math;

import '../models/name_match.dart';
import 'text_normalizer.dart';

/// Compares normalized text and generates unconfirmed
/// medicine name suggestions.
class StringMatcher {
  final TextNormalizer _normalizer;

  const StringMatcher({TextNormalizer normalizer = const TextNormalizer()})
    : _normalizer = normalizer;

  // ================= EXACT MATCHING =================

  /// Checks whether two normalized, non-empty strings
  /// are identical.
  bool isExactMatch(String first, String second) {
    final a = _normalizer.normalizeLine(first);
    final b = _normalizer.normalizeLine(second);

    return a.isNotEmpty && b.isNotEmpty && a == b;
  }

  // ================= LEVENSHTEIN DISTANCE =================

  int editDistance(String first, String second) {
    final a = _normalizer.normalizeLine(first).runes.toList();

    final b = _normalizer.normalizeLine(second).runes.toList();

    return _calculateDistance(a, b);
  }

  int _calculateDistance(List<int> a, List<int> b) {
    // Handle empty strings.
    if (a.isEmpty) return b.length;

    if (b.isEmpty) return a.length;

    // Initialize the first row.
    var previousRow = List<int>.generate(b.length + 1, (index) => index);

    var currentRow = List<int>.filled(b.length + 1, 0);

    // Compare each character.
    for (int i = 1; i <= a.length; i++) {
      currentRow[0] = i;

      for (int j = 1; j <= b.length; j++) {
        final cost = a[i - 1] == b[j - 1] ? 0 : 1;

        final deletion = previousRow[j] + 1;

        final insertion = currentRow[j - 1] + 1;

        final substitution = previousRow[j - 1] + cost;

        currentRow[j] = math.min(math.min(deletion, insertion), substitution);
      }

      // Reuse the two rows to reduce memory usage.
      final temporaryRow = previousRow;

      previousRow = currentRow;

      currentRow = temporaryRow;
    }

    return previousRow[b.length];
  }

  // ================= SIMILARITY SCORE =================

  double similarity(String first, String second) {
    final a = _normalizer.normalizeLine(first).runes.toList();

    final b = _normalizer.normalizeLine(second).runes.toList();

    final distance = _calculateDistance(a, b);

    return _calculateSimilarity(distance, a.length, b.length);
  }

  double _calculateSimilarity(int distance, int firstLength, int secondLength) {
    final maximumLength = math.max(firstLength, secondLength);

    // Both strings are empty.
    if (maximumLength == 0) {
      return 1.0;
    }

    return 1.0 - (distance / maximumLength);
  }

  // ================= RANKED MATCHING =================

  List<NameMatch> rankMatches({
    required String query,
    required Iterable<String> referenceNames,
    double minimumSimilarity = 0.8,
    int maximumResults = 5,
  }) {
    // Validate configuration.
    if (!minimumSimilarity.isFinite ||
        minimumSimilarity < 0 ||
        minimumSimilarity > 1) {
      throw ArgumentError('Minimum similarity must be between 0 and 1.');
    }

    if (maximumResults < 1) {
      throw ArgumentError('Maximum results must be at least 1.');
    }

    final normalizedQuery = _normalizer.normalizeLine(query);

    // Never match an empty medicine name.
    if (normalizedQuery.isEmpty) {
      return const <NameMatch>[];
    }

    final queryCharacters = normalizedQuery.runes.toList();

    final matches = <NameMatch>[];

    final seenReferences = <String>{};

    for (final referenceName in referenceNames) {
      final normalizedReference = _normalizer.normalizeLine(referenceName);

      if (normalizedReference.isEmpty) {
        continue;
      }

      // Remove repeated normalized reference names.
      if (!seenReferences.add(normalizedReference)) {
        continue;
      }

      final referenceCharacters = normalizedReference.runes.toList();

      final distance = _calculateDistance(queryCharacters, referenceCharacters);

      final score = _calculateSimilarity(
        distance,
        queryCharacters.length,
        referenceCharacters.length,
      );

      final isExact = distance == 0;

      // Conservative rules for non-exact suggestions.
      if (!isExact) {
        if (queryCharacters.length < 5 || referenceCharacters.length < 5) {
          continue;
        }

        if (score < minimumSimilarity) {
          continue;
        }
      }

      matches.add(
        NameMatch(
          query: query,
          referenceName: referenceName,
          editDistance: distance,
          similarity: score,
        ),
      );
    }

    // Highest similarity first.
    // Use reference names as a deterministic tie-breaker.
    matches.sort((a, b) {
      final scoreComparison = b.similarity.compareTo(a.similarity);

      if (scoreComparison != 0) {
        return scoreComparison;
      }

      return a.referenceName.compareTo(b.referenceName);
    });

    return List<NameMatch>.unmodifiable(matches.take(maximumResults));
  }
}
