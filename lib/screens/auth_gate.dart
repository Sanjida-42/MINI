import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../services/auth_service.dart';
import 'onboarding.dart';
import 'home.dart';

/// AuthGate handles authentication state and routes users accordingly
/// - If user is logged in -> Home screen
/// - If user is not logged in -> Onboarding screen
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    final authService = AuthService();

    return StreamBuilder<User?>(
      stream: authService.authStateChanges,
      builder: (context, snapshot) {
        // Show loading indicator while checking auth state
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator(color: Colors.teal)),
          );
        }

        // Check if user is logged in
        if (snapshot.hasData && snapshot.data != null) {
          // User is logged in, go to Home
          return const HomeScreen();
        } else {
          // User is not logged in, go to Onboarding
          return const OnboardingScreen();
        }
      },
    );
  }
}
