// ============================================================
// lib/widgets/weekly_trend_item.dart
// Single row in the Weekly Trend list on the Home screen
// ============================================================

import 'package:flutter/material.dart';
import '../core/app_colors.dart';
import '../core/app_text_styles.dart';
import '../models/weekly_trend_model.dart';

class WeeklyTrendItem extends StatelessWidget {
  final WeeklyTrend trend;

  const WeeklyTrendItem({super.key, required this.trend});

  @override
  Widget build(BuildContext context) {
    final heartRate = trend.avgHeartRate?.toStringAsFixed(0) ?? '--';
    final spo2 = trend.avgSpo2?.toStringAsFixed(0) ?? '--';

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: AppColors.cardBackground,
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [
          BoxShadow(
            color: AppColors.shadow,
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          // Icon
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppColors.heartStart, AppColors.heartEnd],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.favorite_border,
              color: Colors.white,
              size: 20,
            ),
          ),

          const SizedBox(width: 14),

          // Text column
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Avg Heart Rate', style: AppTextStyles.trendTitle),
                const SizedBox(height: 2),
                Text(
                  '$heartRate bpm  •  SpO2: $spo2%',
                  style: AppTextStyles.bodyRegular.copyWith(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),

          // Day badge + value
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.primary.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  trend.day,
                  style: AppTextStyles.statusText.copyWith(
                    color: AppColors.primary,
                    fontSize: 11,
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Text('$heartRate bpm', style: AppTextStyles.trendValue),
            ],
          ),
        ],
      ),
    );
  }
}
