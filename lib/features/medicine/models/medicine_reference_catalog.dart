import 'dart:convert';

import 'medicine_model.dart';

/// An unreviewed US label identity, not a clinically verified product.
class MedicineReference {
  final String sourceRecordId;
  final String brandName;
  final String genericName;
  final String manufacturer;
  final String productNdc;
  final String route;
  final List<String> listedSubstances;

  const MedicineReference({
    required this.sourceRecordId,
    required this.brandName,
    required this.genericName,
    required this.manufacturer,
    required this.productNdc,
    required this.route,
    required this.listedSubstances,
  });

  factory MedicineReference.fromJson(Map<String, dynamic> json) {
    String requiredText(String key) {
      final value = json[key];
      if (value is! String || value.trim().isEmpty) {
        throw FormatException('Invalid reference field: $key');
      }
      return value.trim();
    }

    final substances = json['listed_substances'];
    if (substances is! List ||
        substances.isEmpty ||
        substances.any((value) => value is! String || value.trim().isEmpty)) {
      throw const FormatException('Invalid listed substances.');
    }
    return MedicineReference(
      sourceRecordId: requiredText('source_record_id'),
      brandName: requiredText('brand_name'),
      genericName: requiredText('generic_name'),
      manufacturer: requiredText('manufacturer'),
      productNdc: requiredText('product_ndc'),
      route: requiredText('route'),
      listedSubstances: List.unmodifiable(
        substances.cast<String>().map((s) => s.trim()),
      ),
    );
  }

  Map<String, Object?> toRow() => {
    'source_record_id': sourceRecordId,
    'brand_name': brandName,
    'generic_name': genericName,
    'manufacturer': manufacturer,
    'product_ndc': productNdc,
    'route': route,
    'listed_substances': jsonEncode(listedSubstances),
  };

  factory MedicineReference.fromRow(Map<String, Object?> row) {
    return MedicineReference.fromJson({
      ...row,
      'listed_substances': jsonDecode(row['listed_substances'] as String),
    });
  }

  /// Adapt identity evidence for the existing name matcher. No clinical advice
  /// is imported or inferred from label text.
  Medicine toMedicine() => Medicine(
    id: 'openfda:$sourceRecordId',
    brandName: brandName,
    genericName: genericName,
    activeIngredients: listedSubstances,
    company: manufacturer,
    category: 'US label reference',
    uses: 'Not reviewed',
    dosageInfo: 'Not reviewed',
    sideEffects: 'Not reviewed',
    warnings: 'Unreviewed reference. Not for medication decisions.',
    expiryInfo: 'Check packaging',
    isVerified: false,
    dataSource: 'openFDA · US · SPL $sourceRecordId · NDC $productNdc · $route',
  );
}

class MedicineReferenceCatalog {
  final String revision;
  final List<MedicineReference> records;

  const MedicineReferenceCatalog._(this.revision, this.records);

  factory MedicineReferenceCatalog.fromJson(String content) {
    final json = jsonDecode(content);
    if (json is! Map<String, dynamic> ||
        json['schema_version'] != 1 ||
        json['source_name'] != 'openFDA' ||
        json['source_market'] != 'US' ||
        json['verification_status'] != 'unreviewed' ||
        json['clinical_use_allowed'] != false) {
      throw const FormatException('Unsupported reference catalog.');
    }
    final revision = json['revision'];
    final rawRecords = json['records'];
    if (revision is! String ||
        !RegExp(r'^[a-f0-9]{64}$').hasMatch(revision) ||
        rawRecords is! List ||
        rawRecords.isEmpty) {
      throw const FormatException('Invalid reference catalog metadata.');
    }
    final ids = <String>{};
    final records = <MedicineReference>[];
    for (final raw in rawRecords) {
      if (raw is! Map<String, dynamic>) {
        throw const FormatException('Invalid reference record.');
      }
      final record = MedicineReference.fromJson(raw);
      if (!ids.add(record.sourceRecordId)) {
        throw FormatException('Duplicate source ID: ${record.sourceRecordId}');
      }
      records.add(record);
    }
    return MedicineReferenceCatalog._(revision, List.unmodifiable(records));
  }
}
