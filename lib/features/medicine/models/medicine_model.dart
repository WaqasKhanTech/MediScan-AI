import 'package:mediscan_ai/core/errors/app_exception.dart';

/// Represents a medicine record in MediScan AI.
///
/// Includes medical safety metadata ([isVerified] and [dataSource]) so the app
/// always distinguishes verified clinical references from sample data.
class Medicine {
  final String id;
  final String brandName;
  final String genericName;
  final List<String> activeIngredients;
  final String company;
  final String category;
  final String uses;
  final String dosageInfo;
  final String sideEffects;
  final String warnings;
  final String expiryInfo;
  final bool isVerified;
  final String dataSource;

  const Medicine({
    required this.id,
    required this.brandName,
    required this.genericName,
    required this.activeIngredients,
    required this.company,
    required this.category,
    required this.uses,
    required this.dosageInfo,
    required this.sideEffects,
    required this.warnings,
    required this.expiryInfo,
    this.isVerified = false,
    this.dataSource = 'Sample Dataset',
  });

  /// Creates a [Medicine] from a JSON or database map and validates required fields.
  factory Medicine.fromJson(Map<String, dynamic> json) {
    final medicine = Medicine(
      id: _readRequiredText(json['id'], fieldName: 'id'),
      brandName: _readRequiredText(json['brand_name'], fieldName: 'brand_name'),
      genericName: _readRequiredText(
        json['generic_name'],
        fieldName: 'generic_name',
      ),
      activeIngredients: _parseIngredients(json['active_ingredients']),
      company: _readOptionalText(json['company'], fallback: 'Unknown'),
      category: _readOptionalText(json['category'], fallback: 'General'),
      uses: _readOptionalText(json['uses'], fallback: 'Not specified'),
      dosageInfo: _readOptionalText(
        json['dosage_info'],
        fallback: 'Consult a doctor or pharmacist',
      ),
      sideEffects: _readOptionalText(
        json['side_effects'],
        fallback: 'Not listed',
      ),
      warnings: _readOptionalText(
        json['warnings'],
        fallback: 'Consult a healthcare professional before use',
      ),
      expiryInfo: _readOptionalText(
        json['expiry_info'],
        fallback: 'Check packaging',
      ),
      isVerified: _parseBool(json['is_verified']),
      dataSource: _readOptionalText(
        json['data_source'],
        fallback: 'Sample Dataset',
      ),
    );

    medicine.validate();
    return medicine;
  }

  /// Converts this [Medicine] into a JSON-compatible map.
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'brand_name': brandName,
      'generic_name': genericName,
      'active_ingredients': activeIngredients,
      'company': company,
      'category': category,
      'uses': uses,
      'dosage_info': dosageInfo,
      'side_effects': sideEffects,
      'warnings': warnings,
      'expiry_info': expiryInfo,
      'is_verified': isVerified,
      'data_source': dataSource,
    };
  }

  /// Validates critical medical identity fields before saving or displaying.
  void validate() {
    if (id.trim().isEmpty) {
      throw const ValidationException('Medicine id cannot be empty.');
    }
    if (brandName.trim().isEmpty) {
      throw const ValidationException('Medicine brand name cannot be empty.');
    }
    if (genericName.trim().isEmpty) {
      throw const ValidationException('Medicine generic name cannot be empty.');
    }
    if (activeIngredients.isEmpty) {
      throw const ValidationException(
        'Medicine must list at least one active ingredient.',
      );
    }
  }

  /// Returns a modified copy of this [Medicine] without mutating the original.
  Medicine copyWith({
    String? id,
    String? brandName,
    String? genericName,
    List<String>? activeIngredients,
    String? company,
    String? category,
    String? uses,
    String? dosageInfo,
    String? sideEffects,
    String? warnings,
    String? expiryInfo,
    bool? isVerified,
    String? dataSource,
  }) {
    return Medicine(
      id: id ?? this.id,
      brandName: brandName ?? this.brandName,
      genericName: genericName ?? this.genericName,
      activeIngredients: activeIngredients ?? this.activeIngredients,
      company: company ?? this.company,
      category: category ?? this.category,
      uses: uses ?? this.uses,
      dosageInfo: dosageInfo ?? this.dosageInfo,
      sideEffects: sideEffects ?? this.sideEffects,
      warnings: warnings ?? this.warnings,
      expiryInfo: expiryInfo ?? this.expiryInfo,
      isVerified: isVerified ?? this.isVerified,
      dataSource: dataSource ?? this.dataSource,
    );
  }

  static String _readRequiredText(
    dynamic value, {
    required String fieldName,
  }) {
    final text = value?.toString().trim() ?? '';
    if (text.isEmpty) {
      throw ValidationException('Missing or empty required field: $fieldName');
    }
    return text;
  }

  static String _readOptionalText(dynamic value, {required String fallback}) {
    final text = value?.toString().trim() ?? '';
    return text.isEmpty ? fallback : text;
  }

  static List<String> _parseIngredients(dynamic raw) {
    if (raw is List) {
      return raw
          .map((item) => item.toString().trim())
          .where((item) => item.isNotEmpty)
          .toList();
    }
    if (raw is String) {
      return raw
          .split(',')
          .map((item) => item.trim())
          .where((item) => item.isNotEmpty)
          .toList();
    }
    return const [];
  }

  static bool _parseBool(dynamic value) {
    if (value is bool) return value;
    if (value is int) return value == 1;
    if (value is String) return value.toLowerCase() == 'true' || value == '1';
    return false;
  }

  @override
  String toString() {
    return 'Medicine(id: $id, brandName: $brandName, genericName: $genericName)';
  }
}
