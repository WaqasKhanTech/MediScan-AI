import 'package:flutter/material.dart';
import '../../app/theme/app_colors.dart';
import '../../core/constants/medical_disclaimers.dart';
import '../medicine/models/medicine_model.dart';

/// Displays the selected database record and its source information.
class MedicineInfoScreen extends StatelessWidget {
  final Medicine medicine;

  const MedicineInfoScreen({
    super.key,
    required this.medicine,
  });

  String get medicineName => medicine.brandName;
  String get chemicalName => medicine.genericName;
  String get usage => medicine.uses;
  String get dosage => medicine.dosageInfo;
  String get sideEffects => medicine.sideEffects;
  String get warning => medicine.warnings;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.dashboardHeaderBg,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            // ================= 1. TOP HEADER (Medicine Identity & Badges) =================
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Top Navigation Row (Back button + Ellipsis menu)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      InkWell(
                        onTap: () => Navigator.pop(context),
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: AppColors.dashboardSearchBg,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Center(
                            child: Icon(
                              Icons.arrow_back_ios_new_rounded,
                              color: Colors.white,
                              size: 16,
                            ),
                          ),
                        ),
                      ),
                      const Icon(
                        Icons.more_horiz_rounded,
                        color: Colors.white,
                        size: 26,
                      ),
                    ],
                  ),

                  const SizedBox(height: 16),

                  // Medicine Brand Name
                  Text(
                    medicineName,
                    style: const TextStyle(
                      color: AppColors.textWhite,
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.5,
                    ),
                  ),

                  const SizedBox(height: 4),

                  // Generic Chemical Name & Strength
                  Text(
                    chemicalName,
                    style: const TextStyle(
                      color: Color(0xFF8E95A5),
                      fontSize: 15,
                      fontWeight: FontWeight.w400,
                    ),
                  ),

                  const SizedBox(height: 14),

                  // Dynamic medicine category and source status.
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _buildTagBadge(
                        label: medicine.category,
                        bgColor: const Color(0xFF222B48),
                        textColor: const Color(0xFF5A84F8),
                      ),
                      _buildTagBadge(
                        label: medicine.isVerified
                            ? 'Source marked verified'
                            : 'Unverified data',
                        bgColor: const Color(0xFF422006),
                        textColor: const Color(0xFFFBBF24),
                        isBold: true,
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // ================= 2. CURVED WHITE DETAILS SHEET =================
            Expanded(
              child: Container(
                width: double.infinity,
                decoration: const BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(32),
                    topRight: Radius.circular(32),
                  ),
                ),
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(20, 26, 20, 20),
                  child: Column(
                    children: [
                      _buildDetailCard(
                        label: 'MANUFACTURER',
                        value: medicine.company,
                      ),
                      const SizedBox(height: 14),
                      _buildDetailCard(
                        label: 'ACTIVE INGREDIENTS',
                        value: medicine.activeIngredients.join(', '),
                      ),
                      const SizedBox(height: 14),
                      if (medicine.isVerified) ...[
                        _buildDetailCard(
                          label: 'USAGE',
                          value: usage,
                        ),
                        const SizedBox(height: 14),
                        _buildDetailCard(
                          label: 'DOSAGE INFORMATION',
                          value: dosage,
                        ),
                        const SizedBox(height: 14),
                        _buildDetailCard(
                          label: 'SIDE EFFECTS',
                          value: sideEffects,
                        ),
                        const SizedBox(height: 14),
                        _buildWarningCard(
                          label: 'WARNING',
                          warningText: warning,
                        ),
                      ] else
                        _buildWarningCard(
                          label: 'UNVERIFIED DATA',
                          warningText:
                          'This record is unverified. '
                              'Do not use it to make medication decisions.',
                        ),
                      const SizedBox(height: 14),
                      _buildDetailCard(
                        label: 'EXPIRY',
                        value: 'Check the medicine packaging',
                      ),
                      const SizedBox(height: 14),
                      _buildDetailCard(
                        label: 'DATA SOURCE',
                        value: medicine.dataSource,
                      ),
                      const SizedBox(height: 14),
                      _buildWarningCard(
                        label: 'DISCLAIMER',
                        warningText: MedicalDisclaimers.generalSupportNotice,
                      ),
                      const SizedBox(height: 20),
                    ],
                  ),
                ),
              ),
            ),

            // ================= 3. BOTTOM STICKY ACTION BUTTONS =================
            Container(
              color: Colors.white,
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 24),
              child: SafeArea(
                top: false,
                child: Row(
                  children: [
                    // Primary Blue Button: Check Interaction
                    Expanded(
                      child: SizedBox(
                        height: 52,
                        child: ElevatedButton(
                          onPressed: null,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.brandBlue,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                          child: const Text(
                            "Check Interaction",
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -0.2,
                            ),
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(width: 14),

                    // Outlined Secondary Button: Set Reminder
                    Expanded(
                      child: SizedBox(
                        height: 52,
                        child: OutlinedButton(
                          onPressed: null,
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.brandBlue,
                            side: const BorderSide(
                              color: Color(0xFF4C75F2),
                              width: 1.5,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                          child: const Text(
                            "Set Reminder",
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -0.2,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Reusable category and source status badge.
  Widget _buildTagBadge({
    required String label,
    required Color bgColor,
    required Color textColor,
    bool isBold = false,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: textColor,
          fontSize: 12,
          fontWeight: isBold ? FontWeight.w800 : FontWeight.w600,
          letterSpacing: -0.2,
        ),
      ),
    );
  }

  // Standard White Detail Card (Usage, Dosage, Side Effects, Expiry)
  Widget _buildDetailCard({
    required String label,
    required String value,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0xFFECEFF5),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: Color(0xFF94A3B8),
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.0,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: const TextStyle(
              color: Color(0xFF1E2235),
              fontSize: 14.5,
              fontWeight: FontWeight.w600,
              letterSpacing: -0.2,
            ),
          ),
        ],
      ),
    );
  }

  // Warning Alert Card (Peach/Amber Tint)
  Widget _buildWarningCard({
    required String label,
    required String warningText,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF7ED), // Soft amber/peach background
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0xFFFED7AA), // Amber border
          width: 1.5,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text("⚠️", style: TextStyle(fontSize: 13)),
              const SizedBox(width: 6),
              Text(
                label,
                style: const TextStyle(
                  color: Color(0xFFD97706), // Amber-600
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.0,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            warningText,
            style: const TextStyle(
              color: Color(0xFF9A3412), // Warm brown text
              fontSize: 14,
              fontWeight: FontWeight.w500,
              height: 1.3,
            ),
          ),
        ],
      ),
    );
  }

}
