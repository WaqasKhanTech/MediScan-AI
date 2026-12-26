import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../../app/theme/app_colors.dart';
import '../medicine/data/medicine_repository.dart';
import 'models/medicine_identification_match.dart';
import 'services/image_service.dart';
import 'services/ocr_service.dart';
import 'services/mlkit_ocr_service.dart';
import 'services/text_normalizer.dart';
import 'services/medicine_candidate_extractor.dart';
import 'services/medicine_identification_service.dart';
import 'services/match_assessment_service.dart';

/// Camera, Gallery and OCR Medicine Scanner
class CameraScanScreen extends StatefulWidget {
  const CameraScanScreen({super.key});

  @override
  State<CameraScanScreen> createState() => _CameraScanScreenState();
}

class _CameraScanScreenState extends State<CameraScanScreen> {
  // ================= STATE VARIABLES =================

  final ImageService _imageService = ImageService();

  final OcrService _ocrService = MlKitOcrService();

  // NEW: Text normalization service.
  final TextNormalizer _textNormalizer = const TextNormalizer();

  // Lesson 7: Medicine candidate extraction service.
  final MedicineCandidateExtractor _candidateExtractor =
      const MedicineCandidateExtractor();

  // Lesson 9: Connect the matcher to the SQLite medicine repository.
  final MedicineIdentificationService _identificationService =
      MedicineIdentificationService(
        loadMedicines: MedicineRepository().getAllMedicines,
      );

  // Lesson 10: Assess name matches and competing suggestions.
  final MatchAssessmentService _matchAssessmentService =
      MatchAssessmentService();

  XFile? _selectedImage;

  bool _isPicking = false;

  bool _isRecognizing = false;

  bool get _isBusy => _isPicking || _isRecognizing;

  // ================= IMAGE SELECTION METHOD =================

  Future<void> _pickImage(ImageSource source) async {
    // Prevent simultaneous image selection and OCR.
    if (_isBusy) return;

    setState(() {
      _isPicking = true;
    });

    try {
      final XFile? image;

      if (source == ImageSource.camera) {
        image = await _imageService.captureImage();
      } else {
        image = await _imageService.pickFromGallery();
      }

      // Handle cancellation or disposed screen.
      if (!mounted || image == null) return;

      setState(() {
        _selectedImage = image;
      });

      _showActionSnackbar('Image selected successfully.');
    } on PlatformException catch (error) {
      debugPrint('Image picker error: ${error.code}');

      if (!mounted) return;

      _showActionSnackbar('Unable to access the camera or gallery.');
    } catch (error) {
      if (!mounted) return;

      _showActionSnackbar('Unable to select the image. Please try again.');
    } finally {
      if (mounted) {
        setState(() {
          _isPicking = false;
        });
      }
    }
  }

  // ================= OCR TEXT RECOGNITION =================

  Future<void> _recognizeText() async {
    final image = _selectedImage;

    // Ensure an image is selected and no operation is running.
    if (image == null || _isBusy) return;

    setState(() {
      _isRecognizing = true;
    });

    try {
      // STEP 1: Extract text using the OCR service.
      final result = await _ocrService.recognizeText(image.path);

      if (!mounted) return;

      // STEP 2: Handle images with no readable text.
      if (result.isEmpty) {
        _showActionSnackbar(
          'No readable text found. Please try a clearer image.',
        );

        return;
      }

      // ================= NEW: TEXT NORMALIZATION =================

      // STEP 3: Clean and normalize complete OCR text.
      final normalizedText = _textNormalizer.normalizeText(result.rawText);

      // STEP 4: Generate unique search terms from OCR lines.
      final searchTerms = _textNormalizer.buildSearchTerms(result.lines);

      // STEP 5: Extract unconfirmed name and strength candidates.
      final candidateResult = _candidateExtractor.extract(result.lines);

      // STEP 6: Compare candidates with SQLite medicine records.
      List<MedicineIdentificationMatch>? identificationMatches;

      try {
        identificationMatches = await _identificationService.identify(
          candidateResult.nameCandidates,
        );
      } catch (_) {
        // Keep OCR results available even if database access fails.
        debugPrint('Medicine database lookup failed.');
      }

      if (!mounted) return;

      final matches = identificationMatches;

      // STEP 7: Assess the available name-match evidence.
      // Do not treat database failure as a successful no-match search.
      final assessment = matches == null
          ? null
          : _matchAssessmentService.assess(matches);

      final scoreMargin = assessment?.scoreMarginPercentagePoints;

      // STEP 8: Display OCR results, assessment and possible matches.
      await showDialog<void>(
        context: context,
        builder: (dialogContext) {
          return AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),

            title: const Row(
              children: [
                Icon(Icons.document_scanner_outlined, color: Colors.blue),

                SizedBox(width: 10),

                Expanded(
                  child: Text(
                    'Extracted Text',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),

            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ================= OCR INFORMATION =================
                  Text(
                    'OCR processing time: '
                    '${result.processingTimeMs} ms',
                    style: const TextStyle(fontSize: 13, color: Colors.grey),
                  ),

                  const SizedBox(height: 8),

                  Text(
                    'Recognized lines: ${result.lines.length}',
                    style: const TextStyle(fontSize: 13, color: Colors.grey),
                  ),

                  const SizedBox(height: 8),

                  // NEW: Display unique search term count.
                  Text(
                    'Unique search terms: ${searchTerms.length}',
                    style: const TextStyle(fontSize: 13, color: Colors.grey),
                  ),

                  const SizedBox(height: 16),

                  // ================= MEDICAL SAFETY NOTICE =================
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF4D6),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Text(
                      'Raw and normalized OCR text may contain '
                      'recognition errors. Medicine identity '
                      'and strength are not confirmed.',
                      style: TextStyle(color: Color(0xFF92400E), fontSize: 12),
                    ),
                  ),

                  const SizedBox(height: 16),

                  const Divider(),

                  const SizedBox(height: 8),

                  // ================= RAW OCR TEXT =================
                  const Row(
                    children: [
                      Icon(
                        Icons.text_snippet_outlined,
                        color: Colors.blue,
                        size: 20,
                      ),

                      SizedBox(width: 8),

                      Text(
                        'Raw OCR Text',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 10),

                  SelectableText(
                    result.rawText,
                    style: const TextStyle(fontSize: 15, height: 1.6),
                  ),

                  const SizedBox(height: 16),

                  const Divider(),

                  const SizedBox(height: 8),

                  // ================= NORMALIZED TEXT =================
                  const Row(
                    children: [
                      Icon(
                        Icons.auto_fix_high_rounded,
                        color: Colors.green,
                        size: 20,
                      ),

                      SizedBox(width: 8),

                      Text(
                        'Normalized Text',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 10),

                  SelectableText(
                    normalizedText.isEmpty
                        ? 'No normalized text available.'
                        : normalizedText,
                    style: const TextStyle(fontSize: 15, height: 1.6),
                  ),

                  const SizedBox(height: 16),

                  const Divider(),

                  const SizedBox(height: 8),

                  // ================= MEDICINE NAME CANDIDATES =================
                  const Row(
                    children: [
                      Icon(
                        Icons.medication_outlined,
                        color: Colors.green,
                        size: 20,
                      ),

                      SizedBox(width: 8),

                      Expanded(
                        child: Text(
                          'Medicine Name Candidates',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 10),

                  SelectableText(
                    candidateResult.nameCandidates.isEmpty
                        ? 'No name candidates found.'
                        : candidateResult.nameCandidates
                              .map((candidate) => candidate.text)
                              .join('\n'),
                    style: const TextStyle(fontSize: 15, height: 1.6),
                  ),

                  const SizedBox(height: 16),

                  const Divider(),

                  const SizedBox(height: 8),

                  // ================= STRENGTH CANDIDATES =================
                  const Text(
                    'Strength Candidates',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),

                  const SizedBox(height: 10),

                  SelectableText(
                    candidateResult.strengthCandidates.isEmpty
                        ? 'No strength candidates found.'
                        : candidateResult.strengthCandidates
                              .map((candidate) => candidate.text)
                              .join('\n'),
                    style: const TextStyle(fontSize: 15, height: 1.6),
                  ),

                  const SizedBox(height: 10),

                  const Text(
                    'Extracted names and strengths are unconfirmed. '
                    'Strengths have not been verified against the database.',
                    style: TextStyle(color: Color(0xFF92400E), fontSize: 12),
                  ),

                  const SizedBox(height: 16),

                  const Divider(),

                  const SizedBox(height: 8),

                  // ================= MATCH ASSESSMENT =================
                  if (assessment != null) ...[
                    const Text(
                      'Match Assessment',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    const SizedBox(height: 10),

                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEFF6FF),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            candidateResult.hasNameCandidates
                                ? assessment.statusLabel
                                : 'No readable name candidates',
                            style: const TextStyle(
                              color: Color(0xFF1E3A8A),
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                            ),
                          ),

                          const SizedBox(height: 8),

                          Text(
                            'Exact name matches: ${assessment.exactMatchCount}',
                            style: const TextStyle(color: Color(0xFF1E3A8A)),
                          ),

                          Text(
                            'Total possible records: '
                            '${assessment.rankedMatches.length}',
                            style: const TextStyle(color: Color(0xFF1E3A8A)),
                          ),

                          if (scoreMargin != null)
                            Text(
                              'Score margin: '
                              '${scoreMargin.toStringAsFixed(2)} '
                              'percentage points',
                              style: const TextStyle(color: Color(0xFF1E3A8A)),
                            ),

                          if (assessment.isAmbiguous) ...[
                            const SizedBox(height: 8),

                            const Text(
                              'Multiple plausible matches exist. '
                              'No preferred medicine has been selected.',
                              style: TextStyle(color: Color(0xFF92400E)),
                            ),
                          ] else if (assessment.hasMatches) ...[
                            const SizedBox(height: 8),

                            const Text(
                              'A leading name match is available for review.',
                              style: TextStyle(color: Color(0xFF1E3A8A)),
                            ),
                          ],

                          if (assessment.hasCloseAlternative) ...[
                            const SizedBox(height: 8),

                            const Text(
                              'Close competing name matches are available.',
                              style: TextStyle(color: Color(0xFF92400E)),
                            ),
                          ],

                          const SizedBox(height: 8),

                          const Text(
                            'Medicine identity and strength remain unconfirmed.',
                            style: TextStyle(
                              color: Color(0xFF92400E),
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 16),

                    const Divider(),

                    const SizedBox(height: 8),
                  ],

                  // ================= DATABASE MATCHES =================
                  const Row(
                    children: [
                      Icon(Icons.storage_rounded, color: Colors.blue, size: 20),

                      SizedBox(width: 8),

                      Expanded(
                        child: Text(
                          'Possible Database Matches',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 10),

                  if (matches == null)
                    const Text(
                      'Medicine database lookup is unavailable. '
                      'Please try again.',
                    )
                  else if (!candidateResult.hasNameCandidates)
                    const Text('No readable name candidates to search.')
                  else if (matches.isEmpty)
                    const Text('No matching medicine records found.')
                  else ...[
                    Text('${matches.length} possible record(s)'),

                    const SizedBox(height: 10),

                    ...matches.take(10).map((match) {
                      return Card(
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                match.medicine.brandName,
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),

                              const SizedBox(height: 6),

                              Text('Generic: ${match.medicine.genericName}'),

                              Text('OCR candidate: ${match.candidate.text}'),

                              Text('Matched field: ${match.matchedField.name}'),

                              Text(
                                'Name similarity: '
                                '${match.similarityPercentage.toStringAsFixed(1)}%',
                              ),

                              Text(
                                match.isExact
                                    ? 'Exact text match'
                                    : 'Fuzzy name suggestion',
                              ),

                              Text('Source: ${match.medicine.dataSource}'),

                              const SizedBox(height: 8),

                              Text(
                                match.medicine.isVerified
                                    ? 'Reference marked verified. '
                                          'Scan identity is not confirmed.'
                                    : 'Unverified reference. '
                                          'Not for medical use.',
                                style: const TextStyle(
                                  color: Color(0xFF92400E),
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }),

                    if (matches.length > 10)
                      Text(
                        'Showing the first 10 of ${matches.length} results.',
                      ),
                  ],

                  const SizedBox(height: 12),

                  const Text(
                    'Name similarity does not confirm medicine identity, '
                    'strength or suitability.',
                    style: TextStyle(color: Color(0xFF92400E), fontSize: 12),
                  ),

                  const SizedBox(height: 16),

                  const Divider(),

                  const SizedBox(height: 8),

                  // ================= UNIQUE SEARCH TERMS =================
                  const Row(
                    children: [
                      Icon(
                        Icons.search_rounded,
                        color: Colors.deepPurple,
                        size: 20,
                      ),

                      SizedBox(width: 8),

                      Expanded(
                        child: Text(
                          'Unique Search Terms',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 10),

                  const Text(
                    'Normalized OCR lines for searching.',
                    style: TextStyle(fontSize: 12, color: Colors.grey),
                  ),

                  const SizedBox(height: 12),

                  // Display generated search terms.
                  if (searchTerms.isEmpty)
                    const Text(
                      'No search terms available.',
                      style: TextStyle(fontSize: 14),
                    )
                  else
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: searchTerms.map((term) {
                        return Chip(
                          label: Text(
                            term,
                            style: const TextStyle(fontSize: 12),
                          ),
                        );
                      }).toList(),
                    ),
                ],
              ),
            ),

            actions: [
              // Copy original OCR text.
              TextButton.icon(
                onPressed: () async {
                  await Clipboard.setData(ClipboardData(text: result.rawText));

                  if (!mounted) return;

                  _showActionSnackbar('Raw OCR text copied.');
                },
                icon: const Icon(Icons.copy_rounded, size: 18),
                label: const Text('Copy Raw'),
              ),

              // NEW: Copy normalized OCR text.
              TextButton.icon(
                onPressed: normalizedText.isEmpty
                    ? null
                    : () async {
                        await Clipboard.setData(
                          ClipboardData(text: normalizedText),
                        );

                        if (!mounted) return;

                        _showActionSnackbar('Normalized text copied.');
                      },
                icon: const Icon(Icons.copy_all_rounded, size: 18),
                label: const Text('Copy Clean'),
              ),

              // Close result dialog.
              TextButton(
                onPressed: () {
                  Navigator.pop(dialogContext);
                },
                child: const Text('Close'),
              ),
            ],
          );
        },
      );
    } on PlatformException catch (error) {
      debugPrint('OCR platform error: ${error.code}');

      if (!mounted) return;

      _showActionSnackbar('Unable to process the image. Please try again.');
    } catch (error) {
      if (!mounted) return;

      _showActionSnackbar('Text recognition failed. Please try again.');
    } finally {
      if (mounted) {
        setState(() {
          _isRecognizing = false;
        });
      }
    }
  }

  // ================= MAIN BUILD METHOD =================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.dashboardHeaderBg,
      body: SafeArea(
        child: Column(
          children: [
            // ================= 1. TOP APP BAR =================
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 20.0,
                vertical: 12.0,
              ),
              child: Row(
                children: [
                  // Back Button
                  InkWell(
                    onTap: () => Navigator.pop(context),
                    borderRadius: BorderRadius.circular(14),
                    child: Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: AppColors.dashboardSearchBg,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Center(
                        child: Icon(
                          Icons.arrow_back_ios_new_rounded,
                          color: Colors.white,
                          size: 18,
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(width: 16),

                  // Screen Title
                  const Text(
                    'Scan Medicine',
                    style: TextStyle(
                      color: AppColors.textWhite,
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.4,
                    ),
                  ),
                ],
              ),
            ),

            // ================= 2. IMAGE PREVIEW =================
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20.0,
                  vertical: 8.0,
                ),
                child: Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: const Color(0xFF0C0E1A),
                    borderRadius: BorderRadius.circular(28),
                    border: Border.all(
                      color: const Color(0xFF1E233D),
                      width: 1.5,
                    ),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(28),
                    child: _buildImagePreview(),
                  ),
                ),
              ),
            ),

            const SizedBox(height: 14),

            // ================= 3. EXTRACT TEXT BUTTON =================
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton.icon(
                  onPressed: _selectedImage == null || _isBusy
                      ? null
                      : _recognizeText,

                  icon: const Icon(Icons.document_scanner_outlined, size: 22),

                  label: Text(
                    _isRecognizing ? 'Recognizing Text...' : 'Extract Text',
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),

                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.brandBlue,
                    foregroundColor: Colors.white,
                    disabledBackgroundColor: AppColors.dashboardSearchBg,
                    disabledForegroundColor: Colors.white38,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                ),
              ),
            ),

            const SizedBox(height: 14),

            // ================= 4. LANGUAGE SELECTOR =================
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _buildLanguagePill('EN', isEnglish: true),

                const SizedBox(width: 12),

                _buildLanguagePill('اردو'),

                const SizedBox(width: 12),

                _buildLanguagePill('پښتو'),
              ],
            ),

            const SizedBox(height: 20),

            // ================= 5. BOTTOM ACTION CONTROLS =================
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  // Gallery Upload Button
                  _buildControlPill(
                    icon: '📁',
                    label: 'Upload',
                    onTap: _isBusy
                        ? null
                        : () {
                            _pickImage(ImageSource.gallery);
                          },
                  ),

                  // Camera Capture Button
                  GestureDetector(
                    onTap: _isBusy
                        ? null
                        : () {
                            _pickImage(ImageSource.camera);
                          },
                    child: Container(
                      width: 72,
                      height: 72,
                      decoration: BoxDecoration(
                        color: AppColors.brandBlue.withValues(
                          alpha: _isBusy ? 0.5 : 1.0,
                        ),
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.brandBlue.withValues(alpha: 0.5),
                            blurRadius: 22,
                            spreadRadius: 0,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: const Center(
                        child: Text('📷', style: TextStyle(fontSize: 32)),
                      ),
                    ),
                  ),

                  // Flash Information Button
                  _buildControlPill(
                    icon: '💡',
                    label: 'Flash',
                    onTap: _isBusy
                        ? null
                        : () {
                            _showActionSnackbar(
                              'Use the flash controls in '
                              'your device camera.',
                            );
                          },
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  // ================= IMAGE PREVIEW BUILDER =================

  Widget _buildImagePreview() {
    final image = _selectedImage;

    return Stack(
      fit: StackFit.expand,
      children: [
        // Display the selected medicine image.
        if (image != null)
          Image.file(
            File(image.path),
            fit: BoxFit.contain,
            errorBuilder: (context, error, stackTrace) {
              return const Center(
                child: Padding(
                  padding: EdgeInsets.all(20),
                  child: Text(
                    'Unable to display the selected image.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.white, fontSize: 14),
                  ),
                ),
              );
            },
          )
        // Placeholder when no image is selected.
        else ...[
          CustomPaint(
            painter: ScannerReticlePainter(
              cornerColor: const Color(0xFF5A84F8),
              strokeWidth: 3.5,
              cornerLength: 32,
              padding: 24,
            ),
          ),

          const Center(
            child: Padding(
              padding: EdgeInsets.all(30),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.camera_alt_outlined,
                    color: Color(0xFF5A84F8),
                    size: 64,
                  ),

                  SizedBox(height: 16),

                  Text(
                    'Capture a medicine photo or select '
                    'an image from the gallery.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 15,
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],

        // Loading overlay for image selection and OCR.
        if (_isBusy)
          ColoredBox(
            color: Colors.black54,
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const CircularProgressIndicator(color: Color(0xFF5A84F8)),

                  const SizedBox(height: 16),

                  Text(
                    _isRecognizing
                        ? 'Recognizing text...'
                        : 'Selecting image...',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  // ================= LANGUAGE PILL BUILDER =================

  Widget _buildLanguagePill(String language, {bool isEnglish = false}) {
    // Only English/Latin-script OCR is implemented.
    final bool isSelected = isEnglish;

    return GestureDetector(
      onTap: _isBusy
          ? null
          : () {
              if (!isEnglish) {
                _showActionSnackbar('This OCR language is not supported yet.');
              }
            },

      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),

        decoration: BoxDecoration(
          color: isSelected ? AppColors.brandBlue : AppColors.dashboardSearchBg,

          borderRadius: BorderRadius.circular(20),

          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: AppColors.brandBlue.withValues(alpha: 0.4),
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  ),
                ]
              : null,
        ),

        child: Text(
          language,
          style: TextStyle(
            color: isSelected ? Colors.white : const Color(0xFF8E95A5),

            fontSize: isEnglish ? 13 : 14,

            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
      ),
    );
  }

  // ================= CONTROL PILL BUILDER =================

  Widget _buildControlPill({
    required String icon,
    required String label,
    required VoidCallback? onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(24),

      child: Container(
        height: 48,
        padding: const EdgeInsets.symmetric(horizontal: 14),

        decoration: BoxDecoration(
          color: AppColors.dashboardSearchBg,
          borderRadius: BorderRadius.circular(24),
        ),

        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(icon, style: const TextStyle(fontSize: 16)),

            const SizedBox(width: 8),

            Text(
              label,
              style: TextStyle(
                color: onTap == null ? Colors.white38 : Colors.white,
                fontSize: 14,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.2,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ================= SNACKBAR METHOD =================

  void _showActionSnackbar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}

// ================= SCANNER RETICLE PAINTER =================

/// Draws the four scanner corner brackets.
class ScannerReticlePainter extends CustomPainter {
  final Color cornerColor;
  final double strokeWidth;
  final double cornerLength;
  final double padding;

  ScannerReticlePainter({
    required this.cornerColor,
    required this.strokeWidth,
    required this.cornerLength,
    required this.padding,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = cornerColor
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final left = padding;
    final top = padding;
    final right = size.width - padding;
    final bottom = size.height - padding;

    const cornerRadius = 8.0;

    // ================= TOP-LEFT CORNER =================

    final pathTL = Path()
      ..moveTo(left, top + cornerLength)
      ..lineTo(left, top + cornerRadius)
      ..quadraticBezierTo(left, top, left + cornerRadius, top)
      ..lineTo(left + cornerLength, top);

    canvas.drawPath(pathTL, paint);

    // ================= TOP-RIGHT CORNER =================

    final pathTR = Path()
      ..moveTo(right - cornerLength, top)
      ..lineTo(right - cornerRadius, top)
      ..quadraticBezierTo(right, top, right, top + cornerRadius)
      ..lineTo(right, top + cornerLength);

    canvas.drawPath(pathTR, paint);

    // ================= BOTTOM-LEFT CORNER =================

    final pathBL = Path()
      ..moveTo(left, bottom - cornerLength)
      ..lineTo(left, bottom - cornerRadius)
      ..quadraticBezierTo(left, bottom, left + cornerRadius, bottom)
      ..lineTo(left + cornerLength, bottom);

    canvas.drawPath(pathBL, paint);

    // ================= BOTTOM-RIGHT CORNER =================

    final pathBR = Path()
      ..moveTo(right - cornerLength, bottom)
      ..lineTo(right - cornerRadius, bottom)
      ..quadraticBezierTo(right, bottom, right, bottom - cornerRadius)
      ..lineTo(right, bottom - cornerLength);

    canvas.drawPath(pathBR, paint);
  }

  @override
  bool shouldRepaint(covariant ScannerReticlePainter oldDelegate) {
    return oldDelegate.cornerColor != cornerColor ||
        oldDelegate.strokeWidth != strokeWidth ||
        oldDelegate.cornerLength != cornerLength ||
        oldDelegate.padding != padding;
  }
}
