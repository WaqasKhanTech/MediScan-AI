import 'package:flutter/material.dart';

class AllergyWarningScreen extends StatelessWidget {
  final String medicineScanned;
  final String allergenContained;
  final String userAllergy;
  final String riskLevel;
  final List<String> safeAlternatives;

  const AllergyWarningScreen({
    super.key,
    this.medicineScanned = 'Amoxicillin',
    this.allergenContained = 'Penicillin',
    this.userAllergy = 'Penicillin',
    this.riskLevel = 'HIGH — DO NOT TAKE',
    this.safeAlternatives = const [
      'Azithromycin — No Penicillin',
      'Clarithromycin — No Penicillin',
    ],
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFF1F1), // Soft pastel red background
      body: SafeArea(
        child: Column(
          children: [
            // ---------------- 1. TOP CRITICAL ALERT HEADER ----------------
            _buildAlertHeader(context),

            // ---------------- 2. MAIN BODY CONTENT ----------------
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Allergy Detail Card
                    _buildAllergyDetailsCard(),

                    const SizedBox(height: 14),

                    // Safe Alternatives Card
                    _buildSafeAlternativesCard(),

                    // Push action buttons to the bottom
                    const Spacer(),

                    // ---------------- 3. BOTTOM BUTTONS ROW ----------------
                    _buildBottomButtons(context),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Header Widget (Red Emergency Header)
  Widget _buildAlertHeader(BuildContext context) {
    return Container(
      width: double.infinity,
      color: const Color(0xFFDC2626), // Emergency Warning Red
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Centered drag bar / notch indicator
          Center(
            child: Container(
              width: 44,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.4),
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ),
          const SizedBox(height: 14),

          // Header Row with Siren Icon, Title, and Options Menu
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const Text(
                '🚨',
                style: TextStyle(fontSize: 26),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: const [
                    Text(
                      'Allergy Alert!',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 19,
                        fontWeight: FontWeight.bold,
                        letterSpacing: -0.2,
                      ),
                    ),
                    SizedBox(height: 3),
                    Text(
                      'Allergen detected in this medicine',
                      style: TextStyle(
                        color: Color(0xFFFFD2D2),
                        fontSize: 12.5,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
                icon: const Icon(Icons.more_horiz, color: Colors.white),
                onPressed: () {},
              ),
            ],
          ),
        ],
      ),
    );
  }

  // Allergy Details Table Card
  Widget _buildAllergyDetailsCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFFECACA), width: 1.2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          _buildDetailRow(
            label: 'Medicine Scanned',
            value: medicineScanned,
            isDanger: false,
          ),
          const Divider(height: 1, thickness: 0.8, color: Color(0xFFFEE2E2)),
          _buildDetailRow(
            label: 'Contains',
            value: allergenContained,
            isDanger: true,
          ),
          const Divider(height: 1, thickness: 0.8, color: Color(0xFFFEE2E2)),
          _buildDetailRow(
            label: 'Your Allergy',
            value: '⚠️ $userAllergy',
            isDanger: true,
          ),
          const Divider(height: 1, thickness: 0.8, color: Color(0xFFFEE2E2)),
          _buildDetailRow(
            label: 'Risk Level',
            value: '🔴 $riskLevel',
            isDanger: true,
            isBold: true,
          ),
        ],
      ),
    );
  }

  // Individual Row inside Details Card
  Widget _buildDetailRow({
    required String label,
    required String value,
    required bool isDanger,
    bool isBold = false,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 11),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 12.5,
              color: Color(0xFF9CA3AF),
              fontWeight: FontWeight.w500,
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 13,
              fontWeight: (isDanger || isBold) ? FontWeight.w700 : FontWeight.w600,
              color: isDanger ? const Color(0xFFDC2626) : const Color(0xFF1E293B),
            ),
          ),
        ],
      ),
    );
  }

  // Safe Alternatives Card
  Widget _buildSafeAlternativesCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF0FDF4), // Mint Green
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFBBF7D0), width: 1.2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: const [
              Text('✅', style: TextStyle(fontSize: 13)),
              SizedBox(width: 8),
              Text(
                'Safe Alternatives',
                style: TextStyle(
                  color: Color(0xFF16A34A),
                  fontSize: 13.5,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ...safeAlternatives.map(
                (alt) => Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                children: [
                  const Text(
                    '✓',
                    style: TextStyle(
                      color: Color(0xFF16A34A),
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    alt,
                    style: const TextStyle(
                      color: Color(0xFF166534),
                      fontSize: 12.5,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Bottom Buttons Row
  Widget _buildBottomButtons(BuildContext context) {
    return Row(
      children: [
        // 1. Find Pharmacy Button (Primary Brand Blue)
        Expanded(
          child: SizedBox(
            height: 48,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF4C75F2), // MediScan Brand Blue
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(24),
                ),
              ),
              onPressed: () {
                // Future action: Open pharmacy map or search
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Opening Pharmacy Locator...')),
                );
              },
              child: const Text(
                'Find Pharmacy',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 13.5,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ),

        const SizedBox(width: 12),

        // 2. Dismiss Button (Outlined Red)
        Expanded(
          child: SizedBox(
            height: 48,
            child: OutlinedButton(
              style: OutlinedButton.styleFrom(
                backgroundColor: Colors.white,
                side: const BorderSide(color: Color(0xFFDC2626), width: 1.5),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(24),
                ),
              ),
              onPressed: () {
                Navigator.of(context).pop();
              },
              child: const Text(
                'Dismiss',
                style: TextStyle(
                  color: Color(0xFFDC2626),
                  fontSize: 13.5,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}