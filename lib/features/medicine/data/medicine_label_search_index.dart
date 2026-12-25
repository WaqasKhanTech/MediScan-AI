import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';

import '../../../core/database/database_constants.dart';
import '../models/medicine_label_candidate.dart';

class MedicineLabelSearchIndex {
  static const String tableName = 'medicine_label_search_terms';

  static const String recordId = 'source_record_id';

  static const String searchField = 'search_field';

  static const String normalizedTerm = 'normalized_term';

  static const int _batchSize = 25;

  // Keep the existing DAO normalization behavior.
  static String normalize(String value) {
    return value.trim().replaceAll(RegExp(r'\s+'), ' ').toLowerCase();
  }

  // Create search table and populate existing terms.
  static Future<void> createAndBackfill(Database db) async {
    await db.execute('''
      CREATE TABLE $tableName (
        $recordId TEXT NOT NULL,

        $searchField TEXT NOT NULL
          CHECK (
            $searchField IN (
              'brand',
              'generic',
              'manufacturer'
            )
          ),

        $normalizedTerm TEXT NOT NULL,

        PRIMARY KEY (
          $recordId,
          $searchField,
          $normalizedTerm
        ),

        FOREIGN KEY ($recordId)
          REFERENCES
          ${DatabaseConstants.labelCandidatesTable}
          (${DatabaseConstants.sourceRecordId})
          ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE INDEX idx_label_search_term
      ON $tableName ($normalizedTerm)
    ''');

    int processedRecords = 0;

    String? lastRecordId;

    // Process existing records in small batches.
    while (true) {
      final rows = await db.query(
        DatabaseConstants.labelCandidatesTable,
        columns: [
          DatabaseConstants.sourceRecordId,
          DatabaseConstants.payloadJson,
        ],
        where: lastRecordId == null
            ? null
            : '${DatabaseConstants.sourceRecordId} > ?',
        whereArgs: lastRecordId == null ? null : [lastRecordId],
        orderBy: DatabaseConstants.sourceRecordId,
        limit: _batchSize,
      );

      if (rows.isEmpty) {
        break;
      }

      final batch = db.batch();

      for (final row in rows) {
        final payload = row[DatabaseConstants.payloadJson];

        if (payload is! String) {
          throw const FormatException('Invalid stored label payload.');
        }

        final decoded = jsonDecode(payload);

        if (decoded is! Map<String, dynamic>) {
          throw const FormatException('Invalid stored label structure.');
        }

        final candidate = MedicineLabelCandidate.fromJson(decoded);

        if (candidate.sourceRecordId != row[DatabaseConstants.sourceRecordId]) {
          throw const FormatException(
            'Stored source ID does not match payload.',
          );
        }

        addCandidateTerms(batch, candidate);

        processedRecords++;
      }

      await batch.commit(noResult: true);

      lastRecordId = rows.last[DatabaseConstants.sourceRecordId] as String;
    }

    final result = await db.rawQuery('SELECT COUNT(*) FROM $tableName');

    final termCount = Sqflite.firstIntValue(result) ?? 0;

    if (kDebugMode) {
      debugPrint('Medicine label search index created.');

      debugPrint('Indexed candidate records: $processedRecords');

      debugPrint('Total normalized search terms: $termCount');
    }
  }

  // Add normalized values for one candidate.
  static void addCandidateTerms(Batch batch, MedicineLabelCandidate candidate) {
    final fields = <String, List<String>>{
      'brand': candidate.brandNames,
      'generic': candidate.genericNames,
      'manufacturer': candidate.manufacturers,
    };

    for (final entry in fields.entries) {
      final terms = entry.value
          .map(normalize)
          .where((value) => value.isNotEmpty)
          .toSet();

      for (final term in terms) {
        batch.insert(tableName, {
          recordId: candidate.sourceRecordId,
          searchField: entry.key,
          normalizedTerm: term,
        });
      }
    }
  }

  // Synchronize search terms within an existing transaction.
  static Future<void> synchronizeCandidate(
    Transaction transaction,
    MedicineLabelCandidate candidate,
  ) async {
    final batch = transaction.batch();

    batch.delete(
      tableName,
      where: '$recordId = ?',
      whereArgs: [candidate.sourceRecordId],
    );

    addCandidateTerms(batch, candidate);

    await batch.commit(noResult: true);
  }
}
