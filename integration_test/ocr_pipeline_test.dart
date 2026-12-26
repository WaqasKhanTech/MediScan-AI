import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import 'package:mediscan_ai/core/database/database_helper.dart';
import 'package:mediscan_ai/core/database/medicine_seeder.dart';

import 'package:mediscan_ai/features/medicine/data/medicine_dao.dart';
import 'package:mediscan_ai/features/medicine/data/medicine_repository.dart';

import 'package:mediscan_ai/features/scan/models/match_assessment.dart';
import 'package:mediscan_ai/features/scan/models/scan_result_data.dart';

import 'package:mediscan_ai/features/scan/services/mlkit_ocr_service.dart';
import 'package:mediscan_ai/features/scan/services/text_normalizer.dart';
import 'package:mediscan_ai/features/scan/services/medicine_candidate_extractor.dart';
import 'package:mediscan_ai/features/scan/services/medicine_identification_service.dart';
import 'package:mediscan_ai/features/scan/services/match_assessment_service.dart';

import 'package:mediscan_ai/features/scan/medicine_scan_result_screen.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'Real OCR image reaches SQLite identification and results screen',
    (tester) async {
      // ================= TEMPORARY STORAGE =================

      final tempDirectory = await Directory.systemTemp.createTemp(
        'mediscan_ocr_test_',
      );

      addTearDown(() async {
        if (await tempDirectory.exists()) {
          await tempDirectory.delete(recursive: true);
        }
      });

      // ================= ISOLATED DATABASE =================

      final databaseDirectory = await getDatabasesPath();

      final databasePath = p.join(
        databaseDirectory,
        'ocr_pipeline_'
        '${DateTime.now().microsecondsSinceEpoch}.db',
      );

      final helper = DatabaseHelper.forTesting(databasePath);

      final database = await helper.database;

      addTearDown(() async {
        await database.close();

        await deleteDatabase(databasePath);
      });

      // Insert fictional development medicine records.
      await MedicineSeeder.seed(database);

      final dao = MedicineDao(databaseHelper: helper);

      final repository = MedicineRepository(medicineDao: dao);

      // ================= GENERATE TEST IMAGE =================

      final imagePath = p.join(tempDirectory.path, 'demo_medicine_03.png');

      await _createTestImage(imagePath);

      expect(await File(imagePath).exists(), isTrue);

      // ================= REAL OCR PROCESSING =================

      final ocrService = MlKitOcrService();

      final ocrResult = await ocrService.recognizeText(imagePath);

      expect(ocrResult.isEmpty, isFalse);

      expect(ocrResult.lines, isNotEmpty);

      // ================= NORMALIZATION =================

      const normalizer = TextNormalizer();

      final normalizedText = normalizer.normalizeText(ocrResult.rawText);

      final searchTerms = normalizer.buildSearchTerms(ocrResult.lines);

      expect(normalizedText, isNotEmpty);

      // ================= CANDIDATE EXTRACTION =================

      const extractor = MedicineCandidateExtractor();

      final candidates = extractor.extract(ocrResult.lines);

      expect(candidates.hasNameCandidates, isTrue);

      // ================= SQLITE IDENTIFICATION =================

      final identificationService = MedicineIdentificationService(
        loadMedicines: repository.getAllMedicines,
      );

      final matches = await identificationService.identify(
        candidates.nameCandidates,
      );

      expect(matches, isNotEmpty);

      expect(matches.first.medicine.id, 'demo-03');

      expect(matches.first.isExact, isTrue);

      // ================= MATCH ASSESSMENT =================

      final assessment = MatchAssessmentService().assess(matches);

      expect(assessment.status, MatchStatus.uniqueExact);

      expect(assessment.leadingMatch?.medicine.id, 'demo-03');

      expect(assessment.requiresUserVerification, isTrue);

      expect(assessment.leadingMatch?.medicine.isVerified, isFalse);

      // ================= CREATE RESULT DATA =================

      final scanResult = ScanResultData(
        ocrResult: ocrResult,
        normalizedText: normalizedText,
        candidateResult: candidates,
        searchTerms: searchTerms,
        assessment: assessment,
      );

      // ================= RENDER RESULTS SCREEN =================

      await tester.pumpWidget(
        MaterialApp(home: MedicineScanResultScreen(data: scanResult)),
      );

      await tester.pumpAndSettle();

      expect(find.text('Scan Results'), findsOneWidget);

      await tester.scrollUntilVisible(find.text('Demo Medicine 03'), 180);

      expect(find.text('Demo Medicine 03'), findsOneWidget);

      // Confirm that the unverified data warning remains visible.
      final unverifiedWarning = find.text(
        'Unverified reference. Not for medical use.',
      );

      await tester.scrollUntilVisible(unverifiedWarning, 180);

      expect(unverifiedWarning, findsOneWidget);
    },
  );
}

// ================= SYNTHETIC TEST IMAGE =================

/// Creates a fictional medicine label for automated OCR testing.
Future<void> _createTestImage(String imagePath) async {
  const width = 1000;

  const height = 400;

  final recorder = ui.PictureRecorder();

  final canvas = Canvas(recorder);

  // White background.
  // CORRECTED: Removed const because toDouble() is a method call.
  canvas.drawRect(
    Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble()),
    Paint()..color = Colors.white,
  );

  // High-contrast fictional medicine text.
  final textPainter = TextPainter(
    text: const TextSpan(
      text: 'DEMO MEDICINE 03\nDEMO GENERIC 03',
      style: TextStyle(
        color: Colors.black,
        fontSize: 48,
        fontFamily: 'Roboto',
        fontWeight: FontWeight.w600,
        height: 1.5,
      ),
    ),

    textDirection: TextDirection.ltr,
  );

  textPainter.layout(maxWidth: 880);

  textPainter.paint(canvas, const Offset(60, 60));

  textPainter.dispose();

  final picture = recorder.endRecording();

  final image = await picture.toImage(width, height);

  try {
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);

    if (bytes == null) {
      throw StateError('Unable to encode OCR test image.');
    }

    await File(imagePath).writeAsBytes(
      bytes.buffer.asUint8List(bytes.offsetInBytes, bytes.lengthInBytes),
    );
  } finally {
    image.dispose();
    picture.dispose();
  }
}
