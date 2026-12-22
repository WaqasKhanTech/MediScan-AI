import 'dart:async';

import 'package:flutter/material.dart';

import '../../../app/theme/app_colors.dart';
import 'dart:math' as math;
import '../../onboarding/onboarding_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState(){
    super.initState();
    _navigateToNext();
  }
  void _navigateToNext(){
    Timer(Duration(seconds: 3),(){
      if (mounted){
        Navigator.pushReplacement(context, MaterialPageRoute(builder: (context)=>OnboardingScreen()));
      }

    });
  }
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              AppColors.splashGradientTop,
              AppColors.splashGradientBottom,
            ],
          ),
        ),
        child: SafeArea(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 96,
                height: 96,
                decoration: BoxDecoration(
                  color: AppColors.brandBlue,
                  borderRadius: BorderRadius.circular(28),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.brandBlue.withValues(alpha: 0.35),
                      blurRadius: 20,
                      offset: Offset(0, 8),
                    ),
                  ],
                ),
                child: Center(
                  child: Transform.rotate(
                    angle: -math.pi / 4,
                    child: _MedicinePill(),
                  ),
                ),
              ),
              SizedBox(height: 24),
              Text(
                "MediScan Ai",
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textWhite,
                  letterSpacing: 0.5,
                ),
              ),
              SizedBox(height: 12),
              Text(
                textAlign: TextAlign.center,
                "Your Smart Medicine Safety\nAssistant ",
                style: TextStyle(fontWeight: FontWeight.w400, fontSize: 13,color: AppColors.textMuted,
                height: 1.4,
                letterSpacing: 0.2),
              ),
              SizedBox(
                height: 52,
              ),
              Container(
                width: 88,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.progressTrack,
                  borderRadius: BorderRadius.circular(2)
                ),
                child: Row(
                  children: [
                    Container(
                      width: 44,
                      height: 4,
                      decoration: BoxDecoration(
                        color: AppColors.progressActive,
                        borderRadius: BorderRadius.circular(2),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.progressActive.withValues(alpha: 0.6),
                            blurRadius: 6,
                          )
                        ]
                      ),
                    )
                  ],
                )
              )
            ],
          ),
        ),
      ),
    );
  }
}

class _MedicinePill extends StatelessWidget {
  const _MedicinePill();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 22,
      height: 46,
      child: Stack(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(11),
            child: Column(
              children: [
                Expanded(child: Container(color: AppColors.pillYellow)),
                Expanded(child: Container(color: AppColors.pillRed)),
              ],
            ),
          ),
          Positioned(
            top: 6,
            left: 5,
            child: Container(
              width: 4,
              height: 12,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.6),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
