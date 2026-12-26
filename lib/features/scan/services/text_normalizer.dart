class TextNormalizer {
  const TextNormalizer();

  // Matches one or more whitespace characters.
  static final RegExp _whitespacePattern = RegExp(r'\s+');

  // Supports Windows, Linux and macOS line endings.
  static final RegExp _lineBreakPattern = RegExp(r'\r\n|\r|\n');

  // Normalize one line or search phrase.
  String normalizeLine(String text) {
    return text.trim().toLowerCase().replaceAll(_whitespacePattern, ' ');
  }

  // Normalize multiple lines and remove empty ones.
  List<String> normalizeLines(Iterable<String> lines) {
    return lines.map(normalizeLine).where((line) => line.isNotEmpty).toList();
  }

  // Normalize complete text while preserving line boundaries.
  String normalizeText(String text) {
    final lines = text.split(_lineBreakPattern);

    return normalizeLines(lines).join('\n');
  }

  // Split a normalized line into individual tokens.
  List<String> tokenizeLine(String text) {
    final normalized = normalizeLine(text);

    if (normalized.isEmpty) {
      return [];
    }

    return normalized.split(' ');
  }

  // Generate unique normalized phrases for future searching.
  List<String> buildSearchTerms(Iterable<String> lines) {
    final normalizedLines = normalizeLines(lines);

    return normalizedLines.toSet().toList();
  }
}
