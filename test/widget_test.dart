import 'package:flutter_test/flutter_test.dart';
import 'package:mediscan_ai/app/app.dart';
import 'package:mediscan_ai/features/onboarding/onboarding_screen.dart';
import 'package:mediscan_ai/features/splash/screens/splash_screen.dart';

void main() {
  testWidgets('MediScan AI starts and opens onboarding', (tester) async {
    await tester.pumpWidget(const MediScanApp());

    expect(find.byType(SplashScreen), findsOneWidget);
    expect(find.text('MediScan Ai'), findsOneWidget);
    expect(find.byType(OnboardingScreen), findsNothing);

    // Advance the three-second splash timer and finish the route transition.
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();

    expect(find.byType(SplashScreen), findsNothing);
    expect(find.byType(OnboardingScreen), findsOneWidget);
    expect(find.text('Scan Any Medicine Instantly'), findsOneWidget);
  });
}
