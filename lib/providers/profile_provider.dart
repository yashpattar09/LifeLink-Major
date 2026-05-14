// ============================================================
// lib/providers/profile_provider.dart
// Provider managing user profile state — reads from Firestore by UID
// ============================================================

import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import '../models/user_profile_model.dart';
import '../services/firebase_service.dart';

class ProfileProvider extends ChangeNotifier {
  // ─── State ──────────────────────────────────────────────────────

  UserProfile? _profile;
  bool _isLoading = true;
  String? _errorMessage;
  StreamSubscription<UserProfile?>? _subscription;
  StreamSubscription<User?>? _authSubscription;

  // ─── Getters ────────────────────────────────────────────────────

  UserProfile? get profile => _profile;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  bool get hasError => _errorMessage != null;

  // ─── Constructor ────────────────────────────────────────────────

  ProfileProvider() {
    // Listen to Firebase Auth so profile reloads on login/logout
    _authSubscription = FirebaseAuth.instance.authStateChanges().listen(
      (user) {
        _subscription?.cancel();
        if (user != null) {
          _startListening(user.uid);
        } else {
          _profile = null;
          _isLoading = false;
          _errorMessage = null;
          notifyListeners();
        }
      },
    );
  }

  // ─── Methods ────────────────────────────────────────────────────

  void _startListening(String uid) {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    _subscription = FirebaseService.instance.userProfileStreamByUid(uid).listen(
      (profile) {
        _profile = profile;
        _isLoading = false;
        _errorMessage = null;
        notifyListeners();
      },
      onError: (Object error) {
        _errorMessage = 'Failed to load profile: ${error.toString()}';
        _isLoading = false;
        notifyListeners();
      },
    );
  }

  void refresh() {
    _subscription?.cancel();
    final uid = FirebaseAuth.instance.currentUser?.uid ?? '';
    if (uid.isNotEmpty) {
      _startListening(uid);
    }
  }

  @override
  void dispose() {
    _subscription?.cancel();
    _authSubscription?.cancel();
    super.dispose();
  }
}
