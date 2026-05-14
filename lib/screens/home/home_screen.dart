// ============================================================
// lib/screens/home/home_screen.dart
// Main dashboard — redesigned with professional healthcare UI
// ============================================================

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../../core/app_colors.dart';
import '../../core/app_text_styles.dart';
import '../../models/health_data_model.dart';
import '../../providers/health_provider.dart';
import '../../providers/profile_provider.dart';
import '../../providers/notification_provider.dart';
import '../../widgets/health_metric_card.dart';
import '../../widgets/loading_widget.dart';
import '../../widgets/error_widget_custom.dart';
import '../notifications/notifications_screen.dart';

const _kGeminiEndpoint =
    'https://generativelanguage.googleapis.com/v1/models/gemini-2.5-flash:generateContent';
const _kGeminiApiKey = 'AIzaSyChV-voYingmpcA5P0_ZYn98tKH_Qus-YM';

const List<String> _kHealthSlogans = [
  'Small steps every day lead to big health gains.',
  'Your body is your most precious investment — protect it.',
  'A healthy heart is the foundation of a happy life.',
  'Today is a great day to take care of yourself.',
  'Breathe deep, stay calm, live well.',
  'Move more, stress less — your body will thank you.',
  'Stay hydrated — water is life\'s simplest medicine.',
  'Every morning is a new chance to be healthier.',
  'Prevention is the best cure — monitor your health daily.',
  'Energy flows where healthy habits go.',
  'Rest well tonight to thrive tomorrow.',
  'Consistency in health beats perfection.',
  'Good health is not a destination — it\'s a daily journey.',
  'Your wellness is your superpower.',
  'A healthy outside starts from the inside.',
];

String _getDailySlogan() {
  final now = DateTime.now();
  final dayOfYear = now.difference(DateTime(now.year, 1, 1)).inDays;
  return _kHealthSlogans[dayOfYear % _kHealthSlogans.length];
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String? _aiAnalysis;
  bool _isAnalyzing = false;
  bool _showAnalysis = false;

  final FlutterTts _tts = FlutterTts();
  bool _isSpeaking = false;

  GoogleMapController? _mapController;
  double? _lastLat;
  double? _lastLng;

  @override
  void initState() {
    super.initState();
    _initTts();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final data = context.watch<HealthProvider>().healthData;
    if (data != null && data.hasGpsLocation) {
      final lat = data.latitude!;
      final lng = data.longitude!;
      if (lat != _lastLat || lng != _lastLng) {
        _lastLat = lat;
        _lastLng = lng;
        _mapController?.animateCamera(
          CameraUpdate.newCameraPosition(
            CameraPosition(target: LatLng(lat, lng), zoom: 15),
          ),
        );
      }
    }
  }

  void _initTts() async {
    await _tts.setLanguage('en-US');
    await _tts.setSpeechRate(0.5);
    await _tts.setVolume(1.0);
    await _tts.setPitch(1.0);
    _tts.setCompletionHandler(() {
      if (mounted) setState(() => _isSpeaking = false);
    });
    _tts.setCancelHandler(() {
      if (mounted) setState(() => _isSpeaking = false);
    });
  }

  @override
  void dispose() {
    _tts.stop();
    _mapController?.dispose();
    super.dispose();
  }

  Future<void> _analyzeVitals(HealthData? data) async {
    if (data == null) return;
    if (data.heartRate == null && data.spo2 == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No vitals data available to analyze.'),
          backgroundColor: AppColors.primary,
        ),
      );
      return;
    }

    setState(() {
      _isAnalyzing = true;
      _showAnalysis = true;
      _aiAnalysis = null;
    });

    final prompt = '''
As a medical AI assistant, analyze this health data and provide 3-4 concise, actionable suggestions:

Oxygen Saturation (SpO2): Normal levels are 95–100%. Below 92% requires urgent advice.
Pulse Rate (bpm): Normal resting rate is 40–100 bpm. Above 130 bpm requires urgent attention.

Current Health Metrics:
- Heart Rate: ${data.heartRate != null ? '${data.heartRate!.toStringAsFixed(0)} BPM (${data.heartRateStatus})' : 'Not available'}
- Oxygen Level (SpO2): ${data.spo2 != null ? '${data.spo2!.toStringAsFixed(0)}% (${data.spo2Status})' : 'Not available'}

Provide short, practical health suggestions. Focus on:
1. Immediate actions if any metrics are concerning
2. Lifestyle adjustments to maintain optimal levels
3. When to seek medical attention if needed
4. General wellness tips

Keep each suggestion brief and actionable. Format as bullet points. Do NOT provide medical diagnoses.''';

    try {
      final response = await http
          .post(
            Uri.parse('$_kGeminiEndpoint?key=$_kGeminiApiKey'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'contents': [
                {
                  'parts': [
                    {'text': prompt}
                  ]
                }
              ]
            }),
          )
          .timeout(const Duration(seconds: 30));

      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        String? text;
        if (decoded['candidates'] is List &&
            decoded['candidates'].isNotEmpty) {
          final first = decoded['candidates'][0];
          if (first is Map && first['content'] is Map) {
            final parts = first['content']['parts'] as List?;
            if (parts != null && parts.isNotEmpty && parts[0] is Map) {
              text = parts[0]['text']?.toString();
            }
          }
        }
        if (mounted) {
          setState(() {
            _aiAnalysis = (text != null && text.isNotEmpty)
                ? text
                : 'Unable to parse the AI response.';
            _isAnalyzing = false;
          });
        }
      } else {
        final errorBody = jsonDecode(response.body);
        final errorMsg =
            errorBody['error']?['message'] ?? 'HTTP ${response.statusCode}';
        if (mounted) {
          setState(() {
            _aiAnalysis = 'API Error: $errorMsg';
            _isAnalyzing = false;
          });
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _aiAnalysis = 'Network error: ${e.toString().split('\n').first}';
          _isAnalyzing = false;
        });
      }
    }
  }

  Future<void> _toggleSpeech() async {
    if (_isSpeaking) {
      await _tts.stop();
      setState(() => _isSpeaking = false);
    } else if (_aiAnalysis != null) {
      setState(() => _isSpeaking = true);
      final clean = _aiAnalysis!
          .replaceAll('**', '')
          .replaceAll('*', '')
          .replaceAll('#', '')
          .replaceAll('•', '');
      await _tts.speak(clean);
    }
  }

  void _openNotifications(BuildContext context) {
    context.read<NotificationProvider>().markAllRead();
    Navigator.of(context).push(
      PageRouteBuilder(
        pageBuilder: (_, __, ___) => const NotificationsScreen(),
        transitionsBuilder: (_, animation, __, child) {
          return FadeTransition(
            opacity: animation,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0, 0.08),
                end: Offset.zero,
              ).animate(
                  CurvedAnimation(parent: animation, curve: Curves.easeOutCubic)),
              child: child,
            ),
          );
        },
        transitionDuration: const Duration(milliseconds: 350),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<HealthProvider>(
      builder: (context, provider, _) {
        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: const SystemUiOverlayStyle(
            statusBarColor: Colors.transparent,
            statusBarIconBrightness: Brightness.light,
          ),
          child: Scaffold(
            backgroundColor: AppColors.background,
            body: RefreshIndicator(
              color: AppColors.primary,
              onRefresh: () async => provider.refresh(),
              child: CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  SliverToBoxAdapter(
                      child: _buildHeader(context, provider)),
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                    sliver: SliverToBoxAdapter(
                        child: _buildMetricsGrid(provider)),
                  ),
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
                    sliver: SliverToBoxAdapter(
                        child: _buildStatusRow(provider.healthData)),
                  ),
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
                    sliver: SliverToBoxAdapter(
                        child:
                            _buildLiveLocationSection(provider)),
                  ),
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
                    sliver: SliverToBoxAdapter(
                        child: _buildAiAnalysisSection(
                            provider.healthData)),
                  ),
                  const SliverPadding(
                      padding: EdgeInsets.only(bottom: 24)),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  // ─── Header ───────────────────────────────────────────────────────

  Widget _buildHeader(BuildContext context, HealthProvider provider) {
    final greeting = HealthData.timeGreeting;

    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [AppColors.primaryStart, AppColors.primaryEnd],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(32),
          bottomRight: Radius.circular(32),
        ),
      ),
      padding: EdgeInsets.fromLTRB(
        24,
        MediaQuery.of(context).padding.top + 20,
        24,
        28,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(greeting, style: AppTextStyles.greeting),
                    const SizedBox(height: 2),
                    Consumer<ProfileProvider>(
                      builder: (context, profileProvider, _) {
                        if (profileProvider.isLoading) {
                          return const SizedBox(
                              width: 120,
                              height: 4,
                              child: LinearProgressIndicator(
                                backgroundColor: Colors.white24,
                                color: Colors.white,
                              ));
                        }
                        final name = profileProvider.profile?.name?.trim();
                        if (name == null || name.isEmpty) {
                          return const SizedBox.shrink();
                        }
                        return Text(name, style: AppTextStyles.greetingName);
                      },
                    ),
                  ],
                ),
              ),
              // Notification bell with badge
              Consumer<NotificationProvider>(
                builder: (context, notifProvider, _) {
                  return GestureDetector(
                    onTap: () => _openNotifications(context),
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.18),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.notifications_outlined,
                            color: Colors.white,
                            size: 22,
                          ),
                        ),
                        if (notifProvider.unreadCount > 0)
                          Positioned(
                            right: -2,
                            top: -2,
                            child: Container(
                              constraints: const BoxConstraints(
                                  minWidth: 18, minHeight: 18),
                              padding: const EdgeInsets.all(2),
                              decoration: BoxDecoration(
                                color: AppColors.alertFall,
                                shape: BoxShape.circle,
                                border: Border.all(
                                    color: Colors.white, width: 1.5),
                              ),
                              child: Center(
                                child: Text(
                                  notifProvider.unreadCount > 9
                                      ? '9+'
                                      : '${notifProvider.unreadCount}',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 9,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  );
                },
              ),
            ],
          ),

          const SizedBox(height: 14),

          // Slogan pill + device status
          Row(
            children: [
              Expanded(
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.16),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    _getDailySlogan(),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                      height: 1.4,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              // Device connection status
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.16),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 7,
                      height: 7,
                      decoration: BoxDecoration(
                        color: provider.isLoading
                            ? Colors.amber
                            : provider.healthData != null
                                ? const Color(0xFF69F0AE)
                                : Colors.red.shade300,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 5),
                    Text(
                      provider.isLoading
                          ? 'Connecting...'
                          : provider.healthData != null
                              ? 'Connected'
                              : 'No Data',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ─── Metrics grid ─────────────────────────────────────────────────

  Widget _buildMetricsGrid(HealthProvider provider) {
    if (provider.isLoading) {
      return const SizedBox(
        height: 150,
        child: LoadingWidget(message: 'Fetching vitals...'),
      );
    }
    if (provider.hasError) {
      return ErrorWidgetCustom(
          message: provider.errorMessage!, onRetry: provider.refresh);
    }

    final data = provider.healthData;
    return Row(
      children: [
        Expanded(
          child: HealthMetricCard(
            title: 'Heart Rate',
            value: data?.heartRate?.toStringAsFixed(0),
            unit: 'bpm',
            status: data?.heartRateStatus ?? 'No Data',
            statusColor: _statusColor(data?.heartRateStatus),
            iconGradient: const [AppColors.heartStart, AppColors.heartEnd],
            icon: Icons.favorite_rounded,
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: HealthMetricCard(
            title: 'SpO2',
            value: data?.spo2?.toStringAsFixed(0),
            unit: '%',
            status: data?.spo2Status ?? 'No Data',
            statusColor: _statusColor(data?.spo2Status),
            iconGradient: const [AppColors.spo2Start, AppColors.spo2End],
            icon: Icons.air_rounded,
          ),
        ),
      ],
    );
  }

  // ─── Status summary row ───────────────────────────────────────────

  Widget _buildStatusRow(HealthData? data) {
    if (data == null) return const SizedBox.shrink();

    final overallStatus = _overallStatus(data);
    final statusColor = _statusColor(overallStatus);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: statusColor.withOpacity(0.2)),
        boxShadow: [
          BoxShadow(
              color: AppColors.shadow,
              blurRadius: 8,
              offset: const Offset(0, 2)),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: statusColor.withOpacity(0.10),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              _statusIcon(overallStatus),
              color: statusColor,
              size: 18,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Overall Health Status',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                Text(
                  overallStatus,
                  style: TextStyle(
                    color: statusColor,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          if (data.timestamp != null)
            Text(
              'Updated just now',
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 11,
              ),
            ),
        ],
      ),
    );
  }

  // ─── Live Location ────────────────────────────────────────────────

  Widget _buildLiveLocationSection(HealthProvider provider) {
    final data = provider.healthData;
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
              color: AppColors.shadow,
              blurRadius: 12,
              offset: const Offset(0, 4)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 12),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF00897B), Color(0xFF4DB6AC)],
                    ),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.location_on_rounded,
                      color: Colors.white, size: 20),
                ),
                const SizedBox(width: 12),
                const Text(
                  'Live Location',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const Spacer(),
                if (data?.hasGpsLocation == true) const _LiveBadge(),
              ],
            ),
          ),
          if (data == null || !data.hasGpsLocation)
            _buildNoLocationState(provider.isLoading)
          else
            _buildMapView(data),
          const SizedBox(height: 4),
        ],
      ),
    );
  }

  Widget _buildNoLocationState(bool isLoading) {
    return Container(
      height: 160,
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.divider),
      ),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              isLoading
                  ? Icons.location_searching_rounded
                  : Icons.location_off_rounded,
              color: AppColors.textSecondary.withOpacity(0.5),
              size: 36,
            ),
            const SizedBox(height: 8),
            Text(
              isLoading
                  ? 'Waiting for location...'
                  : 'Location unavailable',
              style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 13,
                  fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: 2),
            Text(
              isLoading ? 'Fetching from device' : 'No GPS data in database',
              style: const TextStyle(
                  color: AppColors.textSecondary, fontSize: 11),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMapView(HealthData data) {
    final lat = data.latitude!;
    final lng = data.longitude!;
    final position = LatLng(lat, lng);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 0, 18, 10),
          child: Row(
            children: [
              _CoordChip(label: 'LAT', value: lat.toStringAsFixed(5)),
              const SizedBox(width: 8),
              _CoordChip(label: 'LNG', value: lng.toStringAsFixed(5)),
              if (data.locationName != null && data.locationName!.isNotEmpty)
                ...[
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    data.locationName!,
                    style: const TextStyle(
                        color: AppColors.textSecondary, fontSize: 11),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ],
          ),
        ),
        ClipRRect(
          borderRadius: const BorderRadius.only(
            bottomLeft: Radius.circular(16),
            bottomRight: Radius.circular(16),
          ),
          child: SizedBox(
            height: 220,
            child: GoogleMap(
              initialCameraPosition:
                  CameraPosition(target: position, zoom: 15),
              markers: {
                Marker(
                  markerId: const MarkerId('user_location'),
                  position: position,
                  infoWindow: InfoWindow(
                    title: 'Current Location',
                    snippet: data.locationName ??
                        '${lat.toStringAsFixed(4)}, ${lng.toStringAsFixed(4)}',
                  ),
                ),
              },
              onMapCreated: (c) => _mapController = c,
              myLocationButtonEnabled: false,
              zoomControlsEnabled: false,
              mapToolbarEnabled: false,
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 10, 18, 14),
          child: GestureDetector(
            onTap: () async {
              final url = Uri.parse(
                  'https://www.google.com/maps/search/?api=1&query=$lat,$lng');
              if (await canLaunchUrl(url)) {
                await launchUrl(url, mode: LaunchMode.externalApplication);
              }
            },
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.open_in_new_rounded,
                    color: AppColors.primary, size: 13),
                const SizedBox(width: 5),
                Text(
                  'Open in Google Maps',
                  style: AppTextStyles.sectionLink.copyWith(fontSize: 12),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // ─── AI Analysis ──────────────────────────────────────────────────

  Widget _buildAiAnalysisSection(HealthData? data) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
              color: AppColors.shadow,
              blurRadius: 12,
              offset: const Offset(0, 4)),
        ],
      ),
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(9),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF4527A0), Color(0xFF7B1FA2)],
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.auto_awesome,
                    color: Colors.white, size: 18),
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Text(
                  'AI Vitals Analysis',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              if (_aiAnalysis != null && !_isAnalyzing)
                _TtsButton(
                    isSpeaking: _isSpeaking,
                    onToggle: _toggleSpeech),
            ],
          ),
          const SizedBox(height: 14),
          if (!_showAnalysis) ...[
            Text(
              'Get AI-powered analysis of your heart rate and SpO2 using Gemini.',
              style: TextStyle(
                  color: AppColors.textSecondary, fontSize: 13, height: 1.5),
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: data != null ? () => _analyzeVitals(data) : null,
                icon: const Icon(Icons.auto_awesome, size: 17),
                label: const Text('Analyze My Vitals'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF4527A0),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                ),
              ),
            ),
          ] else ...[
            if (_isAnalyzing)
              const _AnalyzingState()
            else if (_aiAnalysis != null) ...[
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFFF3E5F5),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                      color: const Color(0xFF7B1FA2).withOpacity(0.2)),
                ),
                child: Text(
                  _aiAnalysis!,
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.textPrimary,
                    height: 1.6,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              TextButton.icon(
                onPressed: () => _analyzeVitals(data),
                icon: const Icon(Icons.refresh_rounded, size: 15),
                label: const Text('Re-analyze'),
                style: TextButton.styleFrom(
                    foregroundColor: const Color(0xFF4527A0)),
              ),
            ],
          ],
        ],
      ),
    );
  }

  // ─── Helpers ──────────────────────────────────────────────────────

  Color _statusColor(String? status) {
    switch (status?.toLowerCase()) {
      case 'normal':
        return AppColors.statusNormal;
      case 'good':
        return AppColors.statusGood;
      case 'low':
        return AppColors.statusLow;
      case 'high':
        return AppColors.statusHigh;
      case 'moderate':
        return AppColors.statusWarning;
      default:
        return AppColors.textSecondary;
    }
  }

  String _overallStatus(HealthData data) {
    final hrStatus = data.heartRateStatus;
    final spo2Status = data.spo2Status;
    if (hrStatus == 'High' || spo2Status == 'Low') return 'Needs Attention';
    if (hrStatus == 'Low') return 'Monitor Closely';
    if (spo2Status == 'Good' && hrStatus == 'Normal') return 'All Good';
    if (spo2Status == 'Normal' || hrStatus == 'Normal') return 'Normal';
    return 'No Data';
  }

  IconData _statusIcon(String status) {
    switch (status) {
      case 'All Good':
        return Icons.check_circle_outline_rounded;
      case 'Normal':
        return Icons.radio_button_checked_rounded;
      case 'Monitor Closely':
        return Icons.info_outline_rounded;
      case 'Needs Attention':
        return Icons.warning_amber_rounded;
      default:
        return Icons.help_outline_rounded;
    }
  }
}

// ── Sub-widgets ───────────────────────────────────────────────────

class _LiveBadge extends StatelessWidget {
  const _LiveBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xFF00897B).withOpacity(0.10),
        borderRadius: BorderRadius.circular(8),
        border:
            Border.all(color: const Color(0xFF00897B).withOpacity(0.25)),
      ),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _PulseDot(),
          SizedBox(width: 5),
          Text(
            'Live',
            style: TextStyle(
              color: Color(0xFF00695C),
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _PulseDot extends StatefulWidget {
  const _PulseDot();

  @override
  State<_PulseDot> createState() => _PulseDotState();
}

class _PulseDotState extends State<_PulseDot>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _anim;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 900))
      ..repeat(reverse: true);
    _anim = Tween<double>(begin: 0.5, end: 1.0)
        .animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _anim,
      child: Container(
        width: 6,
        height: 6,
        decoration: const BoxDecoration(
            color: Color(0xFF00897B), shape: BoxShape.circle),
      ),
    );
  }
}

class _CoordChip extends StatelessWidget {
  final String label;
  final String value;

  const _CoordChip({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: AppColors.primaryLight,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('$label: ',
              style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 10,
                  fontWeight: FontWeight.w500)),
          Text(value,
              style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 10,
                  fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }
}

class _TtsButton extends StatelessWidget {
  final bool isSpeaking;
  final VoidCallback onToggle;

  const _TtsButton({required this.isSpeaking, required this.onToggle});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onToggle,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding:
            const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: isSpeaking
                ? [Colors.red.shade600, Colors.red.shade800]
                : const [Color(0xFF4527A0), Color(0xFF7B1FA2)],
          ),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
                isSpeaking
                    ? Icons.stop_rounded
                    : Icons.volume_up_rounded,
                color: Colors.white,
                size: 14),
            const SizedBox(width: 4),
            Text(
              isSpeaking ? 'Stop' : 'Listen',
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 11,
                  fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }
}

class _AnalyzingState extends StatelessWidget {
  const _AnalyzingState();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 12),
      child: Column(
        children: [
          CircularProgressIndicator(
              color: Color(0xFF7B1FA2), strokeWidth: 3),
          SizedBox(height: 12),
          Text(
            'Analyzing your vitals with AI...',
            style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
          ),
        ],
      ),
    );
  }
}
