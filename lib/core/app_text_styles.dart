// ============================================================
// lib/core/app_text_styles.dart
// Centralized text styles for LifeLink
// ============================================================

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'app_colors.dart';

class AppTextStyles {
  AppTextStyles._();

  static TextStyle get greeting => GoogleFonts.inter(
        fontSize: 13,
        color: AppColors.textWhite.withOpacity(0.88),
        fontWeight: FontWeight.w400,
        letterSpacing: 0.3,
      );

  static TextStyle get greetingName => GoogleFonts.inter(
        fontSize: 24,
        color: AppColors.textWhite,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.3,
      );

  static TextStyle get cardTitle => GoogleFonts.inter(
        fontSize: 12,
        color: AppColors.textSecondary,
        fontWeight: FontWeight.w500,
        letterSpacing: 0.2,
      );

  static TextStyle get cardValue => GoogleFonts.inter(
        fontSize: 30,
        color: AppColors.textPrimary,
        fontWeight: FontWeight.w700,
        letterSpacing: -1,
      );

  static TextStyle get cardUnit => GoogleFonts.inter(
        fontSize: 13,
        color: AppColors.textSecondary,
        fontWeight: FontWeight.w400,
      );

  static TextStyle get statusText => GoogleFonts.inter(
        fontSize: 12,
        fontWeight: FontWeight.w600,
      );

  static TextStyle get sectionTitle => GoogleFonts.inter(
        fontSize: 18,
        color: AppColors.textPrimary,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.3,
      );

  static TextStyle get sectionLink => GoogleFonts.inter(
        fontSize: 13,
        color: AppColors.primary,
        fontWeight: FontWeight.w600,
      );

  static TextStyle get bodyRegular => GoogleFonts.inter(
        fontSize: 14,
        color: AppColors.textPrimary,
        fontWeight: FontWeight.w400,
        height: 1.5,
      );

  static TextStyle get trendTitle => GoogleFonts.inter(
        fontSize: 14,
        color: AppColors.textPrimary,
        fontWeight: FontWeight.w600,
      );

  static TextStyle get trendValue => GoogleFonts.inter(
        fontSize: 20,
        color: AppColors.textPrimary,
        fontWeight: FontWeight.w700,
      );

  static TextStyle get progressLabel => GoogleFonts.inter(
        fontSize: 14,
        color: AppColors.textWhite,
        fontWeight: FontWeight.w600,
      );

  static TextStyle get progressPercent => GoogleFonts.inter(
        fontSize: 16,
        color: AppColors.textWhite,
        fontWeight: FontWeight.w700,
      );

  static TextStyle get errorText => GoogleFonts.inter(
        fontSize: 14,
        color: AppColors.statusHigh,
        fontWeight: FontWeight.w400,
      );
}
