// ============================================================
// lib/models/health_data_model.dart
// Data model for all health metrics fetched from Firebase
// ============================================================

class HealthData {
  final double? heartRate; // bpm
  final double? spo2; // %
  final double? stressScore; // /100
  final double? hydration; // liters
  final double? dailyGoal; // % (0–100)
  final String? userName; // Display name
  final bool? fallDetected; // Fall detection flag
  final String? timestamp; // ISO timestamp of last update
  final double? latitude; // GPS latitude
  final double? longitude; // GPS longitude
  final String? locationName; // Optional location name

  const HealthData({
    this.heartRate,
    this.spo2,
    this.stressScore,
    this.hydration,
    this.dailyGoal,
    this.userName,
    this.fallDetected,
    this.timestamp,
    this.latitude,
    this.longitude,
    this.locationName,
  });

  /// Construct from Firebase Realtime Database snapshot
  /// Matches the ESP32 sensorData JSON structure exactly:
  /// {
  ///   "heartRate": int,          ← camelCase from ESP32
  ///   "spo2": int,
  ///   "spo2Valid": bool,
  ///   "timestamp": int (millis),
  ///   "acceleration": { "x", "y", "z", "total" },
  ///   "gps": { "latitude", "longitude", "satellites" }
  /// }
  factory HealthData.fromMap(Map<dynamic, dynamic> map) {
    // GPS is nested under "gps" key in ESP32 payload
    final gps = map['gps'] as Map<dynamic, dynamic>?;
    final acc = map['acceleration'] as Map<dynamic, dynamic>?;

    // Fall detection: ESP32 sends acceleration total, not a bool flag.
    // Treat totalAcc > 2.0 G as a fall (matches ESP32 FALL_THRESHOLD).
    final totalAcc = _parseDouble(acc?['total']);
    final fallDetected = totalAcc != null && totalAcc > 2.0;

    return HealthData(
      heartRate: _parseDouble(map['heartRate']), // ESP32: "heartRate"
      spo2: _parseDouble(map['spo2']), // ESP32: "spo2"
      stressScore: null, // not sent by ESP32
      hydration: null, // not sent by ESP32
      dailyGoal: null, // not sent by ESP32
      userName: map['user_name']?.toString(),
      fallDetected: fallDetected,
      timestamp: map['timestamp']?.toString(),
      latitude: _parseDouble(gps?['latitude']), // ESP32: "gps.latitude"
      longitude: _parseDouble(gps?['longitude']), // ESP32: "gps.longitude"
      locationName: null, // not sent by ESP32
    );
  }

  static double? _parseDouble(dynamic value) {
    if (value == null) return null;
    if (value is double) return value;
    if (value is int) return value.toDouble();
    if (value is String) return double.tryParse(value);
    return null;
  }

  /// Returns whether GPS coordinates are available
  bool get hasGpsLocation => latitude != null && longitude != null;

  /// Returns heart rate status text based on bpm value
  String get heartRateStatus {
    if (heartRate == null) return 'No Data';
    if (heartRate! < 60) return 'Low';
    if (heartRate! <= 100) return 'Normal';
    return 'High';
  }

  /// Returns SpO2 status text based on percentage value
  String get spo2Status {
    if (spo2 == null) return 'No Data';
    if (spo2! >= 95) return 'Good';
    if (spo2! >= 90) return 'Normal';
    return 'Low';
  }

  /// Returns stress score status text based on score
  String get stressStatus {
    if (stressScore == null) return 'No Data';
    if (stressScore! <= 30) return 'Low';
    if (stressScore! <= 60) return 'Moderate';
    return 'High';
  }

  /// Returns hydration status based on liters
  String get hydrationStatus {
    if (hydration == null) return 'No Data';
    if (hydration! >= 2.0) return 'Good';
    if (hydration! >= 1.5) return 'Normal';
    return 'Low';
  }

  /// Returns greeting time of day based on current hour
  static String get timeGreeting {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good Morning,';
    if (hour < 17) return 'Good Afternoon,';
    return 'Good Evening,';
  }

  @override
  String toString() {
    return 'HealthData(hr: $heartRate, spo2: $spo2, stress: $stressScore, hydration: $hydration, goal: $dailyGoal, lat: $latitude, lng: $longitude)';
  }
}
