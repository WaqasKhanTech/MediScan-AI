import 'dart:convert';

import 'package:mediscan_ai/core/database/database_constants.dart';

class MedicineLabelCandidate {
  final String sourceRecordId;
  final String sourceName;
  final String sourceMarket;

  final List<String> brandNames;
  final List<String> genericNames;
  final List<String> manufacturers;

  final String payloadJson;

  final String verificationStatus;
  final bool clinicalUseAllowed;

  const MedicineLabelCandidate._({
    required this.sourceRecordId,
    required this.sourceName,
    required this.sourceMarket,
    required this.brandNames,
    required this.genericNames,
    required this.manufacturers,
    required this.payloadJson,
    required this.verificationStatus,
    required this.clinicalUseAllowed,
  });

  // Create a label candidate from processed JSON.
  factory MedicineLabelCandidate.fromJson(
      Map<String, dynamic> json,
      ) {
    final identity = _readObject(json['identity'], 'identity');

    final source = _readObject(json['source'], 'source');

    final search = _readObject(json['search'], 'search');

    final labelInformation = _readObject(
      json['label_information'],
      'label_information',
    );

    final sourceRecordId = _readText(
      source['record_id'],
      'source.record_id',
    );

    final sourceName = _readText(
      source['name'],
      'source.name',
    );

    final sourceMarket = _readText(
      source['market'],
      'source.market',
    );

    final brandNames = _readTextList(
      identity['brand_names'],
      'identity.brand_names',
    );

    final genericNames = _readTextList(
      identity['generic_names'],
      'identity.generic_names',
    );

    final manufacturers = _readTextList(
      identity['manufacturers'],
      'identity.manufacturers',
    );

    // Validate the normalized search fields.
    for (final field in [
      'brand_names',
      'generic_names',
      'manufacturers',
    ]) {
      _readTextList(search[field], 'search.$field');
    }

    // Validate the label information structure.
    for (final field in [
      'indications_and_usage',
      'dosage_and_administration',
      'warnings',
      'adverse_reactions',
      'drug_interactions',
      'contraindications',
    ]) {
      if (!labelInformation.containsKey(field)) {
        throw FormatException(
          'Missing label_information.$field',
        );
      }

      final value = labelInformation[field];

      if (value != null) {
        _readTextList(value, 'label_information.$field');
      }
    }

    // Only accept records from our current dataset source.
    if (sourceName != 'openFDA') {
      throw const FormatException(
        'Unsupported data source.',
      );
    }

    if (sourceMarket != 'US') {
      throw const FormatException(
        'Unsupported source market.',
      );
    }

    // Enforce staging safety rules.
    if (json['verification_status'] != 'unreviewed') {
      throw const FormatException(
        'Label candidate must be unreviewed.',
      );
    }

    if (json['clinical_use_allowed'] != false) {
      throw const FormatException(
        'Clinical use must not be allowed.',
      );
    }

    return MedicineLabelCandidate._(
      sourceRecordId: sourceRecordId,
      sourceName: sourceName,
      sourceMarket: sourceMarket,
      brandNames: List.unmodifiable(brandNames),
      genericNames: List.unmodifiable(genericNames),
      manufacturers: List.unmodifiable(manufacturers),
      payloadJson: jsonEncode(json),
      verificationStatus: 'unreviewed',
      clinicalUseAllowed: false,
    );
  }

  // Convert the model into a SQLite-compatible map.
  Map<String, Object?> toDatabaseMap() {
    return {
      DatabaseConstants.sourceRecordId: sourceRecordId,
      DatabaseConstants.sourceName: sourceName,
      DatabaseConstants.sourceMarket: sourceMarket,
      DatabaseConstants.payloadJson: payloadJson,
      DatabaseConstants.verificationStatus:
      verificationStatus,
      DatabaseConstants.clinicalUseAllowed:
      clinicalUseAllowed ? 1 : 0,
    };
  }

  // Recover the complete structured JSON record.
  Map<String, dynamic> toJson() {
    return jsonDecode(payloadJson) as Map<String, dynamic>;
  }

  // Validate a JSON object.
  static Map<String, dynamic> _readObject(
      Object? value,
      String field,
      ) {
    if (value is! Map<String, dynamic>) {
      throw FormatException('Invalid object: $field');
    }

    return value;
  }

  // Validate required text.
  static String _readText(
      Object? value,
      String field,
      ) {
    if (value is! String || value.trim().isEmpty) {
      throw FormatException(
        'Missing or invalid field: $field',
      );
    }

    return value;
  }

  // Validate non-empty lists of text.
  static List<String> _readTextList(
      Object? value,
      String field,
      ) {
    if (value is! List || value.isEmpty) {
      throw FormatException('Invalid list: $field');
    }

    final result = <String>[];

    for (final item in value) {
      result.add(_readText(item, field));
    }

    return result;
  }
}