import 'package:flutter_test/flutter_test.dart';

import 'package:mediscan_ai/core/database/database_constants.dart';

import 'package:mediscan_ai/features/medicine/models/medicine_label_candidate.dart';

void main() {
  Map<String, dynamic> createTestJson() {
    return {
      'identity': {
        'brand_names': ['Example Brand'],
        'generic_names': ['Example Ingredient'],
        'manufacturers': ['Example Company'],
        'product_types': [],
        'routes': [],
        'product_ndcs': [],
      },
      'search': {
        'brand_names': ['example brand'],
        'generic_names': ['example ingredient'],
        'manufacturers': ['example company'],
      },
      'label_information': {
        'indications_and_usage': null,
        'dosage_and_administration': null,
        'warnings': null,
        'adverse_reactions': null,
        'drug_interactions': null,
        'contraindications': null,
      },
      'source': {
        'name': 'openFDA',
        'market': 'US',
        'record_id': 'test-label-001',
        'set_id': 'test-set-001',
        'version': '1',
        'effective_time': '20260101',
      },
      'verification_status': 'unreviewed',
      'clinical_use_allowed': false,
    };
  }

  group('Medicine Label Candidate Tests', () {
    test('Creates candidate from valid JSON', () {
      final candidate = MedicineLabelCandidate.fromJson(
        createTestJson(),
      );

      expect(candidate.sourceRecordId, 'test-label-001');

      expect(candidate.brandNames, ['Example Brand']);

      expect(
        candidate.genericNames,
        ['Example Ingredient'],
      );

      expect(candidate.sourceMarket, 'US');

      expect(candidate.clinicalUseAllowed, isFalse);
    });

    test('Converts candidate into SQLite map', () {
      final candidate = MedicineLabelCandidate.fromJson(
        createTestJson(),
      );

      final map = candidate.toDatabaseMap();

      expect(
        map[DatabaseConstants.sourceRecordId],
        'test-label-001',
      );

      expect(
        map[DatabaseConstants.verificationStatus],
        'unreviewed',
      );

      expect(
        map[DatabaseConstants.clinicalUseAllowed],
        0,
      );
    });

    test('Preserves complete processed JSON', () {
      final json = createTestJson();

      final candidate = MedicineLabelCandidate.fromJson(
        json,
      );

      expect(candidate.toJson(), equals(json));
    });

    test('Rejects records allowed for clinical use', () {
      final json = createTestJson();

      json['clinical_use_allowed'] = true;

      expect(
            () => MedicineLabelCandidate.fromJson(json),
        throwsA(isA<FormatException>()),
      );
    });

    test('Rejects verified source records', () {
      final json = createTestJson();

      json['verification_status'] = 'verified';

      expect(
            () => MedicineLabelCandidate.fromJson(json),
        throwsA(isA<FormatException>()),
      );
    });

    test('Rejects missing brand names', () {
      final json = createTestJson();

      json['identity']['brand_names'] = [];

      expect(
            () => MedicineLabelCandidate.fromJson(json),
        throwsA(isA<FormatException>()),
      );
    });

    test('Preserves missing safety information', () {
      final candidate = MedicineLabelCandidate.fromJson(
        createTestJson(),
      );

      final json = candidate.toJson();

      expect(
        json['label_information']['drug_interactions'],
        isNull,
      );

      expect(
        json['label_information']['warnings'],
        isNull,
      );
    });
  });
}