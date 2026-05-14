// ============================================================
// lib/providers/notification_provider.dart
// Reactive wrapper around NotificationService for UI consumption
// ============================================================

import 'package:flutter/foundation.dart';
import '../models/notification_model.dart';
import '../services/notification_service.dart';

class NotificationProvider extends ChangeNotifier {
  NotificationProvider() {
    NotificationService.instance.notifications.addListener(_onUpdate);
  }

  void _onUpdate() => notifyListeners();

  List<AppNotification> get notifications =>
      NotificationService.instance.notifications.value;

  int get unreadCount =>
      notifications.where((n) => !n.isRead).length;

  bool get hasUnread => unreadCount > 0;

  List<AppNotification> get todayNotifications =>
      notifications.where((n) => n.isToday).toList();

  List<AppNotification> get olderNotifications =>
      notifications.where((n) => !n.isToday).toList();

  void markRead(String id) {
    NotificationService.instance.markRead(id);
  }

  void markAllRead() {
    NotificationService.instance.markAllRead();
  }

  void remove(String id) {
    NotificationService.instance.remove(id);
  }

  void clearAll() {
    NotificationService.instance.clearAll();
  }

  @override
  void dispose() {
    NotificationService.instance.notifications.removeListener(_onUpdate);
    super.dispose();
  }
}
