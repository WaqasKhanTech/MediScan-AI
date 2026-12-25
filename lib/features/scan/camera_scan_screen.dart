import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../../app/theme/app_colors.dart';
import 'services/image_service.dart';

/// Camera and Gallery Medicine Image Acquisition
class CameraScanScreen extends StatefulWidget {
  const CameraScanScreen({super.key});

  @override
  State<CameraScanScreen> createState() => _CameraScanScreenState();
}

class _CameraScanScreenState extends State<CameraScanScreen> {
  // ================= STATE VARIABLES =================

  final ImageService _imageService = ImageService();

  XFile? _selectedImage;

  bool _isPicking = false;

  String _selectedLanguage = 'EN';

  // ================= IMAGE SELECTION METHOD =================

  Future<void> _pickImage(ImageSource source) async {
    // Prevent multiple image selection requests.
    if (_isPicking) return;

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

            // ================= 3. LANGUAGE SELECTOR =================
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

            // ================= 4. BOTTOM ACTION CONTROLS =================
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
                    onTap: _isPicking
                        ? null
                        : () {
                            _pickImage(ImageSource.gallery);
                          },
                  ),

                  // Camera Capture Button
                  GestureDetector(
                    onTap: _isPicking
                        ? null
                        : () {
                            _pickImage(ImageSource.camera);
                          },
                    child: Container(
                      width: 72,
                      height: 72,
                      decoration: BoxDecoration(
                        color: AppColors.brandBlue.withValues(
                          alpha: _isPicking ? 0.5 : 1.0,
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
                    onTap: _isPicking
                        ? null
                        : () {
                            _showActionSnackbar(
                              'Use the flash controls in your device camera.',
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
        // Display the selected image.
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
        // Display placeholder when no image exists.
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

        // Display loading overlay during image selection.
        if (_isPicking)
          const ColoredBox(
            color: Colors.black54,
            child: Center(
              child: CircularProgressIndicator(color: Color(0xFF5A84F8)),
            ),
          ),
      ],
    );
  }

  // ================= LANGUAGE PILL BUILDER =================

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
