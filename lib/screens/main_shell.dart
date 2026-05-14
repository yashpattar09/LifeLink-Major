import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/app_colors.dart';
import '../providers/health_provider.dart';
import '../providers/report_provider.dart';
import '../services/notification_service.dart';
import 'home/home_screen.dart';
import 'reminder/reminder_screen.dart';
import 'analytics/analytics_screen.dart';
import 'profile/profile_screen.dart';
import 'health_report/health_report_summary_screen.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _currentIndex = 0;

  // Pages are kept as const so IndexedStack never recreates them
  static const List<Widget> _pages = [
    HomeScreen(),
    ReminderScreen(),
    AnalyticsScreen(),
    HealthReportSummaryScreen(),
    ProfileScreen(),
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      NotificationService.instance.requestPermissions();
      context.read<ReportProvider>().loadSavedReports();
      // Delay foreground service start so Flutter engine is fully ready
      Future.delayed(const Duration(seconds: 2), () {
        NotificationService.instance.startMonitoringService();
      });
    });
  }

  @override
  void dispose() {
    NotificationService.instance.stopMonitoringService();
    super.dispose();
  }

  void _onTabTapped(int index) {
    if (index == _currentIndex) return;
    setState(() => _currentIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<HealthProvider>(
      builder: (context, provider, _) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (provider.healthData?.fallDetected == true) {
            Navigator.of(context).pushNamed('/fall-alert');
          }
        });

        return Scaffold(
          backgroundColor: AppColors.background,
          // Stack + AnimatedOpacity: keeps ALL pages alive while still fading
          body: Stack(
            children: List.generate(_pages.length, (i) {
              return AnimatedOpacity(
                opacity: i == _currentIndex ? 1.0 : 0.0,
                duration: const Duration(milliseconds: 200),
                curve: Curves.easeOut,
                child: IgnorePointer(
                  ignoring: i != _currentIndex,
                  child: _pages[i],
                ),
              );
            }),
          ),
          bottomNavigationBar: _buildNavBar(),
        );
      },
    );
  }

  Widget _buildNavBar() {
    return Consumer<ReportProvider>(
      builder: (context, reportProvider, _) {
        return Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            boxShadow: [
              BoxShadow(
                color: Color(0x0C000000),
                blurRadius: 16,
                offset: Offset(0, -2),
              ),
            ],
          ),
          child: SafeArea(
            top: false,
            child: NavigationBar(
              selectedIndex: _currentIndex,
              onDestinationSelected: _onTabTapped,
              backgroundColor: Colors.transparent,
              elevation: 0,
              height: 62,
              animationDuration: const Duration(milliseconds: 280),
              destinations: [
                const NavigationDestination(
                  icon: Icon(Icons.home_outlined),
                  selectedIcon: Icon(Icons.home_rounded),
                  label: 'Home',
                ),
                const NavigationDestination(
                  icon: Icon(Icons.medication_outlined),
                  selectedIcon: Icon(Icons.medication_rounded),
                  label: 'Reminder',
                ),
                const NavigationDestination(
                  icon: Icon(Icons.bar_chart_outlined),
                  selectedIcon: Icon(Icons.bar_chart_rounded),
                  label: 'Analytics',
                ),
                NavigationDestination(
                  icon: reportProvider.isAnalyzing
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColors.primary,
                          ),
                        )
                      : const Icon(Icons.description_outlined),
                  selectedIcon: const Icon(Icons.description_rounded),
                  label: 'Report',
                ),
                const NavigationDestination(
                  icon: Icon(Icons.person_outline_rounded),
                  selectedIcon: Icon(Icons.person_rounded),
                  label: 'Profile',
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
