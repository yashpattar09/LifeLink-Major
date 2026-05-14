// ============================================================
// lib/core/app_colors.dart
// Professional healthcare color palette for LifeLink
// ============================================================

import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  // ── Primary gradient ───────────────────────────────────────
  static const Color primaryStart = Color(0xFF1565C0); // Medical Blue 800
  static const Color primaryEnd   = Color(0xFF0288D1); // Light Blue 700
  static const Color primary      = Color(0xFF1565C0);
  static const Color primaryLight = Color(0xFFE3F2FD); // Blue 50

  // ── Background ─────────────────────────────────────────────
  static const Color background     = Color(0xFFF0F4FF); // Soft blue-white
  static const Color cardBackground = Colors.white;
  static const Color surface        = Color(0xFFF8FAFF);

  // ── Text ──────────────────────────────────────────────────
  static const Color textPrimary   = Color(0xFF0D1B2E); // Near-black navy
  static const Color textSecondary = Color(0xFF546E7A); // Blue-grey
  static const Color textWhite     = Colors.white;
  static const Color textHint      = Color(0xFFB0BEC5);

  // ── Health metric status ────────────────────────────────────
  static const Color statusNormal   = Color(0xFF00897B); // Teal-green
  static const Color statusGood     = Color(0xFF388E3C); // Green
  static const Color statusWarning  = Color(0xFFF57C00); // Amber
  static const Color statusLow      = Color(0xFFE65100); // Deep orange
  static const Color statusHigh     = Color(0xFFC62828); // Deep red
  static const Color statusCritical = Color(0xFFB71C1C); // Dark red

  // ── Card icon gradients ─────────────────────────────────────
  static const Color heartStart      = Color(0xFFE53935);
  static const Color heartEnd        = Color(0xFFFF7043);
  static const Color spo2Start       = Color(0xFF0277BD);
  static const Color spo2End         = Color(0xFF4FC3F7);
  static const Color stressStart     = Color(0xFF7B1FA2);
  static const Color stressEnd       = Color(0xFFCE93D8);
  static const Color hydrationStart  = Color(0xFF00695C);
  static const Color hydrationEnd    = Color(0xFF80CBC4);

  // ── Navigation ─────────────────────────────────────────────
  static const Color navActive   = Color(0xFF1565C0);
  static const Color navInactive = Color(0xFF90A4AE);

  // ── Shadows ────────────────────────────────────────────────
  static const Color shadow      = Color(0x12000000);
  static const Color shadowBlue  = Color(0x1A1565C0);

  // ── Notification / alert colors ────────────────────────────
  static const Color alertFall     = Color(0xFFB71C1C);
  static const Color alertHighHR   = Color(0xFFC62828);
  static const Color alertLowHR    = Color(0xFFE65100);
  static const Color alertLowSpo2  = Color(0xFF0277BD);
  static const Color alertReminder = Color(0xFF6A1B9A);
  static const Color alertInfo     = Color(0xFF1565C0);
  static const Color alertSuccess  = Color(0xFF2E7D32);

  // ── Misc ───────────────────────────────────────────────────
  static const Color divider = Color(0xFFECEFF1);
}
