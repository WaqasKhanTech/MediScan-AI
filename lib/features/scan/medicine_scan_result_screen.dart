import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app/theme/app_colors.dart';
import 'models/medicine_identification_match.dart';
import 'models/scan_result_data.dart';

/// Displays completed OCR and database matching results.
class MedicineScanResultScreen extends StatelessWidget {
  final ScanResultData data;

  const MedicineScanResultScreen({super.key, required this.data});

  // ================= MAIN BUILD METHOD =================

  @override
  Widget build(BuildContext context) {
    final assessment = data.assessment;

    final leadingMatch = assessment?.leadingMatch;

    final allMatches =
        assessment?.rankedMatches ?? const <MedicineIdentificationMatch>[];

    // Preserve every alternative database record.
    final alternativeMatches = allMatches
        .where(
          (match) =>
              leadingMatch == null ||
              match.medicine.id != leadingMatch.medicine.id,
        )
        .toList();

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FB),

      // ================= APP BAR =================
      appBar: AppBar(
        title: const Text(
          'Scan Results',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: AppColors.dashboardHeaderBg,
        foregroundColor: Colors.white,
        elevation: 0,
      ),

      // ================= MAIN CONTENT =================
      body: SafeArea(
        child: ListView(
          key: const Key('scan_results_list'),
          padding: const EdgeInsets.all(16),
          children: [
            // Medical safety notice.
            _buildSafetyNotice(),

            const SizedBox(height: 16),

            // Match assessment.
            _buildAssessment(),

            const SizedBox(height: 16),

            // Leading match is not available for ambiguous results.
            if (leadingMatch != null) ...[
              _buildMatchCard(leadingMatch, heading: 'Leading name match'),

              const SizedBox(height: 16),
            ],

            // Remaining or ambiguous database matches.
            if (alternativeMatches.isNotEmpty) ...[
              Card(
                child: ExpansionTile(
                  initiallyExpanded: assessment?.isAmbiguous ?? false,

                  leading: const Icon(
                    Icons.medication_outlined,
                    color: AppColors.brandBlue,
                  ),

                  title: Text(
                    leadingMatch == null
                        ? 'Possible matches '
                              '(${alternativeMatches.length})'
                        : 'Other possible matches '
                              '(${alternativeMatches.length})',
                  ),

                  children: alternativeMatches.map((match) {
                    return Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      child: _buildMatchCard(match),
                    );
                  }).toList(),
                ),
              ),

              const SizedBox(height: 16),
            ],

            // Raw OCR information and extracted candidates.
            _buildOcrEvidence(context),

            const SizedBox(height: 24),

            // Return to the existing scanner.
            FilledButton.icon(
              onPressed: () {
                Navigator.pop(context);
              },

              icon: const Icon(Icons.camera_alt_outlined),

              label: const Text('Back to scanner'),

              style: FilledButton.styleFrom(
                backgroundColor: AppColors.brandBlue,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
            ),

            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  // ================= MEDICAL SAFETY NOTICE =================

  Widget _buildSafetyNotice() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),

      decoration: BoxDecoration(
        color: const Color(0xFFFFF4D6),
        borderRadius: BorderRadius.circular(12),
      ),

      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,

        children: [
          Icon(Icons.warning_amber_rounded, color: Color(0xFF92400E)),

          SizedBox(width: 10),

          Expanded(
            child: Text(
              'Verification required. Name similarity does not '
              'confirm medicine identity, strength or suitability.',
              style: TextStyle(
                color: Color(0xFF92400E),
                fontSize: 13,
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ================= ASSESSMENT CARD =================

  Widget _buildAssessment() {
    final assessment = data.assessment;

    if (assessment == null) {
      return const Card(
        child: Padding(
          padding: EdgeInsets.all(16),

          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Database lookup unavailable',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),

              SizedBox(height: 8),

              Text(
                'OCR evidence is still available below. '
                'Return to the scanner and try again.',
              ),
            ],
          ),
        ),
      );
    }

    final margin = assessment.scoreMarginPercentagePoints;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),

        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Match Assessment',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 12),

            Text(
              data.candidateResult.hasNameCandidates
                  ? assessment.statusLabel
                  : 'No readable name candidates',
              style: const TextStyle(
                color: AppColors.brandBlue,
                fontWeight: FontWeight.bold,
                fontSize: 15,
              ),
            ),

            const SizedBox(height: 10),

            Text(
              'Exact name matches: '
              '${assessment.exactMatchCount}',
            ),

            const SizedBox(height: 6),

            Text(
              'Total possible records: '
              '${assessment.rankedMatches.length}',
            ),

            if (margin != null) ...[
              const SizedBox(height: 6),

              Text(
                'Score margin: '
                '${margin.toStringAsFixed(2)} percentage points',
              ),
            ],

            if (assessment.isAmbiguous) ...[
              const SizedBox(height: 12),

              const Text(
                'Multiple plausible matches exist. '
                'No preferred medicine has been selected.',
                style: TextStyle(color: Color(0xFF92400E)),
              ),
            ],

            if (assessment.hasCloseAlternative) ...[
              const SizedBox(height: 8),

              const Text(
                'Close competing name matches are available.',
                style: TextStyle(color: Color(0xFF92400E)),
              ),
            ],
          ],
        ),
      ),
    );
  }

  // ================= REUSABLE MEDICINE MATCH CARD =================

  Widget _buildMatchCard(MedicineIdentificationMatch match, {String? heading}) {
    final medicine = match.medicine;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),

        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (heading != null) ...[
              Text(
                heading,
                style: const TextStyle(
                  color: AppColors.brandBlue,
                  fontWeight: FontWeight.w600,
                ),
              ),

              const SizedBox(height: 10),
            ],

            Text(
              medicine.brandName,
              style: const TextStyle(fontSize: 21, fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 8),

            Text('Generic: ${medicine.genericName}'),

            const SizedBox(height: 12),

            Text(
              '${match.similarityPercentage.toStringAsFixed(1)}%',
              style: const TextStyle(
                fontSize: 30,
                color: AppColors.brandBlue,
                fontWeight: FontWeight.bold,
              ),
            ),

            const Text('Name similarity'),

            const SizedBox(height: 10),

            LinearProgressIndicator(
              value: match.similarity.clamp(0.0, 1.0).toDouble(),
              minHeight: 7,
              color: AppColors.brandBlue,
            ),

            const SizedBox(height: 14),

            Text(match.isExact ? 'Exact text match' : 'Fuzzy name suggestion'),

            const SizedBox(height: 6),

            Text('Matched field: ${match.matchedField.name}'),

            const SizedBox(height: 6),

            Text('OCR candidate: ${match.candidate.text}'),

            const SizedBox(height: 6),

            Text('Source: ${medicine.dataSource}'),

            const SizedBox(height: 12),

            Text(
              medicine.isVerified
                  ? 'Reference marked verified. '
                        'Scan identity is not confirmed.'
                  : 'Unverified reference. Not for medical use.',
              style: const TextStyle(color: Color(0xFF92400E), fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }

  // ================= OCR EVIDENCE SECTION =================

  Widget _buildOcrEvidence(BuildContext context) {
    return Card(
      child: ExpansionTile(
        leading: const Icon(
          Icons.document_scanner_outlined,
          color: AppColors.brandBlue,
        ),

        title: const Text('OCR evidence'),

        children: [
          Padding(
            padding: const EdgeInsets.all(16),

            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'OCR processing time: '
                  '${data.ocrResult.processingTimeMs} ms',
                ),

                const SizedBox(height: 8),

                Text(
                  'Recognized lines: '
                  '${data.ocrResult.lines.length}',
                ),

                const SizedBox(height: 16),

                const Text(
                  'Raw OCR Text',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),

                const SizedBox(height: 8),

                SelectableText(data.ocrResult.rawText),

                TextButton.icon(
                  onPressed: () {
                    _copyText(
                      context,
                      data.ocrResult.rawText,
                      'Raw OCR text copied.',
                    );
                  },

                  icon: const Icon(Icons.copy_outlined),

                  label: const Text('Copy Raw'),
                ),

                const Divider(),

                const Text(
                  'Normalized Text',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),

                const SizedBox(height: 8),

                SelectableText(data.normalizedText),

                TextButton.icon(
                  onPressed: data.normalizedText.isEmpty
                      ? null
                      : () {
                          _copyText(
                            context,
                            data.normalizedText,
                            'Normalized text copied.',
                          );
                        },

                  icon: const Icon(Icons.copy_all_rounded),

                  label: const Text('Copy Clean'),
                ),

                const Divider(),

                const Text(
                  'Medicine Name Candidates',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),

                const SizedBox(height: 8),

                SelectableText(
                  data.candidateResult.nameCandidates.isEmpty
                      ? 'No name candidates found.'
                      : data.candidateResult.nameCandidates
                            .map((candidate) => candidate.text)
                            .join('\n'),
                ),

                const SizedBox(height: 16),

                const Text(
                  'Strength Candidates',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),

                const SizedBox(height: 8),

                SelectableText(
                  data.candidateResult.strengthCandidates.isEmpty
                      ? 'No strength candidates found.'
                      : data.candidateResult.strengthCandidates
                            .map((candidate) => candidate.text)
                            .join('\n'),
                ),

                const SizedBox(height: 8),

                const Text(
                  'Extracted strengths remain unconfirmed.',
                  style: TextStyle(color: Color(0xFF92400E)),
                ),

                const Divider(),

                Text(
                  'Unique Search Terms '
                  '(${data.searchTerms.length})',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),

                const SizedBox(height: 10),

                if (data.searchTerms.isEmpty)
                  const Text('No search terms available.')
                else
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: data.searchTerms.map((term) {
                      return Chip(label: Text(term));
                    }).toList(),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ================= CLIPBOARD HELPER =================

  Future<void> _copyText(
    BuildContext context,
    String text,
    String message,
  ) async {
    await Clipboard.setData(ClipboardData(text: text));

    if (!context.mounted) {
      return;
    }

    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }
}
