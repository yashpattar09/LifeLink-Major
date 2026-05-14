// ============================================================
// lib/providers/auth_provider.dart
// Manages Firebase Auth state for the entire app.
// ============================================================

import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import '../services/auth_service.dart';
import '../services/firebase_service.dart';

enum AuthStatus { unknown, authenticated, unauthenticated }

class AuthProvider extends ChangeNotifier {
  // ─── State ──────────────────────────────────────────────────────

  User? _user;
  AuthStatus _status = AuthStatus.unknown;
  String? _errorMessage;
  bool _isLoading = false;
  StreamSubscription<User?>? _authSubscription;

  // ─── Getters ────────────────────────────────────────────────────

  User? get user => _user;
  AuthStatus get status => _status;
  String? get errorMessage => _errorMessage;
  bool get isLoading => _isLoading;
  bool get isAuthenticated => _status == AuthStatus.authenticated;
  String get displayName => _user?.displayName ?? _user?.email ?? 'User';

  // ─── Constructor ────────────────────────────────────────────────

  AuthProvider() {
    // Listen to Firebase auth state changes automatically.
    // This handles persistent login: if Firebase already has a cached
    // session, it emits the user immediately on app start.
    _authSubscription = AuthService.instance.authStateChanges.listen(
      (user) {
        _user = user;
        _status = user != null
            ? AuthStatus.authenticated
            : AuthStatus.unauthenticated;
        notifyListeners();
      },
    );
  }

  // ─── Sign Up ────────────────────────────────────────────────────

  Future<bool> signUp({
    required String email,
    required String password,
    required String displayName,
    int age = 0,
    String gender = '',
    double height = 0,
    double weight = 0,
    String bloodGroup = '',
    String emergencyContact = '',
  }) async {
    _setLoading(true);
    _clearError();
    try {
      final credential = await AuthService.instance.signUp(
        email: email,
        password: password,
        displayName: displayName,
      );
      // Save profile data to Firestore under /users/{uid}/
      await FirebaseService.instance.saveUserProfile(
        uid: credential.user?.uid ?? '',
        name: displayName,
        email: email,
        age: age,
        gender: gender,
        height: height,
        weight: weight,
        bloodGroup: bloodGroup,
        emergencyContact: emergencyContact,
      );
      _setLoading(false);
      return true;
    } on FirebaseAuthException catch (e) {
      _errorMessage = AuthService.friendlyError(e);
      _setLoading(false);
      return false;
    } catch (e) {
      _errorMessage = 'Unexpected error. Please try again.';
      _setLoading(false);
      return false;
    }
  }

  // ─── Sign In ────────────────────────────────────────────────────

  Future<bool> signIn({
    required String email,
    required String password,
  }) async {
    _setLoading(true);
    _clearError();
    try {
      await AuthService.instance.signIn(email: email, password: password);
      _setLoading(false);
      return true;
    } on FirebaseAuthException catch (e) {
      _errorMessage = AuthService.friendlyError(e);
      _setLoading(false);
      return false;
    } catch (e) {
      _errorMessage = 'Unexpected error. Please try again.';
      _setLoading(false);
      return false;
    }
  }

  // ─── Sign Out ───────────────────────────────────────────────────

  Future<void> signOut() async {
    await AuthService.instance.signOut();
    // _status and _user are updated automatically by the stream above
  }

  // ─── Password Reset ─────────────────────────────────────────────

  Future<bool> sendPasswordReset(String email) async {
    _setLoading(true);
    _clearError();
    try {
      await AuthService.instance.sendPasswordResetEmail(email);
      _setLoading(false);
      return true;
    } on FirebaseAuthException catch (e) {
      _errorMessage = AuthService.friendlyError(e);
      _setLoading(false);
      return false;
    }
  }

  // ─── Helpers ────────────────────────────────────────────────────

  void clearError() => _clearError();

  void _setLoading(bool val) {
    _isLoading = val;
    notifyListeners();
  }

  void _clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _authSubscription?.cancel();
    super.dispose();
  }
}
