import '../medicine/data/medicine_repository.dart';
import '../medicine/models/medicine_model.dart';
import 'package:flutter/material.dart';
import 'package:mediscan_ai/features/drug_interaction/drug_interaction_screen.dart';
import 'package:mediscan_ai/features/profile/profile_screen.dart';
import '../../app/theme/app_colors.dart';
import '../reminder/medicine_reminder_screen.dart';
import '../scan/camera_scan_screen.dart';
import '../medicine_info/medicine_info_screen.dart';

/// MediScan AI - Main Dashboard Screen
/// 100% Matching Layout, Proportions, Colors and Visual Structure
class DashboardScreen extends StatefulWidget {
  final String userName;

  const DashboardScreen({
    super.key,
    this.userName = "Ahmed",
  });

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  int _selectedNavIndex = 0;
  final TextEditingController _searchController = TextEditingController();
  final MedicineRepository _repository = MedicineRepository();

  Future<List<Medicine>>? _searchFuture;



  void _onSearchChanged(String value) {
    final keyword = value.trim();

    setState(() {
      _searchFuture = keyword.isEmpty
          ? null
          : _repository.searchMedicines(keyword);
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.dashboardHeaderBg,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            // ================= 1. TOP HEADER (Greeting + Search) =================
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 12.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 4),

                  // Greeting caption
                  const Text(
                    "Good morning,",
                    style: TextStyle(
                      color: Color(0xFF8E95A5),
                      fontSize: 16,
                      fontWeight: FontWeight.w400,
                      letterSpacing: -0.2,
                    ),
                  ),

                  const SizedBox(height: 4),

                  // User Name + Waving Hand Emoji
                  Row(
                    children: [
                      Text(
                        widget.userName,
                        style: const TextStyle(
                          color: AppColors.textWhite,
                          fontSize: 28,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.5,
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Text(
                        "👋",
                        style: TextStyle(fontSize: 26),
                      ),
                    ],
                  ),

                  const SizedBox(height: 18),

                  // Rounded Pill Search Bar
                  Container(
                    height: 52,
                    decoration: BoxDecoration(
                      color: AppColors.dashboardSearchBg,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.search_rounded,
                          color: Color(0xFF5A84F8),
                          size: 24,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextField(
                            controller: _searchController,
                            onChanged: _onSearchChanged,
                            style: const TextStyle(
                              color: AppColors.textWhite,
                              fontSize: 15,
                            ),
                            decoration: const InputDecoration(
                              hintText: "Search medicine...",
                              hintStyle: TextStyle(
                                color: AppColors.dashboardSearchHint,
                                fontSize: 15,
                                fontWeight: FontWeight.w400,
                              ),
                              border: InputBorder.none,
                              isDense: true,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 12),
                ],
              ),
            ),

            // ================= 2. CURVED WHITE CONTENT SHEET =================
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
                  padding: const EdgeInsets.fromLTRB(22, 26, 22, 24),
                  child: _searchFuture != null
                      ? _buildSearchResults()
                      : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Section Header
                      const Text(
                        "QUICK ACTIONS",
                        style: TextStyle(
                          color: AppColors.dashboardSectionHeader,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.2,
                        ),
                      ),

                      const SizedBox(height: 18),

                      // 2-Column Grid (6 Cards)
                      GridView.count(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        crossAxisCount: 2,
                        mainAxisSpacing: 16,
                        crossAxisSpacing: 16,
                        childAspectRatio: 0.98,
                        children: [
                          // 1. Scan Medicine (Active Primary Blue Card)
                          _buildActionCard(
                            isPrimary: true,
                            iconWidget: const Text("📷", style: TextStyle(fontSize: 34)),
                            title: "Scan Medicine",
                            subtitle: "OCR + AI detection",
                            onTap: () {
                              Navigator.push(context, MaterialPageRoute(builder: (context)=>CameraScanScreen()));
                            },
                          ),

                          // 2. Drug Checker
                          _buildActionCard(
                            isPrimary: false,
                            iconWidget: const Text("⚠️", style: TextStyle(fontSize: 34)),
                            title: "Drug Checker",
                            subtitle: "Interaction check",
                            onTap: () {
                              Navigator.push(context, MaterialPageRoute(builder: (context)=>DrugInteractionScreen()));
                            },
                          ),

                          // 3. Reminder
                          _buildActionCard(
                            isPrimary: false,
                            iconWidget: const Text("⏰", style: TextStyle(fontSize: 34)),
                            title: "Reminder",
                            subtitle: "Medicine alerts",
                            onTap: () {
                              Navigator.push(context, MaterialPageRoute(builder: (context)=>MedicineReminderScreen()));
                            },
                          ),

                          // 4. Voice AI
                          _buildActionCard(
                            isPrimary: false,
                            iconWidget: const Text("🎙️", style: TextStyle(fontSize: 34)),
                            title: "Voice AI",
                            subtitle: "Ask anything",
                            onTap: () {
                              _showFeedback("Voice AI Assistant");
                            },
                          ),

                          // 5. Pharmacy
                          _buildActionCard(
                            isPrimary: false,
                            iconWidget: const Text("📍", style: TextStyle(fontSize: 34)),
                            title: "Pharmacy",
                            subtitle: "Find nearby",
                            onTap: () {
                              _showFeedback("Nearby Pharmacy Finder");
                            },
                          ),

                          // 6. Risk Check
                          _buildActionCard(
                            isPrimary: false,
                            iconWidget: const Text("📊", style: TextStyle(fontSize: 34)),
                            title: "Risk Check",
                            subtitle: "Safety score",
                            onTap: () {
                              _showFeedback("Health Risk & Safety Score");
                            },
                          ),
                        ],
                      ),

                      const SizedBox(height: 14),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),

      // ================= 3. BOTTOM NAVIGATION BAR =================
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 10,
              offset: const Offset(0, -3),
            ),
          ],
        ),
        child: SafeArea(
          child: Container(
            height: 64,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildNavItem(
                  index: 0,
                  icon: "🏠",
                  label: "Home",
                  isActive: _selectedNavIndex == 0,
                ),
                _buildNavItem(
                  index: 1,
                  icon: "📷",
                  label: "Scan",
                  isActive: _selectedNavIndex == 1,
                ),
                _buildNavItem(
                  index: 2,
                  icon: "⏰",
                  label: "Remind",
                  isActive: _selectedNavIndex == 2,
                ),
                _buildNavItem(
                  index: 3,
                  icon: "👤",
                  label: "Profile",
                  isActive: _selectedNavIndex == 3,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // Search results: loading, error, empty and success states.
  Widget _buildSearchResults() {
    return FutureBuilder<List<Medicine>>(
      future: _searchFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          return const Center(
            child: Text('Unable to search medicines.'),
          );
        }

        final medicines = snapshot.data ?? <Medicine>[];

        if (medicines.isEmpty) {
          return const Center(child: Text('No medicines found.'));
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'SEARCH RESULTS (${medicines.length})',
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Development preview. Test data is not for medical use.',
            ),
            const SizedBox(height: 16),
            ...medicines.map((medicine) {
              return Card(
                child: ListTile(
                  leading: const Icon(Icons.medication),
                  title: Text(medicine.brandName),
                  subtitle: Text(
                    '${medicine.genericName} · ${medicine.company}\n'
                        '${medicine.isVerified ? 'Source marked verified' : 'Unverified data'}',
                  ),
                  isThreeLine: true,
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => MedicineInfoScreen(
                          medicine: medicine,
                        ),
                      ),
                    );
                  },
                ),
              );
            }),
          ],
        );
      },
    );
  }

  // Quick Action Card Helper
  Widget _buildActionCard({
    required bool isPrimary,
    required Widget iconWidget,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: Ink(
          decoration: BoxDecoration(
            color: isPrimary ? AppColors.brandBlue : Colors.white,
            borderRadius: BorderRadius.circular(22),
            border: isPrimary
                ? null
                : Border.all(color: AppColors.dashboardCardBorder, width: 1.5),
            boxShadow: isPrimary
                ? [
              BoxShadow(
                color: AppColors.brandBlue.withValues(alpha: 0.35),
                blurRadius: 16,
                offset: const Offset(0, 8),
              ),
            ]
                : [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.02),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              iconWidget,
              const Spacer(),
              Text(
                title,
                style: TextStyle(
                  color: isPrimary ? AppColors.textWhite : AppColors.dashboardTextNavy,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.3,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                style: TextStyle(
                  color: isPrimary
                      ? const Color(0xFFD6E2FF)
                      : AppColors.dashboardTextMuted,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w400,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Bottom Navigation Bar Item Helper
  Widget _buildNavItem({
    required int index,
    required String icon,
    required String label,
    required bool isActive,
  }) {
    return InkWell(
      onTap: () {
        if (index == 2) {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => MedicineReminderScreen(),
            ),
          );
          return;
        }
        if (index ==3){
          Navigator.push(context, MaterialPageRoute(builder: (context)=>ProfileScreen()));
        }
        setState(() {
          _selectedNavIndex = index;
        });
      },
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              icon,
              style: const TextStyle(fontSize: 20),
            ),
            const SizedBox(height: 3),
            Text(
              label,
              style: TextStyle(
                color: isActive ? AppColors.brandBlue : AppColors.dashboardTextMuted,
                fontSize: 12,
                fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showFeedback(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$message clicked'),
        duration: const Duration(seconds: 1),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}
