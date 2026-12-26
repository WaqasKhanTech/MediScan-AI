import '../../medicine/models/medicine_model.dart';
import 'medicine_candidate.dart';
import 'name_match.dart';

/// Identifies which reference field matched the OCR candidate.
enum MedicineNameField { brand, generic }

/// Stores an unconfirmed database match and its evidence.
class MedicineIdentificationMatch {
  final Medicine medicine;

  final MedicineCandidate candidate;

  final NameMatch nameMatch;

  final MedicineNameField matchedField;

  const MedicineIdentificationMatch({
    required this.medicine,
    required this.candidate,
    required this.nameMatch,
    required this.matchedField,
  });

  bool get isExact => nameMatch.isExact;

  double get similarity => nameMatch.similarity;

  double get similarityPercentage => nameMatch.similarityPercentage;
}
