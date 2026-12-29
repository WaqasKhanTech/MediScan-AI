import 'text_normalizer.dart';

enum NumericAssessment { compatible, conflict, insufficientInformation }

/// Only the seeded demo catalog defines a two-digit name suffix as an ID.
/// Never infer a strength, dose or package size from an arbitrary number.
class NumericMatcher {
  const NumericMatcher();

  static const _normalizer = TextNormalizer();
  static final _reference = RegExp(r'^demo (?:medicine|generic) ([0-9]{2})$');
  static final _candidate = RegExp(r'^demo [a-z0-9]+ ([0-9]{2})$');

  NumericAssessment compare(String candidate, String reference) {
    final expected = _reference
        .firstMatch(_normalizer.normalizeLine(reference))
        ?.group(1);
    final observed = _candidate
        .firstMatch(_normalizer.normalizeLine(candidate))
        ?.group(1);

    if (expected == null || observed == null) {
      return NumericAssessment.insufficientInformation;
    }
    return observed == expected
        ? NumericAssessment.compatible
        : NumericAssessment.conflict;
  }
}
