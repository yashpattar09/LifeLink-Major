// ============================================================
// lib/providers/health_provider.dart
// Provider managing real-time health data + triggering alerts
// ============================================================

import 'dart:async';
import 'package:flutter/foundation.dart';
import '../models/health_data_model.dart';
import '../services/firebase_service.dart';
import '../services/notification_service.dart';

class HealthProvider extends ChangeNotifier {
  // ─── State ──────────────────────────────────────────────────────

  HealthData? _healthData;
  bool _isLoading = true;
  String? _errorMessage;
  StreamSubscription<HealthData?>? _subscription;

  // ─── Getters ────────────────────────────────────────────────────

  HealthData? get healthData => _healthData;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  bool get hasError => _errorMessage != null;

  // ─── Constructor ────────────────────────────────────────────────

  HealthProvider() {
    _startListening();
  }

  // ─── Methods ────────────────────────────────────────────────────

  void _startListening() {
    _isLoading = true;
    _subscription = FirebaseService.instance.healthDataStream.listen(
      (data) {
        _healthData = data;
        _isLoading = false;
        _errorMessage = null;
        if (data != null) _triggerAlerts(data);
        notifyListeners();
      },
      onError: (Object error) {
        _errorMessage = 'Failed to load health data: ${error.toString()}';
        _isLoading = false;
        notifyListeners();
      },
    );
  }

  void _triggerAlerts(HealthData data) {
    final svc = NotificationService.instance;

    // Fall detection
    svc.handleFallDetection(data.fallDetected == true);

    // Heart rate alert
    if (data.heartRate != null) {
      svc.handleHeartRateAlert(data.heartRate!);
    }

    // SpO2 alert
    if (data.spo2 != null) {
      svc.handleSpo2Alert(data.spo2!);
    }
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
