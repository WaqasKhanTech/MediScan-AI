import 'package:flutter/material.dart';
import '../../app/theme/app_colors.dart';
import '../medicine_info/medicine_info_screen.dart';

/// Screen 5: Camera Scan (OCR + AI Detection)
/// 100% Matching Layout, HUD Reticle, Language Switcher, and Controls
class CameraScanScreen extends StatefulWidget {
  const CameraScanScreen({super.key});

  @override
  State<CameraScanScreen> createState() => _CameraScanScreenState();
}

class _CameraScanScreenState extends State<CameraScanScreen>
    with SingleTickerProviderStateMixin {
  // Multilingual State: 'EN', 'اردو', 'پښتو'
  String _selectedLanguage = 'EN';
  bool _isFlashOn = false;

  // Animation controller for the laser sweep line
  late AnimationController _laserController;
  late Animation<double> _laserAnimation;

  @override
  void initState() {
    super.initState();
    _laserController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat(reverse: true);

    _laserAnimation = Tween<double>(begin: -0.75, end: 0.75).animate(
      CurvedAnimation(parent: _laserController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _laserController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.dashboardHeaderBg,
      body: SafeArea(
        child: Column(
          children: [
            // ================= 1. TOP APP BAR =================
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 12.0),
              child: Row(
                children: [
                  // Back Button (Rounded Square Container)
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

                  // Title
                  const Text(
                    "Scan Medicine",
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

            // ================= 2. VIEWFINDER / CAMERA RETICLE =================
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 8.0),
                child: Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: const Color(0xFF0C0E1A), // Dark camera feed placeholder
                    borderRadius: BorderRadius.circular(28),
                    border: Border.all(
                      color: const Color(0xFF1E233D),
                      width: 1.5,
                    ),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(28),
                    child: Stack(
                      children: [
                        // Reticle Corner Brackets (Custom Vector Painter)
                        CustomPaint(
                          size: Size.infinite,
                          painter: ScannerReticlePainter(
                            cornerColor: const Color(0xFF5A84F8),
                            strokeWidth: 3.5,
                            cornerLength: 32,
                            padding: 24,
                          ),
                        ),

                        // Animated Laser Scan Line
                        AnimatedBuilder(
                          animation: _laserAnimation,
                          builder: (context, child) {
                            return Align(
                              alignment: Alignment(0, _laserAnimation.value),
                              child: Container(
                                height: 2.5,
                                margin: const EdgeInsets.symmetric(horizontal: 36),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(2),
                                  gradient: const LinearGradient(
                                    colors: [
                                      Colors.transparent,
                                      Color(0xFF5A84F8),
                                      Color(0xFF8BB0FF),
                                      Color(0xFF5A84F8),
                                      Colors.transparent,
                                    ],
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: const Color(0xFF5A84F8).withValues(alpha: 0.6),
                                      blurRadius: 10,
                                      spreadRadius: 1,
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),

                        // Guidance Caption at Bottom of Frame
                        Positioned(
                          left: 0,
                          right: 0,
                          bottom: 24,
                          child: Center(
                            child: Text(
                              "Align medicine name inside frame",
                              style: TextStyle(
                                color: const Color(0xFF8E95A5).withValues(alpha: 0.8),
                                fontSize: 13,
                                fontWeight: FontWeight.w400,
                                letterSpacing: 0.2,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),

            const SizedBox(height: 14),

            // ================= 3. MULTILINGUAL SELECTOR (EN / اردو / پښتو) =================
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _buildLanguagePill("EN", isEnglish: true),
                const SizedBox(width: 12),
                _buildLanguagePill("اردو"),
                const SizedBox(width: 12),
                _buildLanguagePill("پښتو"),
              ],
            ),

            const SizedBox(height: 20),

            // ================= 4. BOTTOM ACTION CONTROLS =================
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  // Upload Button (Left)
                  _buildControlPill(
                    icon: "📁",
                    label: "Upload",
                    onTap: () {
                      _showActionSnackbar("Select Medicine photo from Gallery");
                    },
                  ),

                  // Center Capture Button (Hero Blue Circle)
                  GestureDetector(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const MedicineInfoScreen(),
                        ),
                      );
                    },
                    child: Container(
                      width: 72,
                      height: 72,
                      decoration: BoxDecoration(
                        color: AppColors.brandBlue,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.brandBlue.withValues(alpha: 0.5),
                            blurRadius: 22,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: const Center(
                        child: Text(
                          "📷",
                          style: TextStyle(fontSize: 32),
                        ),
                      ),
                    ),
                  ),

                  // Flash Button (Right)
                  _buildControlPill(
                    icon: "💡",
                    label: "Flash",
                    isActive: _isFlashOn,
                    onTap: () {
                      setState(() {
                        _isFlashOn = !_isFlashOn;
                      });
                      _showActionSnackbar(
                        _isFlashOn ? "Flash Turned ON" : "Flash Turned OFF",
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

  // Language Pill Builder
  Widget _buildLanguagePill(String language, {bool isEnglish = false}) {
    final bool isSelected = _selectedLanguage == language;

    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedLanguage = language;
        });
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

  // Upload & Flash Control Pill Builder
  Widget _buildControlPill({
    required String icon,
    required String label,
    required VoidCallback onTap,
    bool isActive = false,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(24),
      child: Container(
        height: 48,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        decoration: BoxDecoration(
          color: isActive
              ? AppColors.brandBlue.withValues(alpha: 0.3)
              : AppColors.dashboardSearchBg,
          borderRadius: BorderRadius.circular(24),
          border: isActive
              ? Border.all(color: AppColors.brandBlue, width: 1.5)
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(icon, style: const TextStyle(fontSize: 16)),
            const SizedBox(width: 8),
            Text(
              label,
              style: const TextStyle(
                color: Colors.white,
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

  void _showActionSnackbar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        duration: const Duration(seconds: 1),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}

/// Custom Vector Painter for the 4 HUD Corner Brackets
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

    // 1. Top-Left Corner ┌
    final pathTL = Path()
      ..moveTo(left, top + cornerLength)
      ..lineTo(left, top + cornerRadius)
      ..quadraticBezierTo(left, top, left + cornerRadius, top)
      ..lineTo(left + cornerLength, top);
    canvas.drawPath(pathTL, paint);

    // 2. Top-Right Corner ┐
    final pathTR = Path()
      ..moveTo(right - cornerLength, top)
      ..lineTo(right - cornerRadius, top)
      ..quadraticBezierTo(right, top, right, top + cornerRadius)
      ..lineTo(right, top + cornerLength);
    canvas.drawPath(pathTR, paint);

    // 3. Bottom-Left Corner └
    final pathBL = Path()
      ..moveTo(left, bottom - cornerLength)
      ..lineTo(left, bottom - cornerRadius)
      ..quadraticBezierTo(left, bottom, left + cornerRadius, bottom)
      ..lineTo(left + cornerLength, bottom);
    canvas.drawPath(pathBL, paint);

    // 4. Bottom-Right Corner ┘
    final pathBR = Path()
      ..moveTo(right - cornerLength, bottom)
      ..lineTo(right - cornerRadius, bottom)
      ..quadraticBezierTo(right, bottom, right, bottom - cornerRadius)
      ..lineTo(right, bottom - cornerLength);
    canvas.drawPath(pathBR, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}