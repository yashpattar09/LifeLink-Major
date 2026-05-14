// ============================================================
// lib/main.dart
// LifeLink — Real-time Health Monitoring App
// ============================================================

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';

import 'firebase_options.dart';
import 'providers/auth_provider.dart';
import 'providers/health_provider.dart';
import 'providers/weekly_trend_provider.dart';
import 'providers/profile_provider.dart';
import 'providers/history_provider.dart';
import 'providers/notification_provider.dart';
import 'providers/report_provider.dart';
import 'services/notification_service.dart';
import 'screens/auth/auth_wrapper.dart';
import 'screens/fall_alert/fall_alert_screen.dart';
import 'screens/emergency/emergency_screen.dart';
import 'core/app_colors.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: Colors.white,
      systemNavigationBarIconBrightness: Brightness.dark,
    ),
  );

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // Initialize notification service before app starts
  await NotificationService.instance.init();

  runApp(const LifeLinkApp());
}

class LifeLinkApp extends StatelessWidget {
  const LifeLinkApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthProvider>(create: (_) => AuthProvider()),
        ChangeNotifierProvider<HealthProvider>(create: (_) => HealthProvider()),
        ChangeNotifierProvider<WeeklyTrendProvider>(
            create: (_) => WeeklyTrendProvider()),
        ChangeNotifierProvider<ProfileProvider>(
            create: (_) => ProfileProvider()),
        ChangeNotifierProvider<HistoryProvider>(
            create: (_) => HistoryProvider()),
        ChangeNotifierProvider<NotificationProvider>(
            create: (_) => NotificationProvider()),
        ChangeNotifierProvider<ReportProvider>(
            create: (_) => ReportProvider()),
      ],
      child: MaterialApp(
        title: 'LifeLink',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          useMaterial3: true,
          colorScheme: ColorScheme.fromSeed(
            seedColor: AppColors.primary,
            brightness: Brightness.light,
          ),
          textTheme: GoogleFonts.interTextTheme(),
          scaffoldBackgroundColor: AppColors.background,
          appBarTheme: const AppBarTheme(
            backgroundColor: Colors.transparent,
            elevation: 0,
            surfaceTintColor: Colors.transparent,
          ),
          // NavigationBar theme for Material 3 bottom nav
          navigationBarTheme: NavigationBarThemeData(
            backgroundColor: Colors.white,
            elevation: 0,
            indicatorColor: AppColors.primary.withOpacity(0.12),
            labelTextStyle: WidgetStateProperty.resolveWith((states) {
              if (states.contains(WidgetState.selected)) {
                return const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: AppColors.navActive,
                );
              }
              return const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w400,
                color: AppColors.navInactive,
              );
            }),
            iconTheme: WidgetStateProperty.resolveWith((states) {
              if (states.contains(WidgetState.selected)) {
                return const IconThemeData(
                    color: AppColors.navActive, size: 24);
              }
              return const IconThemeData(
                  color: AppColors.navInactive, size: 22);
            }),
          ),
        ),
        home: const AuthWrapper(),
        routes: {
          '/fall-alert': (context) => const FallAlertScreen(),
          '/emergency': (context) => const EmergencyScreen(),
        },
      ),
    );
  }
}
