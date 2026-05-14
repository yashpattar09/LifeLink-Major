// ============================================================
// lib/providers/history_provider.dart
// Provider for the last 20 sensor readings (heart rate + SpO2)
// ============================================================

import 'dart:async';
import 'package:flutter/foundation.dart';
import '../services/firebase_service.dart';

class HistoryProvider extends ChangeNotifier {
  List<Map<String, dynamic>> _entries = [];
  bool _isLoading = true;
  String? _errorMessage;
  StreamSubscription<List<Map<String, dynamic>>>? _sub;

  List<Map<String, dynamic>> get entries => _entries;
  bool get isLoading => _isLoading;
  bool get hasError => _errorMessage != null;
  String? get errorMessage => _errorMessage;
  bool get hasData => _entries.isNotEmpty;

  HistoryProvider() {
    _start();
  }

  void _start() {
    _isLoading = true;
    _sub = FirebaseService.instance.historyStream.listen(
      (data) {
        _entries = data;
        _isLoading = false;
        _errorMessage = null;
        notifyListeners();
      },
      onError: (Object e) {
        _errorMessage = 'Failed to load history: ${e.toString()}';
        _isLoading = false;
        notifyListeners();
      },
    );
  }

  void refresh() {
    _sub?.cancel();
    _start();
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}
