// ============================================================
// lib/services/firebase_service.dart
// Firebase service — Realtime DB (health data) + Firestore (user profiles)
// ============================================================
//
// Firebase Realtime Database Structure:
//
// /health_data
//   /heart_rate      : number  (bpm)
//   /spo2            : number  (%)
//   /stress_score    : number  (/100)
//   /hydration       : number  (liters)
//   /daily_goal      : number  (% 0-100)
//   /user_name       : string
//   /fall_detected   : boolean
//   /timestamp       : string  (ISO 8601)
//   /latitude        : number  (GPS latitude)
//   /longitude       : number  (GPS longitude)
//   /location_name   : string  (optional place name)
//
// /weekly_trends
//   /Mon
//     /avg_heart_rate  : number
//     /avg_spo2        : number
//     /avg_stress      : number
//     /avg_hydration   : number
//   /Tue ... /Sun
//
// Firestore Structure:
//
// /users/{uid}/
//   name            : string
//   email           : string
//   age             : number
//   gender          : string
//   height          : number  (cm)
//   weight          : number  (kg)
//   blood_group     : string
//   emergency_contact : string
//   created_at      : string  (ISO 8601)
//
// ============================================================

import 'package:firebase_database/firebase_database.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/health_data_model.dart';
import '../models/weekly_trend_model.dart';
import '../models/user_profile_model.dart';

class FirebaseService {
  FirebaseService._();

  static final FirebaseService instance = FirebaseService._();

  final FirebaseDatabase _db = FirebaseDatabase.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // ─── Reference helpers ─────────────────────────────────────────

  DatabaseReference get _healthRef => _db.ref('sensorData');
  DatabaseReference get _weeklyRef => _db.ref('weekly_trends');

  CollectionReference<Map<String, dynamic>> get _usersRef =>
      _firestore.collection('users');

  // ─── Health Data stream (real-time listener) ────────────────────

  /// Returns a stream of [HealthData] that always reflects the latest
  /// record written by the ESP32.
  ///
  /// Why limitToLast(1)?
  /// The ESP32 uses HTTP POST → Firebase creates auto-generated push keys
  /// e.g. /sensorData/-Nabc123/{heartRate:75, spo2:98, ...}
  /// We always want the most-recently pushed child.
  Stream<HealthData?> get healthDataStream {
    return _healthRef.orderByKey().limitToLast(1).onValue.map((event) {
      final raw = event.snapshot.value;
      if (raw == null) return null;

      // raw is Map<pushKey → dataMap>
      // e.g. { "-Nabc123": { "heartRate": 75, "spo2": 98, ... } }
      if (raw is Map) {
        // Get the single latest child value
        final latestEntry = raw.values.last;
        if (latestEntry is Map) {
          return HealthData.fromMap(latestEntry);
        }
      }
      return null;
    });
  }

  // ─── History stream: last 20 sensor readings ───────────────────

  /// Returns a real-time stream of the last 20 [sensorData] entries.
  /// Each entry is a map with keys: heartRate, spo2, timestamp (epoch ms).
  Stream<List<Map<String, dynamic>>> get historyStream {
    return _healthRef.orderByKey().limitToLast(20).onValue.map((event) {
      final raw = event.snapshot.value;
      if (raw == null || raw is! Map) return [];

      final entries = <Map<String, dynamic>>[];
      for (final entry in raw.entries) {
        final data = entry.value;
        if (data is! Map) continue;
        final hr = _toDouble(data['heartRate']);
        final sp = _toDouble(data['spo2']);
        // timestamp from ESP32 is millis epoch or an ISO string
        int ts = 0;
        final rawTs = data['timestamp'];
        if (rawTs is int) {
          ts = rawTs;
        } else if (rawTs is String) {
          ts = int.tryParse(rawTs) ?? 0;
        }
        entries.add({'heartRate': hr, 'spo2': sp, 'timestamp': ts});
      }

      // Sort ascending by key order (Firebase push keys are time-ordered)
      // entries already come back in key order from limitToLast
      return entries;
    });
  }

  static double? _toDouble(dynamic v) {
    if (v == null) return null;
    if (v is double) return v;
    if (v is int) return v.toDouble();
    if (v is String) return double.tryParse(v);
    return null;
  }

  // ─── Weekly Trends stream ───────────────────────────────────────

  /// Returns a stream of list of [WeeklyTrend] for the weekly trend chart.
  Stream<List<WeeklyTrend>> get weeklyTrendsStream {
    return _weeklyRef.onValue.map((event) {
      final data = event.snapshot.value;
      if (data == null) return [];

      final map = data as Map<dynamic, dynamic>;
      final List<WeeklyTrend> trends = [];

      // Maintain order: Mon → Sun
      const dayOrder = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
      for (final day in dayOrder) {
        if (map.containsKey(day) && map[day] != null) {
          trends.add(
            WeeklyTrend.fromMap(day, map[day] as Map<dynamic, dynamic>),
          );
        }
      }
      return trends;
    });
  }

  // ─── Firestore: User Profile by UID ────────────────────────────

  /// Returns a real-time stream of [UserProfile] from Firestore for the given UID.
  Stream<UserProfile?> userProfileStreamByUid(String uid) {
    if (uid.isEmpty) return Stream.value(null);
    return _usersRef.doc(uid).snapshots().map((snap) {
      if (!snap.exists || snap.data() == null) return null;
      return UserProfile.fromFirestoreMap(snap.data()!, uid);
    });
  }

  /// Fetches the user profile once from Firestore for the given UID.
  Future<UserProfile?> getUserProfileOnce(String uid) async {
    if (uid.isEmpty) return null;
    final snap = await _usersRef.doc(uid).get();
    if (!snap.exists || snap.data() == null) return null;
    return UserProfile.fromFirestoreMap(snap.data()!, uid);
  }

  // ─── Save User Profile to Firestore ────────────────────────────

  /// Saves user profile data to Firestore under /users/{uid}/ after signup.
  /// Also calculates and stores BMI automatically.
  Future<void> saveUserProfileToFirestore({
    required String uid,
    required String name,
    required String email,
    int age = 0,
    String gender = '',
    double height = 0,
    double weight = 0,
    String bloodGroup = '',
    String emergencyContact = '',
  }) async {
    if (uid.isEmpty) return;

    // Auto-calculate BMI if height and weight are valid
    double? bmi;
    if (height > 0 && weight > 0) {
      final heightM = height / 100;
      bmi = weight / (heightM * heightM);
    }

    final data = <String, dynamic>{
      'name': name,
      'email': email,
      'age': age,
      'gender': gender,
      'height': height,
      'weight': weight,
      'bmi': bmi,
      'blood_group': bloodGroup,
      'emergency_contact': emergencyContact,
      'created_at': DateTime.now().toIso8601String(),
    };

    await _usersRef.doc(uid).set(data, SetOptions(merge: true));
  }

  // ─── Legacy: Save User Profile to Realtime DB ──────────────────

  /// Saves user profile data to Firebase Realtime Database after signup.
  Future<void> saveUserProfile({
    required String uid,
    required String name,
    required String email,
    int age = 0,
    String gender = '',
    double height = 0,
    double weight = 0,
    String bloodGroup = '',
    String emergencyContact = '',
  }) async {
    // Save to Firestore (primary store, per-user isolation)
    await saveUserProfileToFirestore(
      uid: uid,
      name: name,
      email: email,
      age: age,
      gender: gender,
      height: height,
      weight: weight,
      bloodGroup: bloodGroup,
      emergencyContact: emergencyContact,
    );
  }

  // ─── Fall Detection stream ──────────────────────────────────────

  /// Returns a stream of the fall_detected boolean flag.
  Stream<bool> get fallDetectionStream {
    return _healthRef.child('fall_detected').onValue.map((event) {
      return event.snapshot.value as bool? ?? false;
    });
  }

  // ─── Emergency trigger ─────────────────────────────────────────

  /// Writes an emergency alert to Firebase with current timestamp.
  Future<void> triggerEmergencyAlert({required String message}) async {
    await _db.ref('emergency_alerts').push().set({
      'message': message,
      'timestamp': DateTime.now().toIso8601String(),
      'acknowledged': false,
    });
  }

  /// Acknowledges a fall detected alert in Firebase
  Future<void> acknowledgeFallAlert() async {
    await _healthRef.update({'fall_detected': false});
  }
}
