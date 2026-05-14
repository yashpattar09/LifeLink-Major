// ============================================================
// lib/screens/analytics/analytics_screen.dart
// Analytics screen — last 20 readings for Heart Rate & SpO2
// ============================================================

import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:provider/provider.dart';
import '../../core/app_colors.dart';
import '../../core/app_text_styles.dart';
import '../../providers/history_provider.dart';
import '../../widgets/loading_widget.dart';
import '../../widgets/error_widget_custom.dart';

class AnalyticsScreen extends StatefulWidget {
  const AnalyticsScreen({super.key});

  @override
  State<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends State<AnalyticsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            _buildAppBar(),
            _buildTabBar(),
            Expanded(
              child: Consumer<HistoryProvider>(
                builder: (context, provider, _) {
                  if (provider.isLoading) {
                    return const LoadingWidget(
                      message: 'Loading analytics data...',
                    );
                  }
                  if (provider.hasError) {
                    return ErrorWidgetCustom(
                      message: provider.errorMessage!,
                      onRetry: provider.refresh,
                    );
                  }
                  if (!provider.hasData) {
                    return Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.bar_chart_rounded,
                            size: 56,
                            color: AppColors.textSecondary.withValues(alpha: 0.4),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'No analytics data available.',
                            style: AppTextStyles.bodyRegular.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Waiting for sensor readings from Firebase.',
                            style: AppTextStyles.bodyRegular.copyWith(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    );
                  }

                  final entries = provider.entries;

                  return TabBarView(
                    controller: _tabController,
                    children: [
                      _buildHeartRateTab(entries),
                      _buildSpo2Tab(entries),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── AppBar ─────────────────────────────────────────────────────

  Widget _buildAppBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
      child: Row(
        children: [
          Text(
            'Analytics',
            style: AppTextStyles.greetingName.copyWith(
              color: AppColors.textPrimary,
            ),
          ),
          const Spacer(),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              'Last 20 Readings',
              style: AppTextStyles.statusText.copyWith(
                color: AppColors.primary,
                fontSize: 12,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ─── Tab bar (only Heart Rate + SpO2) ───────────────────────────

  Widget _buildTabBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
      child: Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          boxShadow: const [BoxShadow(color: AppColors.shadow, blurRadius: 8)],
        ),
        child: TabBar(
          controller: _tabController,
          labelColor: Colors.white,
          unselectedLabelColor: AppColors.textSecondary,
          labelStyle: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
          unselectedLabelStyle: const TextStyle(fontSize: 13),
          indicatorSize: TabBarIndicatorSize.tab,
          indicator: BoxDecoration(
            gradient: const LinearGradient(
              colors: [AppColors.primaryStart, AppColors.primaryEnd],
            ),
            borderRadius: BorderRadius.circular(10),
          ),
          tabs: const [
            Tab(text: 'Heart Rate'),
            Tab(text: 'SpO2'),
          ],
        ),
      ),
    );
  }

  // ─── Heart Rate tab ──────────────────────────────────────────────

  Widget _buildHeartRateTab(List<Map<String, dynamic>> entries) {
    final spots = <FlSpot>[];
    for (int i = 0; i < entries.length; i++) {
      final val = entries[i]['heartRate'] as double?;
      if (val != null && val > 0) {
        spots.add(FlSpot(i.toDouble(), val));
      }
    }

    return _buildChartPage(
      title: 'Heart Rate',
      subtitle: 'Last ${entries.length} readings',
      unit: 'bpm',
      icon: Icons.favorite_rounded,
      iconGradient: const [AppColors.heartStart, AppColors.heartEnd],
      lineColor: const Color(0xFFFF6B6B),
      gradientTop: const Color(0xFFFF6B6B),
      gradientBottom: const Color(0xFFFFE8E8),
      spots: spots,
      minY: 40,
      maxY: 160,
      normalMin: 60,
      normalMax: 100,
      normalLabel: 'Normal: 60–100 bpm',
    );
  }

  // ─── SpO2 tab ───────────────────────────────────────────────────

  Widget _buildSpo2Tab(List<Map<String, dynamic>> entries) {
    final spots = <FlSpot>[];
    for (int i = 0; i < entries.length; i++) {
      final val = entries[i]['spo2'] as double?;
      if (val != null && val > 0) {
        spots.add(FlSpot(i.toDouble(), val));
      }
    }

    return _buildChartPage(
      title: 'SpO2',
      subtitle: 'Last ${entries.length} readings',
      unit: '%',
      icon: Icons.air_rounded,
      iconGradient: const [AppColors.spo2Start, AppColors.spo2End],
      lineColor: AppColors.spo2Start,
      gradientTop: AppColors.spo2Start,
      gradientBottom: AppColors.spo2End,
      spots: spots,
      minY: 85,
      maxY: 102,
      normalMin: 95,
      normalMax: 100,
      normalLabel: 'Normal: ≥ 95%',
    );
  }

  // ─── Generic chart page ──────────────────────────────────────────

  Widget _buildChartPage({
    required String title,
    required String subtitle,
    required String unit,
    required IconData icon,
    required List<Color> iconGradient,
    required Color lineColor,
    required Color gradientTop,
    required Color gradientBottom,
    required List<FlSpot> spots,
    required double minY,
    required double maxY,
    required double normalMin,
    required double normalMax,
    required String normalLabel,
  }) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Section header ──────────────────────────────────
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  gradient: LinearGradient(colors: iconGradient),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: Colors.white, size: 20),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: AppTextStyles.sectionTitle),
                  Text(
                    subtitle,
                    style: AppTextStyles.bodyRegular.copyWith(
                      fontSize: 11,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ],
          ),

          const SizedBox(height: 16),

          // ── Chart card ──────────────────────────────────────
          Container(
            height: 300,
            padding: const EdgeInsets.fromLTRB(8, 20, 20, 8),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              boxShadow: const [
                BoxShadow(
                    color: AppColors.shadow,
                    blurRadius: 14,
                    offset: Offset(0, 4)),
              ],
            ),
            child: spots.isEmpty
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.signal_cellular_nodata_rounded,
                          size: 40,
                          color: AppColors.textSecondary.withValues(alpha: 0.4),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'No $title data available yet.',
                          style: AppTextStyles.bodyRegular.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  )
                : LineChart(
                    LineChartData(
                      minY: minY,
                      maxY: maxY,
                      clipData: const FlClipData.all(),

                      // Horizontal grid lines only
                      gridData: FlGridData(
                        show: true,
                        drawVerticalLine: false,
                        horizontalInterval: (maxY - minY) / 5,
                        getDrawingHorizontalLine: (value) => FlLine(
                          color: Colors.grey.withValues(alpha: 0.12),
                          strokeWidth: 1,
                        ),
                      ),

                      // Normal band as a range annotation
                      rangeAnnotations: RangeAnnotations(
                        horizontalRangeAnnotations: [
                          HorizontalRangeAnnotation(
                            y1: normalMin,
                            y2: normalMax,
                            color: lineColor.withValues(alpha: 0.06),
                          ),
                        ],
                      ),

                      titlesData: FlTitlesData(
                        leftTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            reservedSize: 44,
                            interval: (maxY - minY) / 5,
                            getTitlesWidget: (value, meta) => Text(
                              value.toStringAsFixed(0),
                              style: const TextStyle(
                                fontSize: 10,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ),
                        ),
                        bottomTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            reservedSize: 28,
                            interval: spots.length > 10 ? 4 : 2,
                            getTitlesWidget: (value, meta) {
                              final idx = value.toInt();
                              if (idx < 0 || idx >= spots.length) {
                                return const SizedBox.shrink();
                              }
                              return Padding(
                                padding: const EdgeInsets.only(top: 6),
                                child: Text(
                                  '${idx + 1}',
                                  style: const TextStyle(
                                    fontSize: 9,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                        topTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ),
                        rightTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ),
                      ),

                      borderData: FlBorderData(show: false),

                      lineTouchData: LineTouchData(
                        touchTooltipData: LineTouchTooltipData(
                          getTooltipColor: (_) => Colors.white,
                          tooltipBorder: BorderSide(
                            color: lineColor.withValues(alpha: 0.3),
                          ),
                          tooltipRoundedRadius: 10,
                          getTooltipItems: (spots) => spots
                              .map(
                                (s) => LineTooltipItem(
                                  '${s.y.toStringAsFixed(1)} $unit',
                                  TextStyle(
                                    color: lineColor,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12,
                                  ),
                                ),
                              )
                              .toList(),
                        ),
                      ),

                      lineBarsData: [
                        LineChartBarData(
                          spots: spots,
                          isCurved: true,
                          curveSmoothness: 0.3,
                          gradient: LinearGradient(
                            colors: [
                              lineColor.withOpacity(0.7),
                              lineColor,
                            ],
                          ),
                          barWidth: 2.5,
                          isStrokeCapRound: true,
                          dotData: FlDotData(
                            show: true,
                            getDotPainter: (spot, percent, barData, index) =>
                                FlDotCirclePainter(
                              radius: spots.length > 15 ? 3 : 4.5,
                              color: Colors.white,
                              strokeWidth: 2,
                              strokeColor: lineColor,
                            ),
                          ),
                          belowBarData: BarAreaData(
                            show: true,
                            gradient: LinearGradient(
                              colors: [
                                gradientTop.withOpacity(0.22),
                                gradientBottom.withOpacity(0.0),
                              ],
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
          ),

          const SizedBox(height: 10),

          // Normal range tag
          Row(
            children: [
              Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  color: lineColor.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(3),
                  border: Border.all(color: lineColor.withValues(alpha: 0.4)),
                ),
              ),
              const SizedBox(width: 6),
              Text(
                normalLabel,
                style: const TextStyle(
                  fontSize: 11,
                  color: AppColors.textSecondary,
                  fontStyle: FontStyle.italic,
                ),
              ),
              const Spacer(),
              Text(
                'X-axis = reading number',
                style: TextStyle(
                  fontSize: 10,
                  color: AppColors.textSecondary.withValues(alpha: 0.6),
                ),
              ),
            ],
          ),

          const SizedBox(height: 20),

          // ── Min / Avg / Max summary cards ───────────────────
          if (spots.isNotEmpty) _buildSummaryRow(spots, unit, lineColor),
        ],
      ),
    );
  }

  // ─── Summary row ─────────────────────────────────────────────────

  Widget _buildSummaryRow(List<FlSpot> spots, String unit, Color accentColor) {
    final values = spots.map((s) => s.y).toList();
    final avg = values.reduce((a, b) => a + b) / values.length;
    final min = values.reduce((a, b) => a < b ? a : b);
    final max = values.reduce((a, b) => a > b ? a : b);
    final latest = values.last;

    return Row(
      children: [
        _statCard('Latest', '${latest.toStringAsFixed(1)}\n$unit',
            Icons.timeline_rounded, accentColor),
        const SizedBox(width: 8),
        _statCard('Average', '${avg.toStringAsFixed(1)}\n$unit',
            Icons.equalizer_rounded, accentColor),
        const SizedBox(width: 8),
        _statCard('Min', '${min.toStringAsFixed(1)}\n$unit',
            Icons.arrow_downward_rounded, accentColor),
        const SizedBox(width: 8),
        _statCard('Max', '${max.toStringAsFixed(1)}\n$unit',
            Icons.arrow_upward_rounded, accentColor),
      ],
    );
  }

  Widget _statCard(
      String label, String value, IconData icon, Color accentColor) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          boxShadow: const [
            BoxShadow(
                color: AppColors.shadow, blurRadius: 8, offset: Offset(0, 2)),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: accentColor, size: 18),
            const SizedBox(height: 6),
            Text(
              label,
              style: const TextStyle(
                fontSize: 10,
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              value,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textPrimary,
                fontWeight: FontWeight.bold,
                height: 1.3,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
