// ============================================================
// lib/models/weekly_trend_model.dart
// Data model for weekly health trend entries from Firebase
// ============================================================

class WeeklyTrend {
  final String day; // e.g., "Mon", "Tue"
  final double? avgHeartRate; // Average bpm
  final double? avgSpo2; // Average SpO2 %
  final double? avgStress; // Average stress score
  final double? avgHydration; // Average hydration (L)

  const WeeklyTrend({
    required this.day,
    this.avgHeartRate,
    this.avgSpo2,
    this.avgStress,
    this.avgHydration,
  });

  /// Construct from Firebase snapshot
  factory WeeklyTrend.fromMap(String day, Map<dynamic, dynamic> map) {
    return WeeklyTrend(
      day: day,
      avgHeartRate: _parseDouble(map['avg_heart_rate']),
      avgSpo2: _parseDouble(map['avg_spo2']),
      avgStress: _parseDouble(map['avg_stress']),
      avgHydration: _parseDouble(map['avg_hydration']),
    );
  }

  static double? _parseDouble(dynamic value) {
    if (value == null) return null;
    if (value is double) return value;
    if (value is int) return value.toDouble();
    if (value is String) return double.tryParse(value);
    return null;
  }
}
