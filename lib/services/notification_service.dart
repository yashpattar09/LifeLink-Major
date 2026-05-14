// ============================================================
// lib/services/notification_service.dart
// Centralized notification service — system + in-app
// ============================================================

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import '../models/notification_model.dart';

class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  // In-app notification list — UI listens to this
  final ValueNotifier<List<AppNotification>> notifications =
      ValueNotifier([]);

  bool _initialized = false;
  int _nextId = 1;

  // Debounce state for health alerts
  bool _lastFallState = false;
  DateTime? _lastHRAlertTime;
  DateTime? _lastSpo2AlertTime;
  static const Duration _cooldown = Duration(minutes: 5);

  // ── Initialization ────────────────────────────────────────

  Future<void> init() async {
    if (_initialized) return;

    const androidSettings = AndroidInitializationSettings('app_icon');
    const iosSettings = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    await _plugin.initialize(
      settings: const InitializationSettings(
        android: androidSettings,
        iOS: iosSettings,
      ),
    );

    _initialized = true;
  }

  Future<void> requestPermissions() async {
    if (!_initialized) return;
    await _plugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.requestNotificationsPermission();
  }

  // ── Fall Alert ────────────────────────────────────────────

  Future<void> handleFallDetection(bool isDetected) async {
    if (isDetected && !_lastFallState) {
      _lastFallState = true;
      _addToList(AppNotification(
        id: _genId(),
        type: NotificationType.fall,
        title: 'Fall Detected!',
        body:
            'The motion sensor detected a sudden fall. Please check if assistance is needed.',
        time: DateTime.now(),
      ));
      await _show(
        title: 'Fall Detected!',
        body:
            'The motion sensor detected a fall. Please check if assistance is needed immediately.',
        channelId: 'lifelink_critical',
        channelName: 'Critical Health Alerts',
        channelDesc: 'Fall detection and critical vitals',
        importance: Importance.max,
        priority: Priority.max,
      );
    } else if (!isDetected) {
      _lastFallState = false;
    }
  }

  // ── Heart Rate Alert ──────────────────────────────────────

  Future<void> handleHeartRateAlert(double bpm) async {
    final isHigh = bpm > 130;
    final isLow = bpm < 50;
    if (!isHigh && !isLow) {
      if (bpm >= 55 && bpm <= 120) _lastHRAlertTime = null;
      return;
    }

    final now = DateTime.now();
    final canAlert = _lastHRAlertTime == null ||
        now.difference(_lastHRAlertTime!) >= _cooldown;
    if (!canAlert) return;
    _lastHRAlertTime = now;

    final type =
        isHigh ? NotificationType.heartRateHigh : NotificationType.heartRateLow;
    final title = isHigh ? 'High Heart Rate' : 'Low Heart Rate';
    final body = isHigh
        ? 'Heart rate is ${bpm.toStringAsFixed(0)} BPM — above normal. Consider resting and monitor closely.'
        : 'Heart rate is ${bpm.toStringAsFixed(0)} BPM — below normal. Seek medical advice if symptoms arise.';

    _addToList(AppNotification(
      id: _genId(),
      type: type,
      title: title,
      body: body,
      time: now,
    ));
    await _show(
      title: title,
      body: body,
      channelId: 'lifelink_critical',
      channelName: 'Critical Health Alerts',
      channelDesc: 'Fall detection and critical vitals',
      importance: Importance.max,
      priority: Priority.max,
    );
  }

  // ── SpO2 Alert ────────────────────────────────────────────

  Future<void> handleSpo2Alert(double spo2) async {
    if (spo2 >= 92) {
      if (spo2 >= 95) _lastSpo2AlertTime = null;
      return;
    }

    final now = DateTime.now();
    final canAlert = _lastSpo2AlertTime == null ||
        now.difference(_lastSpo2AlertTime!) >= _cooldown;
    if (!canAlert) return;
    _lastSpo2AlertTime = now;

    final body = spo2 <= 88
        ? 'SpO2 is ${spo2.toStringAsFixed(0)}% — critically low. Seek emergency care immediately!'
        : 'SpO2 is ${spo2.toStringAsFixed(0)}% — below safe range. Ensure proper breathing and monitor closely.';

    _addToList(AppNotification(
      id: _genId(),
      type: NotificationType.spo2Low,
      title: 'Low Oxygen Saturation',
      body: body,
      time: now,
    ));
    await _show(
      title: 'Low Oxygen Saturation (SpO2)',
      body: body,
      channelId: 'lifelink_critical',
      channelName: 'Critical Health Alerts',
      channelDesc: 'Fall detection and critical vitals',
      importance: Importance.max,
      priority: Priority.max,
    );
  }

  // ── Report Ready ──────────────────────────────────────────

  Future<void> showReportReady() async {
    const title = 'Health Report Ready';
    const body =
        'Your health report has been analyzed by AI. Tap to view the summary.';

    _addToList(AppNotification(
      id: _genId(),
      type: NotificationType.reportReady,
      title: title,
      body: body,
      time: DateTime.now(),
    ));
    await _show(
      title: title,
      body: body,
      channelId: 'lifelink_info',
      channelName: 'LifeLink Updates',
      channelDesc: 'Reports and general updates',
      importance: Importance.defaultImportance,
      priority: Priority.defaultPriority,
    );
  }

  // ── Reminder ──────────────────────────────────────────────

  Future<void> showReminder({
    required String tabletName,
    required String dosage,
    String? notes,
  }) async {
    final title = 'Time to take $tabletName';
    final body = 'Dosage: $dosage${notes != null && notes.isNotEmpty ? ' | $notes' : ''}';

    _addToList(AppNotification(
      id: _genId(),
      type: NotificationType.reminderFired,
      title: title,
      body: body,
      time: DateTime.now(),
    ));
    await _show(
      title: title,
      body: body,
      channelId: 'lifelink_reminders',
      channelName: 'Medication Reminders',
      channelDesc: 'Your scheduled medication reminders',
      importance: Importance.high,
      priority: Priority.high,
    );
  }

  Future<void> showReminderConfirm(String tabletName, String timeStr) async {
    final title = 'Reminder Set: $tabletName';
    final body = 'You will be notified at $timeStr.';
    await _show(
      title: title,
      body: body,
      channelId: 'lifelink_reminders',
      channelName: 'Medication Reminders',
      channelDesc: 'Your scheduled medication reminders',
      importance: Importance.low,
      priority: Priority.low,
    );
  }

  // ── Background Foreground Service ────────────────────────

  Future<void> startMonitoringService() async {
    if (!_initialized) return;
    try {
      const androidDetails = AndroidNotificationDetails(
        'lifelink_service',
        'Background Health Monitor',
        channelDescription: 'Keeps LifeLink monitoring vitals in the background',
        importance: Importance.low,
        priority: Priority.low,
        ongoing: true,
        autoCancel: false,
        showWhen: false,
        icon: 'app_icon',
        playSound: false,
        enableVibration: false,
      );
      await _plugin
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>()
          ?.startForegroundService(
            id: 9999,
            title: 'LifeLink Health Monitor',
            body: 'Monitoring heart rate · SpO₂ · fall detection',
            notificationDetails: androidDetails,
            startType: AndroidServiceStartType.startNotSticky,
            foregroundServiceTypes: {
              AndroidServiceForegroundType.foregroundServiceTypeDataSync,
            },
          );
    } catch (e) {
      debugPrint('ForegroundService start error: $e');
    }
  }

  Future<void> stopMonitoringService() async {
    if (!_initialized) return;
    try {
      await _plugin
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>()
          ?.stopForegroundService();
    } catch (e) {
      debugPrint('ForegroundService stop error: $e');
    }
  }

  // ── Emergency ─────────────────────────────────────────────

  Future<void> showEmergencyAlert() async {
    _addToList(AppNotification(
      id: _genId(),
      type: NotificationType.emergency,
      title: 'Emergency SOS Sent',
      body:
          'Manual emergency alert was triggered and logged in the system.',
      time: DateTime.now(),
    ));
    await _show(
      title: 'Emergency SOS Sent',
      body: 'Your emergency alert has been recorded in the system.',
      channelId: 'lifelink_critical',
      channelName: 'Critical Health Alerts',
      channelDesc: 'Fall detection and critical vitals',
      importance: Importance.max,
      priority: Priority.max,
    );
  }

  // ── In-app list management ────────────────────────────────

  void markRead(String id) {
    final list = List<AppNotification>.from(notifications.value);
    for (final n in list) {
      if (n.id == id) n.isRead = true;
    }
    notifications.value = list;
  }

  void markAllRead() {
    final list = List<AppNotification>.from(notifications.value);
    for (final n in list) {
      n.isRead = true;
    }
    notifications.value = list;
  }

  void remove(String id) {
    notifications.value =
        notifications.value.where((n) => n.id != id).toList();
  }

  void clearAll() {
    notifications.value = [];
  }

  int get unreadCount =>
      notifications.value.where((n) => !n.isRead).length;

  // ── Private helpers ───────────────────────────────────────

  void _addToList(AppNotification notif) {
    final list = [notif, ...notifications.value];
    // Keep last 50 notifications
    notifications.value = list.length > 50 ? list.sublist(0, 50) : list;
  }

  String _genId() => '${DateTime.now().millisecondsSinceEpoch}_${_nextId++}';

  Future<void> _show({
    required String title,
    required String body,
    required String channelId,
    required String channelName,
    required String channelDesc,
    Importance importance = Importance.high,
    Priority priority = Priority.high,
  }) async {
    if (!_initialized) return;
    try {
      final androidDetails = AndroidNotificationDetails(
        channelId,
        channelName,
        channelDescription: channelDesc,
        importance: importance,
        priority: priority,
        icon: 'app_icon',
        playSound: true,
        enableVibration: true,
      );
      const iosDetails = DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
      );
      await _plugin.show(
        id: _nextId++,
        title: title,
        body: body,
        notificationDetails:
            NotificationDetails(android: androidDetails, iOS: iosDetails),
      );
    } catch (e) {
      debugPrint('NotificationService error: $e');
    }
  }
}
