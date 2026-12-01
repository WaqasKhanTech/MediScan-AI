import 'package:flutter/material.dart';
import '../../app/theme/app_colors.dart';
import '../scan/camera_scan_screen.dart';

/// Data model representing a single medicine reminder item
class MedicineReminder {
  final String id;
  final String medicineName;
  final String time;
  final String mealNote;
  final String emoji;
  bool isEnabled;

  MedicineReminder({
    required this.id,
    required this.medicineName,
    required this.time,
    required this.mealNote,
    required this.emoji,
    this.isEnabled = true,
  });
}

/// Screen 9: Medicine Reminders Screen
class MedicineReminderScreen extends StatefulWidget {
  const MedicineReminderScreen({super.key});

  @override
  State<MedicineReminderScreen> createState() => _MedicineReminderScreenState();
}

class _MedicineReminderScreenState extends State<MedicineReminderScreen> {
  // Initial reminders matching Screen 9 prototype
  final List<MedicineReminder> _reminders = [
    MedicineReminder(
      id: '1',
      medicineName: 'Panadol 500mg',
      time: '8:00 AM',
      mealNote: 'After breakfast',
      emoji: '💊',
      isEnabled: true,
    ),
    MedicineReminder(
      id: '2',
      medicineName: 'Augmentin 625mg',
      time: '2:00 PM',
      mealNote: 'After lunch',
      emoji: '💉',
      isEnabled: true,
    ),
    MedicineReminder(
      id: '3',
      medicineName: 'Vitamin D3',
      time: '9:00 PM',
      mealNote: 'Before sleep',
      emoji: '🧴',
      isEnabled: false,
    ),
  ];

  final TextEditingController _nameController = TextEditingController();

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  // Opens bottom sheet to create and add a new reminder
  void _openAddReminderSheet() {
    _nameController.clear();
    TimeOfDay selectedTime = TimeOfDay.now();
    String selectedMealNote = 'After breakfast';
    String selectedEmoji = '💊';

    const List<String> mealOptions = [
      'Before breakfast',
      'After breakfast',
      'After lunch',
      'After dinner',
      'Before sleep',
    ];

    const List<String> emojiOptions = ['💊', '💉', '🧴', '🩺'];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                16,
                20,
                MediaQuery.of(context).viewInsets.bottom + 24,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Drag handle
                  Center(
                    child: Container(
                      width: 42,
                      height: 4,
                      decoration: BoxDecoration(
                        color: const Color(0xFFE2E8F0),
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  const Text(
                    'Add New Reminder',
                    style: TextStyle(
                      color: AppColors.dashboardTextNavy,
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Medicine Name Input
                  TextField(
                    controller: _nameController,
                    textCapitalization: TextCapitalization.words,
                    decoration: InputDecoration(
                      labelText: 'Medicine Name & Dose',
                      hintText: 'e.g. Panadol 500mg',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(
                          color: AppColors.brandBlue,
                          width: 1.5,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Time Picker Row
                  InkWell(
                    onTap: () async {
                      final picked = await showTimePicker(
                        context: context,
                        initialTime: selectedTime,
                      );
                      if (picked != null) {
                        setSheetState(() {
                          selectedTime = picked;
                        });
                      }
                    },
                    borderRadius: BorderRadius.circular(14),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 14,
                      ),
                      decoration: BoxDecoration(
                        border: Border.all(color: AppColors.dashboardCardBorder),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        children: [
                          const Text('⏰', style: TextStyle(fontSize: 18)),
                          const SizedBox(width: 10),
                          Text(
                            'Reminder Time: ${selectedTime.format(context)}',
                            style: const TextStyle(
                              color: AppColors.dashboardTextNavy,
                              fontSize: 14.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const Spacer(),
                          const Text(
                            'Change',
                            style: TextStyle(
                              color: AppColors.brandBlue,
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Meal Timing Chips
                  const Text(
                    'Schedule Note',
                    style: TextStyle(
                      color: AppColors.dashboardSectionHeader,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: mealOptions.map((note) {
                      final isSelected = selectedMealNote == note;
                      return ChoiceChip(
                        label: Text(note),
                        selected: isSelected,
                        selectedColor: AppColors.brandBlue.withValues(alpha: 0.15),
                        labelStyle: TextStyle(
                          color: isSelected
                              ? AppColors.brandBlue
                              : AppColors.dashboardTextNavy,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                        onSelected: (_) {
                          setSheetState(() => selectedMealNote = note);
                        },
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 14),

                  // Medicine Type Icon Selector
                  const Text(
                    'Medicine Type',
                    style: TextStyle(
                      color: AppColors.dashboardSectionHeader,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: emojiOptions.map((emoji) {
                      final isSelected = selectedEmoji == emoji;
                      return Padding(
                        padding: const EdgeInsets.only(right: 10),
                        child: InkWell(
                          onTap: () {
                            setSheetState(() => selectedEmoji = emoji);
                          },
                          borderRadius: BorderRadius.circular(12),
                          child: Container(
                            width: 46,
                            height: 46,
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? AppColors.brandBlue.withValues(alpha: 0.15)
                                  : const Color(0xFFF3F6FC),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: isSelected
                                    ? AppColors.brandBlue
                                    : Colors.transparent,
                                width: 1.5,
                              ),
                            ),
                            child: Center(
                              child: Text(
                                emoji,
                                style: const TextStyle(fontSize: 22),
                              ),
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 20),

                  // Save Button
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.brandBlue,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(25),
                        ),
                      ),
                      onPressed: () {
                        final name = _nameController.text.trim();
                        if (name.isEmpty) return;

                        final formattedTime = selectedTime.format(context);
                        setState(() {
                          _reminders.add(
                            MedicineReminder(
                              id: DateTime.now().millisecondsSinceEpoch.toString(),
                              medicineName: name,
                              time: formattedTime,
                              mealNote: selectedMealNote,
                              emoji: selectedEmoji,
                              isEnabled: true,
                            ),
                          );
                        });
                        Navigator.pop(sheetContext);
                      },
                      child: const Text(
                        'Save Reminder',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FD),
      body: Column(
        children: [
          // ================= 1. TOP DARK HEADER =================
          _buildDarkHeader(),

          // ================= 2. REMINDERS LIST + CTA BUTTON =================
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
              child: Column(
                children: [
                  Expanded(
                    child: _reminders.isEmpty
                        ? _buildEmptyState()
                        : ListView.separated(
                      physics: const BouncingScrollPhysics(),
                      itemCount: _reminders.length,
                      separatorBuilder: (_, _) =>
                      const SizedBox(height: 14),
                      itemBuilder: (context, index) {
                        return _buildReminderCard(_reminders[index]);
                      },
                    ),
                  ),

                  const SizedBox(height: 16),

                  // "+ Add New Reminder" Pill Button
                  _buildAddReminderButton(),
                ],
              ),
            ),
          ),
        ],
      ),

      // ================= 3. BOTTOM NAVIGATION BAR =================
      bottomNavigationBar: _buildBottomNavBar(),
    );
  }

  // Dark Navy Header matching Screen 9 & Drug Interaction Screen
  Widget _buildDarkHeader() {
    return Container(
      width: double.infinity,
      color: AppColors.dashboardHeaderBg,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Centered top indicator bar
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
              const SizedBox(height: 16),

              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: const [
                        Text(
                          'Medicine Reminders',
                          style: TextStyle(
                            color: AppColors.textWhite,
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.3,
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(
                          "Today's schedule",
                          style: TextStyle(
                            color: AppColors.textMuted,
                            fontSize: 13.5,
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Individual Medicine Reminder Card
  Widget _buildReminderCard(MedicineReminder reminder) {
    return Dismissible(
      key: ValueKey(reminder.id),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        decoration: BoxDecoration(
          color: const Color(0xFFFEE2E2),
          borderRadius: BorderRadius.circular(18),
        ),
        child: const Icon(Icons.delete_outline, color: Color(0xFFDC2626)),
      ),
      onDismissed: (_) {
        setState(() {
          _reminders.removeWhere((item) => item.id == reminder.id);
        });
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: AppColors.dashboardCardBorder,
            width: 1.2,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.03),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            // Soft Blue Icon Square
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: const Color(0xFFF0F4FF),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Center(
                child: Text(
                  reminder.emoji,
                  style: const TextStyle(fontSize: 24),
                ),
              ),
            ),

            const SizedBox(width: 14),

            // Medicine Name & Time/Meal Subtitle
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    reminder.medicineName,
                    style: TextStyle(
                      color: reminder.isEnabled
                          ? AppColors.dashboardTextNavy
                          : AppColors.dashboardTextMuted,
                      fontSize: 15.5,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.2,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Row(
                    children: [
                      const Text('⏰', style: TextStyle(fontSize: 12)),
                      const SizedBox(width: 5),
                      Expanded(
                        child: Text(
                          '${reminder.time} · ${reminder.mealNote}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.dashboardTextMuted,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(width: 8),

            // Active/Inactive Toggle Switch
            Switch.adaptive(
              value: reminder.isEnabled,
              activeTrackColor: AppColors.brandBlue,
              activeThumbColor: Colors.white,
              inactiveTrackColor: const Color(0xFFE2E8F0),
              inactiveThumbColor: Colors.white,
              onChanged: (value) {
                setState(() {
                  reminder.isEnabled = value;
                });
              },
            ),
          ],
        ),
      ),
    );
  }

  // Empty State if user swipes away all reminders
  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: const [
          Text('⏰', style: TextStyle(fontSize: 42)),
          SizedBox(height: 12),
          Text(
            'No reminders scheduled',
            style: TextStyle(
              color: AppColors.dashboardTextNavy,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
          SizedBox(height: 4),
          Text(
            'Tap "+ Add New Reminder" below to add one.',
            style: TextStyle(
              color: AppColors.dashboardTextMuted,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }

  // Primary Blue Pill Button
  Widget _buildAddReminderButton() {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.brandBlue,
          elevation: 4,
          shadowColor: AppColors.brandBlue.withValues(alpha: 0.35),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(26),
          ),
        ),
        onPressed: _openAddReminderSheet,
        child: const Text(
          '+ Add New Reminder',
          style: TextStyle(
            color: Colors.white,
            fontSize: 15,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }

  // Bottom Navigation Bar matching DashboardScreen (Remind tab active)
  Widget _buildBottomNavBar() {
    return Container(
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
                icon: '🏠',
                label: 'Home',
                isActive: false,
                onTap: () => Navigator.pop(context),
              ),
              _buildNavItem(
                icon: '📷',
                label: 'Scan',
                isActive: false,
                onTap: () {
                  Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const CameraScanScreen(),
                    ),
                  );
                },
              ),
              _buildNavItem(
                icon: '⏰',
                label: 'Remind',
                isActive: true,
                onTap: () {},
              ),
              _buildNavItem(
                icon: '👤',
                label: 'Profile',
                isActive: false,
                onTap: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Profile screen coming next'),
                      duration: Duration(seconds: 1),
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem({
    required String icon,
    required String label,
    required bool isActive,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(icon, style: const TextStyle(fontSize: 20)),
            const SizedBox(height: 3),
            Text(
              label,
              style: TextStyle(
                color: isActive
                    ? AppColors.brandBlue
                    : AppColors.dashboardTextMuted,
                fontSize: 12,
                fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}