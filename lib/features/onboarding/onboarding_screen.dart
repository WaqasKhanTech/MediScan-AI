import 'package:flutter/material.dart';
import 'package:mediscan_ai/features/authentication/login_screen.dart';


class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  // PageController manages swiping between slides
  final PageController _pageController = PageController();
  int _currentIndex = 0;

  // The 3 Onboarding Slides based on your Proposal
  final List<Map<String, dynamic>> _onboardingData = [
    {
      'title': 'Scan Any Medicine Instantly',
      'description':
          'Point your camera at any medicine strip or box. Our AI reads and identifies it in seconds.',
      'icon': Icons.camera_alt_rounded,
      'hasFlash': true,
    },
    {
      'title': 'Check Harmful Drug Interactions',
      'description':
          'Verify if multiple medicines are safe to take together. Prevent dangerous adverse interactions with AI.',
      'icon': Icons.health_and_safety_rounded,
      'hasFlash': false,
    },
    {
      'title': 'Expiry Tracker & Smart Reminders',
      'description':
          'Get color-coded expiry warnings and never miss a dose with automated scheduled medicine notifications.',
      'icon': Icons.alarm_on_rounded,
      'hasFlash': false,
    },
  ];

  void _onNext() {
    if (_currentIndex < _onboardingData.length - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    } else {
      _finishOnboarding();
    }
  }

  void _finishOnboarding() {
    // When finishing onboarding, we will navigate to Screen 3 (Login Screen)
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (context) => LoginScreen()),
    );
  }

  @override
  void dispose() {
    _pageController
        .dispose(); // Always dispose controllers to prevent memory leaks!
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            // 1. Swipeable Slides (Top Banner + Text)
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                itemCount: _onboardingData.length,
                onPageChanged: (index) {
                  setState(() {
                    _currentIndex = index;
                  });
                },
                itemBuilder: (context, index) {
                  final data = _onboardingData[index];
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Top Pastel Ice-Blue Banner
                      Container(
                        width: double.infinity,
                        height: 220,
                        color: const Color(
                          0xFFEEF2FF,
                        ), // Exact pastel tint from image
                        child: Center(
                          child: _buildBannerIllustration(
                            data['icon'] as IconData,
                            data['hasFlash'] as bool,
                          ),
                        ),
                      ),

                      const SizedBox(height: 32),

                      // Left-Aligned Title and Description
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 24.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              data['title'] as String,
                              style: const TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF0F172A), // Dark navy text
                                letterSpacing: -0.3,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              data['description'] as String,
                              style: const TextStyle(
                                fontSize: 14,
                                color: Color(
                                  0xFF64748B,
                                ), // Muted slate description
                                height: 1.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),

            // 2. Bottom Controls Area (Dots + Action Buttons)
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 24.0,
                vertical: 20.0,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Left-aligned Progress Indicator Dots
                  Row(
                    children: List.generate(
                      _onboardingData.length,
                      (index) => AnimatedContainer(
                        duration: const Duration(milliseconds: 250),
                        margin: const EdgeInsets.only(right: 6),
                        width: _currentIndex == index
                            ? 24
                            : 8, // Active pill vs inactive dot
                        height: 6,
                        decoration: BoxDecoration(
                          color: _currentIndex == index
                              ? const Color(0xFF4F6BFF) // Active vibrant blue
                              : const Color(0xFFE2E8F0), // Inactive gray
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 20),

                  // Bottom Buttons Row (Skip & Next)
                  Row(
                    children: [
                      // Skip Button (Light Pill)
                      Expanded(
                        child: SizedBox(
                          height: 50,
                          child: TextButton(
                            onPressed: _finishOnboarding,
                            style: TextButton.styleFrom(
                              backgroundColor: const Color(
                                0xFFF1F5F9,
                              ), // Light gray
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(
                                  25,
                                ), // Pill radius
                              ),
                            ),
                            child: const Text(
                              'Skip',
                              style: TextStyle(
                                color: Color(0xFF475569),
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(width: 14),

                      // Next Button (Vibrant Blue Pill)
                      Expanded(
                        child: SizedBox(
                          height: 50,
                          child: ElevatedButton(
                            onPressed: _onNext,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(
                                0xFF4F6BFF,
                              ), // Vibrant blue
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(
                                  25,
                                ), // Pill radius
                              ),
                            ),
                            child: Text(
                              _currentIndex == _onboardingData.length - 1
                                  ? 'Get Started →'
                                  : 'Next →',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Camera Illustration matching the screenshot
  Widget _buildBannerIllustration(IconData icon, bool hasFlash) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        // Camera Body
        Container(
          width: 80,
          height: 60,
          decoration: BoxDecoration(
            color: const Color(0xFF334155), // Slate camera body
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.12),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Center(
            // Lens
            child: Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: const Color(0xFF00B4D8), // Cyan lens
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 2.5),
              ),
            ),
          ),
        ),

        // Flash Star (💥) on top
        if (hasFlash)
          const Positioned(
            top: -14,
            right: -8,
            child: Icon(
              Icons.bolt_rounded,
              color: Color(0xFFFFA000), // Glowing orange/yellow flash
              size: 34,
            ),
          ),
      ],
    );
  }
}
