import '../models/medicine_candidate.dart';
import 'text_normalizer.dart';

/// Generates unconfirmed name and strength candidates from OCR lines.
class MedicineCandidateExtractor {
  final TextNormalizer _normalizer;

  const MedicineCandidateExtractor({
    TextNormalizer normalizer = const TextNormalizer(),
  }) : _normalizer = normalizer;

  // ================= REGULAR EXPRESSIONS =================

  // Recognizes selected numeric strength and concentration formats.
  static final RegExp _strengthPattern = RegExp(
    r'(?<![a-z0-9.,/+\-])'
    r'\d+(?:\.\d+)?\s*'
    r'(?:mcg|[µμ]g|mg|g)'
    r'(?:\s*/\s*(?:\d+(?:\.\d+)?\s*)?ml)?'
    r'(?![a-z0-9]|\s*/)',
  );

  // Identifies common packaging metadata lines.
  static final RegExp _ignoredLinePattern = RegExp(
    r'^(?:batch|lot|exp|expiry|mfg|manufactured|'
    r'price|mrp|store|keep|warning|directions|dosage)\b',
  );

  // Identifies standalone packaging or dosage-form descriptions.
  static final RegExp _packagingPattern = RegExp(
    r'^(?:film[- ]coated tablets?|tablets?|capsules?|'
    r'syrup|cream|oral solution)$',
  );

  // Removes common dosage-form suffixes from candidate names.
  static final RegExp _formSuffixPattern = RegExp(
    r'\s+(?:film[- ]coated tablets?|tablets?|capsules?)$',
  );

  // Supported name phrase format.
  static final RegExp _namePattern = RegExp(
    r'^[a-z][a-z0-9]*(?:[ -][a-z0-9]+)*\+?$',
  );

  // Finds leftover unit words in an invalid candidate name.
  static final RegExp _leftoverUnitPattern = RegExp(
    r'(?:^|\s)(?:mg|mcg|[µμ]g|g|ml)(?:\s|$)',
  );

  // Helps reject malformed compact strength-like text,
  // such as s00mg.
  static final RegExp _malformedStrengthPattern = RegExp(
    r'\b[a-z0-9]*\d[a-z0-9]*(?:mcg|mg|ml|g)\b',
  );

  // ================= MAIN EXTRACTION METHOD =================

  MedicineCandidateResult extract(Iterable<String> lines) {
    final nameCandidates = <MedicineCandidate>[];

    final strengthCandidates = <MedicineCandidate>[];

    final seenNames = <String>{};

    final seenStrengths = <String>{};

    for (final sourceLine in lines) {
      // Step 1: Normalize the current OCR line.
      final line = _normalizer.normalizeLine(sourceLine);

      // Step 2: Skip empty and common metadata lines.
      if (line.isEmpty || _ignoredLinePattern.hasMatch(line)) {
        continue;
      }

      // Step 3: Extract strength-like expressions.
      final strengthMatches = _strengthPattern.allMatches(line);

      for (final match in strengthMatches) {
        final strength = match.group(0);

        if (strength == null) continue;

        // Add only unique strength candidates.
        if (seenStrengths.add(strength)) {
          strengthCandidates.add(
            MedicineCandidate(text: strength, sourceLine: sourceLine),
          );
        }
      }

      // Step 4: Remove recognized strengths from the name phrase.
      var possibleName = line.replaceAll(_strengthPattern, ' ');

      possibleName = _normalizer.normalizeLine(possibleName);

      // Step 5: Skip standalone packaging descriptions.
      if (_packagingPattern.hasMatch(possibleName)) {
        continue;
      }

      // Step 6: Remove common dosage-form suffixes.
      possibleName = possibleName.replaceAll(_formSuffixPattern, '');

      possibleName = _normalizer.normalizeLine(possibleName);

      // Step 7: Check whether the phrase is a usable name candidate.
      if (!_isValidNameCandidate(possibleName)) {
        continue;
      }

      // Step 8: Add the candidate if it is not a duplicate.
      if (seenNames.add(possibleName)) {
        nameCandidates.add(
          MedicineCandidate(text: possibleName, sourceLine: sourceLine),
        );
      }
    }

    // Step 9: Return all extracted candidates.
    return MedicineCandidateResult(
      nameCandidates: nameCandidates,
      strengthCandidates: strengthCandidates,
    );
  }

  // ================= NAME CANDIDATE VALIDATION =================

  bool _isValidNameCandidate(String text) {
    if (text.isEmpty) {
      return false;
    }

    if (_leftoverUnitPattern.hasMatch(text)) {
      return false;
    }

    if (_malformedStrengthPattern.hasMatch(text)) {
      return false;
    }

    // Avoid excessively long candidate phrases.
    if (text.length > 80) {
      return false;
    }

    final tokens = _normalizer.tokenizeLine(text);

    // Limit candidate phrases to six tokens.
    if (tokens.length > 6) {
      return false;
    }

    return _namePattern.hasMatch(text);
  }
}
