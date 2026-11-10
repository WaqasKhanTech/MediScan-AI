import 'package:flutter/material.dart';
import 'package:mediscan_ai/features/splash/screens/splash_screen.dart';
class MediScanApp extends StatelessWidget {
  const MediScanApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: "MediScan Ai",
      debugShowCheckedModeBanner: false,
      home: SplashScreen(),

    );
  }
}
