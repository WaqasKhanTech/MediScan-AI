class OcrResult {
  final String rawText;
  final List<String> lines;
  final String imagePath;
  final int processingTimeMs;

  OcrResult({
    required this.rawText,
    required List<String> lines,
    required this.imagePath,
    required this.processingTimeMs,
  }) : lines = List.unmodifiable(lines);

  bool get isEmpty => rawText.trim().isEmpty;
}
