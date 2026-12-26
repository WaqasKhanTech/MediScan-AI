import 'package:flutter_test/flutter_test.dart';

import 'package:mediscan_ai/features/scan/services/string_matcher.dart';

void main() {
  const matcher = StringMatcher();

  group('StringMatcher', () {
    test('Recognizes normalized exact matches', () {
      expect(matcher.isExactMatch(' PANADOL ', 'panadol'), isTrue);

      expect(matcher.editDistance('PANADOL', 'panadol'), 0);
    });

    test('Counts character insertion', () {
      expect(matcher.editDistance('panado', 'panadol'), 1);
    });

    test('Counts character deletion', () {
      expect(matcher.editDistance('panadoll', 'panadol'), 1);
    });

    test('Counts character substitution', () {
      expect(matcher.editDistance('panad0l', 'panadol'), 1);
    });

    test('Handles character transposition', () {
      expect(matcher.editDistance('ab', 'ba'), 2);
    });

    test('Handles two empty strings', () {
      expect(matcher.editDistance('', ''), 0);
      expect(matcher.similarity('', ''), 1.0);
      expect(matcher.isExactMatch('', ''), isFalse);
    });

    test('Handles one empty string', () {
      expect(matcher.editDistance('', 'panadol'), 7);

      expect(matcher.similarity('', 'panadol'), 0.0);
    });

    test('Calculates normalized similarity', () {
      expect(
        matcher.similarity('panad0l', 'panadol'),
        closeTo(6 / 7, 0.000001),
      );
    });

    test('Normalizes casing and repeated whitespace', () {
      expect(matcher.similarity(' PANADOL   ADVANCE ', 'panadol advance'), 1.0);
    });

    test('Does not rank empty medicine names', () {
      final results = matcher.rankMatches(
        query: '   ',
        referenceNames: ['Panadol', ''],
      );

      expect(results, isEmpty);
    });

    test('Ranks exact matches before fuzzy matches', () {
      final results = matcher.rankMatches(
        query: 'panadol',
        referenceNames: ['Panadoll', 'Panadol'],
      );

      expect(results.length, 2);

      expect(results.first.referenceName, 'Panadol');

      expect(results.first.isExact, isTrue);
      expect(results.last.isExact, isFalse);
    });

    test('Excludes matches below similarity threshold', () {
      final results = matcher.rankMatches(
        query: 'panad0l',
        referenceNames: ['Panadol'],
        minimumSimilarity: 0.9,
      );

      expect(results, isEmpty);
    });

    test('Excludes short fuzzy matches', () {
      final results = matcher.rankMatches(
        query: 'abc',
        referenceNames: ['abd'],
        minimumSimilarity: 0.0,
      );

      expect(results, isEmpty);
    });

    test('Removes duplicate normalized reference names', () {
      final results = matcher.rankMatches(
        query: 'panadol',
        referenceNames: ['PANADOL', 'panadol', ' Panadol '],
      );

      expect(results.length, 1);
    });

    test('Preserves original query and reference name', () {
      final results = matcher.rankMatches(
        query: 'PANAD0L',
        referenceNames: ['Panadol'],
      );

      expect(results.first.query, 'PANAD0L');

      expect(results.first.referenceName, 'Panadol');

      expect(results.first.isExact, isFalse);
    });

    test('Respects maximum result count', () {
      final results = matcher.rankMatches(
        query: 'panadol',
        referenceNames: ['Panadol', 'Panadoll', 'Panadolx'],
        maximumResults: 2,
      );

      expect(results.length, 2);
    });

    test('Rejects invalid configuration', () {
      expect(
        () => matcher.rankMatches(
          query: 'panadol',
          referenceNames: ['Panadol'],
          minimumSimilarity: 1.5,
        ),
        throwsArgumentError,
      );

      expect(
        () => matcher.rankMatches(
          query: 'panadol',
          referenceNames: ['Panadol'],
          maximumResults: 0,
        ),
        throwsArgumentError,
      );
    });

    test('Returns no matches for unrelated references', () {
      final results = matcher.rankMatches(
        query: 'panadol',
        referenceNames: ['xyzabc', 'qwerty'],
      );

      expect(results, isEmpty);
    });
  });
}
