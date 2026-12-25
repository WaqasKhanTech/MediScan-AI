import 'package:flutter/foundation.dart';

import '../models/medicine_label_candidate.dart';
import 'medicine_label_candidate_dao.dart';

class MedicineLabelCandidateRepository {
  final MedicineLabelCandidateDao _dao;

  // Constructor with dependency injection.
  MedicineLabelCandidateRepository({MedicineLabelCandidateDao? dao})
    : _dao = dao ?? MedicineLabelCandidateDao();

  // Ensure access is limited to development mode.
  void _ensureDevelopmentMode() {
    if (!kDebugMode) {
      throw UnsupportedError(
        'Medicine label candidate access '
        'is development-only.',
      );
    }
  }

  // Retrieve all medicine label candidates.
  Future<List<MedicineLabelCandidate>> getAllCandidates() async {
    _ensureDevelopmentMode();

    return _dao.getAllCandidates();
  }

  // Retrieve a candidate using its source record ID.
  Future<MedicineLabelCandidate?> getCandidateById(
    String sourceRecordId,
  ) async {
    _ensureDevelopmentMode();

    final cleanedId = sourceRecordId.trim();

    if (cleanedId.isEmpty) {
      return null;
    }

    return _dao.getCandidateById(cleanedId);
  }

  // Search by brand, generic name or manufacturer.
  Future<List<MedicineLabelCandidate>> searchCandidates(String query) async {
    _ensureDevelopmentMode();

    final cleanedQuery = query.trim();

    if (cleanedQuery.isEmpty) {
      return [];
    }

    return _dao.searchCandidates(cleanedQuery);
  }

  // Retrieve total candidate count.
  Future<int> getCandidateCount() async {
    _ensureDevelopmentMode();

    return _dao.getCandidateCount();
  }
}
