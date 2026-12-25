import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';

import 'package:mediscan_ai/core/database/database_constants.dart';
import 'package:mediscan_ai/core/database/database_helper.dart';

import '../models/medicine_label_candidate.dart';
import 'medicine_label_search_index.dart';

// Represents the result of a completed import.
class MedicineLabelImportResult {
  final int totalRecords;
  final int insertedRecords;
  final int skippedRecords;

  const MedicineLabelImportResult({
    required this.totalRecords,
    required this.insertedRecords,
    required this.skippedRecords,
  });
}

// Imports unreviewed medicine labeling records.
class MedicineLabelImporter {
  final DatabaseHelper _databaseHelper;

  MedicineLabelImporter({DatabaseHelper? databaseHelper})
    : _databaseHelper = databaseHelper ?? DatabaseHelper.instance;

  // Import a processed JSON dataset.
  Future<MedicineLabelImportResult> importJson(String jsonContent) async {
    // Do not allow this development importer
    // in release builds.
    if (!kDebugMode) {
      throw UnsupportedError(
        'Dataset importing is available only in debug mode.',
      );
    }

    final decoded = jsonDecode(jsonContent);

    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Invalid dataset structure.');
    }

    // Validate the dataset schema version.
    if (decoded['schema_version'] != 1) {
      throw const FormatException('Unsupported dataset schema version.');
    }

    // Supported dataset source files.
    const allowedSourceFiles = <String>{
      'openfda_targeted_raw.json',
      'openfda_expanded_raw.json',
    };

    if (!allowedSourceFiles.contains(decoded['source_file'])) {
      throw const FormatException('Unsupported dataset source file.');
    }

    final records = decoded['records'];

    if (records is! List || records.isEmpty) {
      throw const FormatException('Dataset contains no records.');
    }

    // Confirm that the record count matches.
    if (decoded['record_count'] != records.length) {
      throw const FormatException('Dataset record count does not match.');
    }

    final candidates = <MedicineLabelCandidate>[];

    final seenIds = <String>{};

    // Validate every record before writing to SQLite.
    for (final record in records) {
      if (record is! Map<String, dynamic>) {
        throw const FormatException('Invalid labeling record.');
      }

      final candidate = MedicineLabelCandidate.fromJson(record);

      if (!seenIds.add(candidate.sourceRecordId)) {
        throw FormatException(
          'Repeated source ID: '
          '${candidate.sourceRecordId}',
        );
      }

      candidates.add(candidate);
    }

    final db = await _databaseHelper.database;

    // Perform all database operations
    // in one transaction.
    return db.transaction((txn) async {
      int insertedRecords = 0;
      int skippedRecords = 0;

      for (final candidate in candidates) {
        final values = candidate.toDatabaseMap();

        final existing = await txn.query(
          DatabaseConstants.labelCandidatesTable,
          where: '${DatabaseConstants.sourceRecordId} = ?',
          whereArgs: [candidate.sourceRecordId],
          limit: 1,
        );

        // Handle existing records.
        if (existing.isNotEmpty) {
          final identical = values.entries.every(
            (entry) => existing.first[entry.key] == entry.value,
          );

          // Reject conflicting records.
          if (!identical) {
            throw StateError(
              'Conflicting record with source ID: '
              '${candidate.sourceRecordId}',
            );
          }

          // NEW: Synchronize search terms for
          // an identical existing candidate.
          await MedicineLabelSearchIndex.synchronizeCandidate(txn, candidate);

          skippedRecords++;

          continue;
        }

        // Insert a new medicine label candidate.
        await txn.insert(
          DatabaseConstants.labelCandidatesTable,
          values,
          conflictAlgorithm: ConflictAlgorithm.abort,
        );

        // NEW: Generate search terms for
        // the newly inserted candidate.
        await MedicineLabelSearchIndex.synchronizeCandidate(txn, candidate);

        insertedRecords++;
      }

      return MedicineLabelImportResult(
        totalRecords: candidates.length,
        insertedRecords: insertedRecords,
        skippedRecords: skippedRecords,
      );
    });
  }
}
