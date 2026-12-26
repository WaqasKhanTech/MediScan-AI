/// Represents one unconfirmed candidate extracted from OCR text.
class MedicineCandidate {
  final String text;

  final String sourceLine;

  const MedicineCandidate({required this.text, required this.sourceLine});
}

/// Contains the candidates generated from a medicine scan.
class MedicineCandidateResult {
  final List<MedicineCandidate> nameCandidates;

  final List<MedicineCandidate> strengthCandidates;

  MedicineCandidateResult({
    required List<MedicineCandidate> nameCandidates,
    required List<MedicineCandidate> strengthCandidates,
  }) : nameCandidates = List.unmodifiable(nameCandidates),
       strengthCandidates = List.unmodifiable(strengthCandidates);

  bool get isEmpty => nameCandidates.isEmpty && strengthCandidates.isEmpty;

  bool get hasNameCandidates => nameCandidates.isNotEmpty;
}
