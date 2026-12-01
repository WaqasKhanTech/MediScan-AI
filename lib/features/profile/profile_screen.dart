import 'package:flutter/material.dart';
import '../../app/theme/app_colors.dart';
import '../authentication/login_screen.dart';
import '../reminder/medicine_reminder_screen.dart';
import '../scan/camera_scan_screen.dart';

/// Screen 13: User Profile & Health Settings Screen
class ProfileScreen extends StatefulWidget {
  final String userName;
  final String userEmail;

  const ProfileScreen({
    super.key,
    this.userName = 'Ahmed Khan',
    this.userEmail = 'ahmed@email.com',
  });

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  // Health Profile State
  String _bloodType = 'A+';
  String _allergies = 'Penicillin';
  String _disease = 'Liver Issue';

  // Settings State
  String _language = 'English';
  bool _notificationsEnabled = true;

  // Helper to get first letter for avatar
  String get _avatarInitial {
    final trimmed = widget.userName.trim();
    return trimmed.isNotEmpty ? trimmed[0].toUpperCase() : 'A';
  }

  // Dialog for picking from fixed options (Blood Type / Language)
  void _showOptionPickerDialog({
    required String title,
    required List<String> options,
    required String currentValue,
    required ValueChanged<String> onSelected,
  }) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Text(
          title,
          style: const TextStyle(
            color: AppColors.dashboardTextNavy,
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: options.map((option) {
            final isSelected = option == currentValue;
            return ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 8),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              title: Text(
                option,
                style: TextStyle(
                  color: isSelected
                      ? AppColors.brandBlue
                      : AppColors.dashboardTextNavy,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
              trailing: isSelected
                  ? const Icon(Icons.check_circle, color: AppColors.brandBlue)
                  : null,
              onTap: () {
                onSelected(option);
                Navigator.pop(dialogContext);
              },
            );
          }).toList(),
        ),
      ),
    );
  }

  // Dialog for editing text values (Allergies / Disease)
  void _showEditTextDialog({
    required String title,
    required String hint,
    required String currentValue,
    required ValueChanged<String> onSaved,
  }) {
    final controller = TextEditingController(text: currentValue);

    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Text(
          title,
          style: const TextStyle(
            color: AppColors.dashboardTextNavy,
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
        ),
        content: TextField(
          controller: controller,
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          decoration: InputDecoration(
            hintText: hint,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 12,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(
                color: AppColors.brandBlue,
                width: 1.5,
              ),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text(
              'Cancel',
              style: TextStyle(color: AppColors.dashboardTextMuted),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.brandBlue,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            onPressed: () {
              final text = controller.text.trim();
              if (text.isNotEmpty) {
                onSaved(text);
              }
              Navigator.pop(dialogContext);
            },
            child: const Text('Save', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  // Logout confirmation dialog
  void _showLogoutDialog() {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text(
          'Logout',
          style: TextStyle(
            color: AppColors.dashboardTextNavy,
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
        ),
        content: const Text(
          'Are you sure you want to logout from MediScan AI?',
          style: TextStyle(
            color: AppColors.dashboardSectionHeader,
            fontSize: 14,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text(
              'Cancel',
              style: TextStyle(color: AppColors.dashboardTextMuted),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFDC2626),
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            onPressed: () {
              Navigator.pop(dialogContext);
              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(builder: (_) => const LoginScreen()),
                    (route) => false,
              );
            },
            child: const Text('Logout', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FD),
      body: Column(
        children: [
          // ================= 1. TOP DARK PROFILE HEADER =================
          _buildProfileHeader(),

          // ================= 2. HEALTH PROFILE & SETTINGS LIST =================
          Expanded(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Section 1: HEALTH PROFILE
                  _buildSectionLabel('HEALTH PROFILE'),
                  const SizedBox(height: 10),

                  _buildProfileTile(
                    emoji: '🩸',
                    title: 'Blood Type: $_bloodType',
                    onTap: () {
                      _showOptionPickerDialog(
                        title: 'Select Blood Type',
                        options: const [
                          'A+',
                          'A-',
                          'B+',
                          'B-',
                          'O+',
                          'O-',
                          'AB+',
                          'AB-',
                        ],
                        currentValue: _bloodType,
                        onSelected: (val) => setState(() => _bloodType = val),
                      );
                    },
                  ),
                  const SizedBox(height: 10),

                  _buildProfileTile(
                    emoji: '🧬',
                    title: 'Allergies: $_allergies',
                    onTap: () {
                      _showEditTextDialog(
                        title: 'Update Allergies',
                        hint: 'e.g. Penicillin, Sulfa, None',
                        currentValue: _allergies,
                        onSaved: (val) => setState(() => _allergies = val),
                      );
                    },
                  ),
                  const SizedBox(height: 10),

                  _buildProfileTile(
                    emoji: '🏥',
                    title: 'Disease: $_disease',
                    onTap: () {
                      _showEditTextDialog(
                        title: 'Medical Condition',
                        hint: 'e.g. Liver Issue, Diabetes, None',
                        currentValue: _disease,
                        onSaved: (val) => setState(() => _disease = val),
                      );
                    },
                  ),

                  const SizedBox(height: 22),

                  // Section 2: SETTINGS
                  _buildSectionLabel('SETTINGS'),
                  const SizedBox(height: 10),

                  _buildProfileTile(
                    emoji: '🌐',
                    title: 'Language: $_language',
                    onTap: () {
                      _showOptionPickerDialog(
                        title: 'Select Language',
                        options: const ['English', 'Urdu', 'Pashto'],
                        currentValue: _language,
                        onSelected: (val) => setState(() => _language = val),
                      );
                    },
                  ),
                  const SizedBox(height: 10),

                  _buildProfileTile(
                    emoji: '🔔',
                    title:
                    'Notifications: ${_notificationsEnabled ? "On" : "Off"}',
                    onTap: () {
                      setState(() {
                        _notificationsEnabled = !_notificationsEnabled;
                      });
                    },
                  ),
                  const SizedBox(height: 10),

                  _buildProfileTile(
                    emoji: '🚪',
                    title: 'Logout',
                    isDestructive: true,
                    showChevron: false,
                    onTap: _showLogoutDialog,
                  ),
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

  // Dark Navy Header with Centered Avatar, Name & Email
  Widget _buildProfileHeader() {
    return Container(
      width: double.infinity,
      color: AppColors.dashboardHeaderBg,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 26),
          child: Column(
            children: [
              // Centered top indicator bar
              Container(
                width: 44,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.35),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(height: 22),

              // Blue Initials Circle Avatar
              CircleAvatar(
                radius: 34,
                backgroundColor: AppColors.brandBlue,
                child: Text(
                  _avatarInitial,
                  style: const TextStyle(
                    color: AppColors.textWhite,
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(height: 14),

              // User Full Name
              Text(
                widget.userName,
                style: const TextStyle(
                  color: AppColors.textWhite,
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.3,
                ),
              ),
              const SizedBox(height: 4),

              // User Email
              Text(
                widget.userEmail,
                style: const TextStyle(
                  color: AppColors.textMuted,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w400,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Uppercase Section Title
  Widget _buildSectionLabel(String title) {
    return Text(
      title,
      style: const TextStyle(
        color: AppColors.dashboardSectionHeader,
        fontSize: 12,
        fontWeight: FontWeight.w700,
        letterSpacing: 1.0,
      ),
    );
  }

  // Reusable White Profile/Setting Row Card
  Widget _buildProfileTile({
    required String emoji,
    required String title,
    required VoidCallback onTap,
    bool isDestructive = false,
    bool showChevron = true,
  }) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: AppColors.dashboardCardBorder,
              width: 1.2,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.02),
                blurRadius: 8,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Row(
            children: [
              Text(emoji, style: const TextStyle(fontSize: 20)),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    color: isDestructive
                        ? const Color(0xFFDC2626)
                        : AppColors.dashboardTextNavy,
                    fontSize: 14.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              if (showChevron)
                const Icon(
                  Icons.chevron_right_rounded,
                  color: AppColors.dashboardTextMuted,
                  size: 22,
                ),
            ],
          ),
        ),
      ),
    );
  }

  // Bottom Navigation Bar matching DashboardScreen (Profile tab active)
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
                      builder: (_) => const CameraScanScreen(),
                    ),
                  );
                },
              ),
              _buildNavItem(
                icon: '⏰',
                label: 'Remind',
                isActive: false,
                onTap: () {
                  Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const MedicineReminderScreen(),
                    ),
                  );
                },
              ),
              _buildNavItem(
                icon: '👤',
                label: 'Profile',
                isActive: true,
                onTap: () {},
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