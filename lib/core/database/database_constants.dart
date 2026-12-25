class DatabaseConstants {
  // Private constructor
  DatabaseConstants._();

  // Database configuration
  static const String databaseName = 'mediscan.db';
  static const int databaseVersion = 3;

  // Table names
  static const String medicinesTable = 'medicines';

  static const String labelCandidatesTable = 'medicine_label_candidates';

  // Medicine table columns
  static const String id = 'id';
  static const String brandName = 'brand_name';
  static const String genericName = 'generic_name';
  static const String activeIngredients = 'active_ingredients';
  static const String company = 'company';
  static const String category = 'category';
  static const String uses = 'uses';
  static const String dosageInfo = 'dosage_info';
  static const String sideEffects = 'side_effects';
  static const String warnings = 'warnings';
  static const String isVerified = 'is_verified';
  static const String dataSource = 'data_source';

  // Label candidate table columns
  static const String sourceRecordId = 'source_record_id';
  static const String sourceName = 'source_name';
  static const String sourceMarket = 'source_market';
  static const String payloadJson = 'payload_json';

  static const String verificationStatus = 'verification_status';

  static const String clinicalUseAllowed = 'clinical_use_allowed';
}
