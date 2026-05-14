// ============================================================
// lib/models/user_profile_model.dart
// Data model for user profile information
// Supports both Realtime DB map and Firestore map
// ============================================================

class UserProfile {
  final String? uid;
  final String? name;
  final String? email;
  final int? age;
  final String? gender;
  final double? height; // cm
  final double? weight; // kg
  final double? bmiStored; // pre-calculated BMI stored in DB
  final String? bloodGroup;
  final String? emergencyContact;

  const UserProfile({
    this.uid,
    this.name,
    this.email,
    this.age,
    this.gender,
    this.height,
    this.weight,
    this.bmiStored,
    this.bloodGroup,
    this.emergencyContact,
  });

  /// Construct from Firebase Realtime Database map
  factory UserProfile.fromMap(Map<dynamic, dynamic> map) {
    return UserProfile(
      uid: map['uid']?.toString(),
      name: map['name']?.toString(),
      email: map['email']?.toString(),
      age: _parseInt(map['age']),
      gender: map['gender']?.toString(),
      height: _parseDouble(map['height']),
      weight: _parseDouble(map['weight']),
      bmiStored: _parseDouble(map['bmi']),
      bloodGroup: map['blood_group']?.toString(),
      emergencyContact: map['emergency_contact']?.toString(),
    );
  }

  /// Construct from Firestore document map (String keys)
  factory UserProfile.fromFirestoreMap(Map<String, dynamic> map, String uid) {
    return UserProfile(
      uid: uid,
      name: map['name']?.toString(),
      email: map['email']?.toString(),
      age: _parseInt(map['age']),
      gender: map['gender']?.toString(),
      height: _parseDouble(map['height']),
      weight: _parseDouble(map['weight']),
      bmiStored: _parseDouble(map['bmi']),
      bloodGroup: map['blood_group']?.toString(),
      emergencyContact: map['emergency_contact']?.toString(),
    );
  }

  static double? _parseDouble(dynamic value) {
    if (value == null) return null;
    if (value is double) return value;
    if (value is int) return value.toDouble();
    if (value is String) return double.tryParse(value);
    return null;
  }

  static int? _parseInt(dynamic value) {
    if (value == null) return null;
    if (value is int) return value;
    if (value is double) return value.toInt();
    if (value is String) return int.tryParse(value);
    return null;
  }

  /// Calculates BMI if height and weight are available.
  /// Returns stored BMI if computed values are unavailable.
  double? get bmi {
    if (height != null && weight != null && height! > 0) {
      final heightM = height! / 100;
      return weight! / (heightM * heightM);
    }
    return bmiStored;
  }

  String get bmiCategory {
    final b = bmi;
    if (b == null) return 'N/A';
    if (b < 18.5) return 'Underweight';
    if (b < 25.0) return 'Normal';
    if (b < 30.0) return 'Overweight';
    return 'Obese';
  }

  /// Returns true if any meaningful profile field is available
  bool get hasData =>
      name != null ||
      age != null ||
      gender != null ||
      height != null ||
      weight != null ||
      bloodGroup != null ||
      emergencyContact != null;
}
