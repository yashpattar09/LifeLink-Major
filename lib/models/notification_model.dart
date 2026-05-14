// ============================================================
// lib/models/notification_model.dart
// In-app notification data model
// ============================================================

import 'package:flutter/material.dart';
import '../core/app_colors.dart';

enum NotificationType {
  fall,
  heartRateHigh,
  heartRateLow,
  spo2Low,
  reportReady,
  reminderFired,
  emergency,
  info,
}

class AppNotification {
  final String id;
  final NotificationType type;
  final String title;
  final String body;
  final DateTime time;
  bool isRead;

  AppNotification({
    required this.id,
    required this.type,
    required this.title,
    required this.body,
    required this.time,
    this.isRead = false,
  });

  IconData get icon {
    switch (type) {
      case NotificationType.fall:
        return Icons.warning_amber_rounded;
      case NotificationType.heartRateHigh:
        return Icons.favorite_rounded;
      case NotificationType.heartRateLow:
        return Icons.heart_broken_rounded;
      case NotificationType.spo2Low:
        return Icons.air_rounded;
      case NotificationType.reportReady:
        return Icons.description_rounded;
      case NotificationType.reminderFired:
        return Icons.medication_rounded;
      case NotificationType.emergency:
        return Icons.emergency_rounded;
      case NotificationType.info:
        return Icons.info_outline_rounded;
    }
  }

  Color get color {
    switch (type) {
      case NotificationType.fall:
        return AppColors.alertFall;
      case NotificationType.heartRateHigh:
        return AppColors.alertHighHR;
      case NotificationType.heartRateLow:
        return AppColors.alertLowHR;
      case NotificationType.spo2Low:
        return AppColors.alertLowSpo2;
      case NotificationType.reportReady:
        return AppColors.alertInfo;
      case NotificationType.reminderFired:
        return AppColors.alertReminder;
      case NotificationType.emergency:
        return AppColors.alertFall;
      case NotificationType.info:
        return AppColors.alertInfo;
    }
  }

  Color get bgColor => color.withOpacity(0.10);

  bool get isCritical =>
      type == NotificationType.fall ||
      type == NotificationType.emergency ||
      type == NotificationType.heartRateHigh;

  String get timeAgo {
    final diff = DateTime.now().difference(time);
    if (diff.inSeconds < 60) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    if (diff.inDays == 1) return 'Yesterday';
    return '${diff.inDays}d ago';
  }

  bool get isToday {
    final now = DateTime.now();
    return time.year == now.year &&
        time.month == now.month &&
        time.day == now.day;
  }
}
