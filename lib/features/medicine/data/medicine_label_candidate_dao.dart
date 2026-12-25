import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';

import '../../../core/database/database_constants.dart';
import '../../../core/database/database_helper.dart';
import '../models/medicine_label_candidate.dart';

import 'medicine_label_search_index.dart';

class MedicineLabelCandidateDao {
  final DatabaseHelper _databaseHelper;

  MedicineLabelCandidateDao({DatabaseHelper? databaseHelper})
    : _databaseHelper = databaseHelper ?? DatabaseHelper.instance;

  // Access the database only in debug mode.
  Future<Database> _getDatabase() async {
    if (!kDebugMode) {
      throw UnsupportedError(
        'Medicine label candidate access '
        'is development-only.',
      );
    }

    return _databaseHelper.database;
  }

  // Retrieve all medicine label candidates.
  Future<List<MedicineLabelCandidate>> getAllCandidates() async {
    final db = await _getDatabase();

    final rows = await db.query(
      DatabaseConstants.labelCandidatesTable,
      orderBy: DatabaseConstants.sourceRecordId,
    );

    return rows.map(_mapToCandidate).toList();
  }

  // Retrieve a candidate by source record ID.
  Future<MedicineLabelCandidate?> getCandidateById(
    String sourceRecordId,
  ) async {
    final db = await _getDatabase();

    if (sourceRecordId.trim().isEmpty) {
      return null;
    }

    final rows = await db.query(
      DatabaseConstants.labelCandidatesTable,
      where: '${DatabaseConstants.sourceRecordId} = ?',
      whereArgs: [sourceRecordId],
      limit: 1,
    );

    if (rows.isEmpty) {
      return null;
    }

    return _mapToCandidate(rows.first);
  }

  // OPTIMIZED: Search using SQLite search terms.
  Future<List<MedicineLabelCandidate>> searchCandidates(String query) async {
    final db = await _getDatabase();

    final normalizedQuery = MedicineLabelSearchIndex.normalize(query);

    if (normalizedQuery.isEmpty) {
      return [];
    }

    final rows = await db.rawQuery(
      '''
      SELECT c.*
      FROM ${DatabaseConstants.labelCandidatesTable} AS c

      WHERE c.${DatabaseConstants.sourceRecordId} IN (
        SELECT ${MedicineLabelSearchIndex.recordId}
        FROM ${MedicineLabelSearchIndex.tableName}

        WHERE instr(
          ${MedicineLabelSearchIndex.normalizedTerm},
          ?
        ) > 0
      )

      ORDER BY c.${DatabaseConstants.sourceRecordId}
      ''',
      [normalizedQuery],
    );

    return rows.map(_mapToCandidate).toList();
  }

  // Count the records in the staging table.
  Future<int> getCandidateCount() async {
    final db = await _getDatabase();

    final result = await db.rawQuery(
      'SELECT COUNT(*) '
      'FROM ${DatabaseConstants.labelCandidatesTable}',
    );

    return Sqflite.firstIntValue(result) ?? 0;
  }

  // Convert a SQLite row into a Dart model.
  MedicineLabelCandidate _mapToCandidate(Map<String, Object?> row) {
    final payload = row[DatabaseConstants.payloadJson];

    if (payload is! String) {
      throw const FormatException('Invalid medicine label payload.');
    }

    final decoded = jsonDecode(payload);

    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Medicine label must be a JSON object.');
    }

    final candidate = MedicineLabelCandidate.fromJson(decoded);

    final expected = candidate.toDatabaseMap();

    // Ensure stored metadata matches the payload.
    final metadataColumns = [
      DatabaseConstants.sourceRecordId,
      DatabaseConstants.sourceName,
      DatabaseConstants.sourceMarket,
      DatabaseConstants.verificationStatus,
      DatabaseConstants.clinicalUseAllowed,
    ];

    for (final column in metadataColumns) {
      if (row[column] != expected[column]) {
        throw FormatException('Medicine label metadata mismatch: $column');
      }
    }

    return candidate;
  }
}
