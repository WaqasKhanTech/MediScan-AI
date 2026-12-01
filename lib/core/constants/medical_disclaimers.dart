/// Central medical safety notices used across MediScan AI screens.
class MedicalDisclaimers {
  MedicalDisclaimers._();

  static const String generalSupportNotice =
      'MediScan AI is an educational and healthcare-support tool, not a '
      'replacement for a qualified doctor or pharmacist.';

  static const String interactionCoverageNotice =
      'Interaction checks are based on the currently loaded dataset and may '
      'not include all possible medicine interactions. Always consult a '
      'healthcare professional.';

  static const String allergyCautionNotice =
      'Allergy alerts depend on your saved profile and ingredient data. '
      'Always verify medicine labels and consult a doctor if unsure.';
}
