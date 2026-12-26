/// Represents an unconfirmed text match between an OCR
/// candidate and a reference medicine name.
class NameMatch {
  final String query;

  final String referenceName;

  final int editDistance;

  final double similarity;

  const NameMatch({
    required this.query,
    required this.referenceName,
    required this.editDistance,
    required this.similarity,
  });

  bool get isExact => editDistance == 0;

  double get similarityPercentage => similarity * 100;
}
