import '../../medicine/models/medicine_model.dart';
import '../models/medicine_candidate.dart';
import '../models/medicine_identification_match.dart';
import 'numeric_matcher.dart';
import 'string_matcher.dart';

/// Connects OCR name candidates to reference medicine records.
class MedicineIdentificationService {
  final Future<List<Medicine>> Function() _loadMedicines;

  final StringMatcher _matcher;
  static const _numbers = NumericMatcher();

  MedicineIdentificationService({
    required Future<List<Medicine>> Function() loadMedicines,
    StringMatcher matcher = const StringMatcher(),
  }) : _loadMedicines = loadMedicines,
       _matcher = matcher;

  // ================= MEDICINE IDENTIFICATION =================

  Future<List<MedicineIdentificationMatch>> identify(
    Iterable<MedicineCandidate> nameCandidates,
  ) async {
    // Ignore empty OCR candidates.
    final candidates = nameCandidates
        .where((candidate) => candidate.text.trim().isNotEmpty)
        .toList();

    // Avoid unnecessary database access.
    if (candidates.isEmpty) {
      return const <MedicineIdentificationMatch>[];
    }

    // Retrieve reference records through the injected loader.
    final medicines = await _loadMedicines();

    final results = <MedicineIdentificationMatch>[];

    // Compare each database record.
    for (final medicine in medicines) {
      MedicineIdentificationMatch? bestMatch;

      // Compare every OCR candidate with this medicine.
      for (final candidate in candidates) {
        final references = <MedicineNameField, String>{
          MedicineNameField.brand: medicine.brandName,
          MedicineNameField.generic: medicine.genericName,
        };

        // Compare both brand and generic names.
        for (final entry in references.entries) {
          final matches = _matcher.rankMatches(
            query: candidate.text,
            referenceNames: [entry.value],
            minimumSimilarity: 0.8,
            maximumResults: 1,
          );

          if (matches.isEmpty) {
            continue;
          }

          // A conflict rules out this pair only. Keep checking other evidence.
          if (_numbers.compare(candidate.text, entry.value) ==
              NumericAssessment.conflict) {
            continue;
          }

          final currentMatch = MedicineIdentificationMatch(
            medicine: medicine,
            candidate: candidate,
            nameMatch: matches.first,
            matchedField: entry.key,
          );

          // Preserve the strongest name-match evidence
          // for this particular database record.
          if (bestMatch == null ||
              currentMatch.similarity > bestMatch.similarity) {
            bestMatch = currentMatch;
          }
        }
      }

      if (bestMatch != null) {
        results.add(bestMatch);
      }
    }

    // Rank by descending string similarity.
    results.sort((a, b) {
      final comparison = b.similarity.compareTo(a.similarity);

      if (comparison != 0) {
        return comparison;
      }

      // Deterministic tie-breaker.
      // This does not mean one tied medicine is more likely.
      return a.medicine.id.compareTo(b.medicine.id);
    });

    // Return read-only results.
    return List<MedicineIdentificationMatch>.unmodifiable(results);
  }
}
