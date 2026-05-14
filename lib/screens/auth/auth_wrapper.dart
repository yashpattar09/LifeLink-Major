// ============================================================
// lib/screens/auth/auth_wrapper.dart
// The routing brain of the app — decides which screen to show
// based on Firebase Auth state.
//
// Flow:
//   AuthStatus.unknown       → Splash / loading indicator
//   AuthStatus.authenticated → MainShell (home dashboard)
//   AuthStatus.unauthenticated → LandingScreen
//
// When the user is already signed in (token cached by Firebase),
// authStateChanges emits the User object immediately on hot start,
// so the LandingScreen is NEVER shown again until they log out.
// ============================================================

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../core/app_colors.dart';
import '../landing/landing_screen.dart';
import '../main_shell.dart';

class AuthWrapper extends StatelessWidget {
  const AuthWrapper({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    switch (auth.status) {
      // ── Firebase is still resolving the cached session ──────
      case AuthStatus.unknown:
        return const _SplashLoading();

      // ── User is signed in — go straight to the dashboard ────
      case AuthStatus.authenticated:
        return const MainShell();

      // ── Not signed in — show the landing/onboarding screen ──
      case AuthStatus.unauthenticated:
        return const LandingScreen();
    }
  }
}

// ── Minimal splash while Firebase resolves auth state ───────────

class _SplashLoading extends StatelessWidget {
  const _SplashLoading();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [AppColors.primaryStart, AppColors.primaryEnd],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Logo
              Container(
                width: 90,
                height: 90,
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.15),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.favorite_rounded,
                  color: Colors.white,
                  size: 44,
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                'LifeLink',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1,
                ),
              ),
              const SizedBox(height: 36),
              const SizedBox(
                width: 28,
                height: 28,
                child: CircularProgressIndicator(
                  color: Colors.white,
                  strokeWidth: 2.5,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
