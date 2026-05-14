// ============================================================
// lib/providers/weekly_trend_provider.dart
// Provider managing weekly chart data state
// ============================================================

import 'dart:async';
import 'package:flutter/foundation.dart';
import '../models/weekly_trend_model.dart';
import '../services/firebase_service.dart';

class WeeklyTrendProvider extends ChangeNotifier {
  // ─── State ──────────────────────────────────────────────────────

  List<WeeklyTrend> _trends = [];
  bool _isLoading = true;
  String? _errorMessage;
  StreamSubscription<List<WeeklyTrend>>? _subscription;

  // ─── Getters ────────────────────────────────────────────────────

  List<WeeklyTrend> get trends => _trends;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  bool get hasError => _errorMessage != null;
  bool get hasData => _trends.isNotEmpty;

  // ─── Constructor ────────────────────────────────────────────────

  WeeklyTrendProvider() {
    _startListening();
  }

  // ─── Methods ────────────────────────────────────────────────────

  void _startListening() {
    _isLoading = true;
    _subscription = FirebaseService.instance.weeklyTrendsStream.listen(
      (trends) {
        _trends = trends;
        _isLoading = false;
        _errorMessage = null;
        notifyListeners();
      },
      onError: (Object error) {
        _errorMessage = 'Failed to load trend data: ${error.toString()}';
        _isLoading = false;
        notifyListeners();
      },
    );
  }

  void refresh() {
    _subscription?.cancel();
    _startListening();
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
