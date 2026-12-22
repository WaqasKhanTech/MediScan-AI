import 'package:flutter/material.dart';
import 'package:mediscan_ai/features/allergy_warning/allergy_warning_screen.dart';

class DrugInteractionScreen extends StatefulWidget {
  const DrugInteractionScreen({super.key});

  @override
  State<DrugInteractionScreen> createState() => _DrugInteractionScreenState();
}

class _DrugInteractionScreenState extends State<DrugInteractionScreen> {
  // Initial medicine list matching the design
  final List<String> _medicines = ['Panadol', 'Brufen'];

  // Flag to display the results
  bool _hasChecked = true;

  // Controller for adding new medicine
  final TextEditingController _medicineInputController = TextEditingController();

  void _showAddMedicineDialog() {
    _medicineInputController.clear();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text(
          'Add Medicine',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
        ),
        content: TextField(
          controller: _medicineInputController,
          autofocus: true,
          decoration: InputDecoration(
            hintText: 'e.g. Aspirin, Amoxicillin',
            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel', style: TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF4361EE),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            onPressed: () {
              final text = _medicineInputController.text.trim();
              if (text.isNotEmpty) {
                setState(() {
                  _medicines.add(text);
                });
                Navigator.pop(context);
              }
            },
            child: const Text('Add', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _medicineInputController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FD),
      body: SafeArea(
        child: Column(
          children: [
            // ---------------- TOP DARK HEADER ----------------
            _buildDarkHeader(),

            // ---------------- MAIN SCROLLABLE CONTENT ----------------
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 20.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Section Title
                    const Text(
                      'MY MEDICINES',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF64748B),
                        letterSpacing: 0.8,
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Medicines Chips Wrap
                    _buildMedicineChipsWrap(),

                    const SizedBox(height: 24),

                    // Check Interactions Now Button
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF4361EE),
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        onPressed: () {
                          setState(() {
                            _hasChecked = true;
                          });
                        },
                        child: const Text(
                          'Check Interactions Now',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),


                    const SizedBox(height: 24),

                    // ---------------- RESULTS SECTION ----------------
                    if (_hasChecked) ...[
                      // Warning Card
                      _buildInteractionWarningCard(
                        title: 'Interaction Warning!',
                        description:
                        'Panadol + Brufen taken frequently may cause overdose risk and kidney stress. Avoid combining daily.',
                      ),

                      const SizedBox(height: 14),

                      // Safe Status Card
                      _buildSafeStatusCard(
                        text: 'Panadol alone — Safe to use',
                      ),
                    ],
                    SizedBox(height: 16,),
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor:  Colors.red,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const AllergyWarningScreen(
                                medicineScanned: 'Amoxicillin',
                                allergenContained: 'Penicillin',
                                userAllergy: 'Penicillin',
                                riskLevel: 'HIGH — DO NOT TAKE',
                              )
                            ),
                          );
                        },
                        child: const Text(
                          'Check Allergy Alert!',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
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

  // Header Widget
  Widget _buildDarkHeader() {
    return Container(
      width: double.infinity,
      color: const Color(0xFF161828),
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Centered drag bar
          Center(
            child: Container(
              width: 44,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.35),
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ),
          const SizedBox(height: 14),

          // Header Row with Title and More Options
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Drug Interaction Checker',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              IconButton(
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
                icon: const Icon(Icons.more_horiz, color: Colors.white70),
                onPressed: () {},
              ),
            ],
          ),
          const SizedBox(height: 6),
          const Text(
            'Add all medicines you are taking',
            style: TextStyle(
              color: Color(0xFF94A3B8),
              fontSize: 13,
            ),
          ),

        ],
      ),
    );
  }

  // Wrap Chips Widget
  Widget _buildMedicineChipsWrap() {
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        // Added medicine chips
        ..._medicines.asMap().entries.map((entry) {
          int index = entry.key;
          String medicine = entry.value;

          return Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(30),
              border: Border.all(color: const Color(0xFFE2E8F0), width: 1.2),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.02),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('💊', style: TextStyle(fontSize: 13)),
                const SizedBox(width: 6),
                Text(
                  medicine,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF1E293B),
                  ),
                ),
                const SizedBox(width: 8),
                InkWell(
                  onTap: () {
                    setState(() {
                      _medicines.removeAt(index);
                    });
                  },
                  child: const Icon(
                    Icons.close,
                    size: 14,
                    color: Color(0xFFF87171),
                  ),
                ),
              ],
            ),
          );
        }),

        // "+ Add Medicine" Button
        InkWell(
          borderRadius: BorderRadius.circular(30),
          onTap: _showAddMedicineDialog,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: const Color(0xFFEEF4FF),
              borderRadius: BorderRadius.circular(30),
              border: Border.all(
                color: const Color(0xFF93C5FD),
                width: 1.2,
                style: BorderStyle.solid,
              ),
            ),
            child: const Text(
              '+ Add Medicine',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: Color(0xFF3B82F6),
              ),
            ),
          ),
        ),
      ],
    );
  }

  // Warning Alert Card
  Widget _buildInteractionWarningCard({
    required String title,
    required String description,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF1F0),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFFFCCC7), width: 1.2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text('⚠️', style: TextStyle(fontSize: 14)),
              const SizedBox(width: 8),
              Text(
                title,
                style: const TextStyle(
                  color: Color(0xFFE11D48),
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            description,
            style: const TextStyle(
              color: Color(0xFF7F1D1D),
              fontSize: 12.5,
              height: 1.45,
              fontWeight: FontWeight.w400,
            ),
          ),
        ],
      ),
    );
  }

  // Safe Status Card
  Widget _buildSafeStatusCard({required String text}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: const Color(0xFFEFFFF4),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFB7EB8F), width: 1.2),
      ),
      child: Row(
        children: [
          const Text('✅', style: TextStyle(fontSize: 14)),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                color: Color(0xFF16A34A),
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}