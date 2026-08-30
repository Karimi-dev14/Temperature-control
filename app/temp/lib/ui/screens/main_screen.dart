import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../logic/climate_controller.dart';
import 'dashboard_screen.dart';
import 'automation_screen.dart';
import 'logs_screen.dart';
import 'settings_screen.dart';

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

final GlobalKey<SettingsScreenState> _settingsKey =
    GlobalKey<SettingsScreenState>();
final GlobalKey<AutomationScreenState> _automationKey =
    GlobalKey<AutomationScreenState>();

class _MainScreenState extends State<MainScreen> {
  int _currentIndex = 0;

  @override
  Widget build(BuildContext context) {
    final controller = Provider.of<ClimateController>(context);
    final isPersian = controller.config.languageCode == 'fa';

    final List<Widget> pages = [
      const DashboardScreen(),
      AutomationScreen(key: _automationKey),
      const LogsScreen(),
      SettingsScreen(key: _settingsKey),
    ];

    return Scaffold(
      extendBody: true,
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [
              Color(0xFF0F172A), // Slate 900
              Color(0xFF1E293B), // Slate 800
              Color(0xFF0284C7), // Sky 600
            ],
            begin: Alignment.topRight,
            end: Alignment.bottomLeft,
            stops: [0.0, 0.6, 1.0],
          ),
        ),
        child: SafeArea(
          bottom: false,
          child: IndexedStack(index: _currentIndex, children: pages),
        ),
      ),
      bottomNavigationBar: _buildGlassNavigationBar(isPersian, controller),
    );
  }

  Widget _buildGlassNavigationBar(
    bool isPersian,
    ClimateController controller,
  ) {
    return Container(
      margin: const EdgeInsets.only(left: 16, right: 16, bottom: 20),
      height: 70,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(30),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.3),
            blurRadius: 25,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(30),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
          child: Container(
            color: const Color(0xFF1E293B).withOpacity(0.65),
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildNavItem(
                  0,
                  Icons.grid_view_rounded,
                  isPersian ? 'داشبورد' : 'Dashboard',
                  controller,
                ),
                _buildNavItem(
                  1,
                  Icons.tune_rounded,
                  isPersian ? 'اتوماسیون' : 'Rules',
                  controller,
                ),
                _buildNavItem(
                  2,
                  Icons.analytics_rounded,
                  isPersian ? 'تاریخچه' : 'Logs',
                  controller,
                ),
                _buildNavItem(
                  3,
                  Icons.settings_suggest_rounded,
                  isPersian ? 'تنظیمات' : 'Settings',
                  controller,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem(
    int index,
    IconData icon,
    String label,
    ClimateController controller,
  ) {
    final bool isSelected = _currentIndex == index;
    final Color primaryColor = Theme.of(context).primaryColor;

    return GestureDetector(
      onTap: () {
        setState(() {
          _currentIndex = index;
          controller.setLogPageRunning(index == 2);
        });

        if (index == 3) {
          _settingsKey.currentState?.refreshFromController();
        } else if (index == 1) {
          _automationKey.currentState?.refreshFromController();
        }
      },
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected
              ? primaryColor.withOpacity(0.2)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
          border: isSelected
              ? Border.all(color: primaryColor.withOpacity(0.5), width: 1)
              : null,
        ),
        child: Row(
          children: [
            Icon(
              icon,
              color: isSelected ? primaryColor : const Color(0xFFCBD5E1),
              size: 24,
            ),
            if (isSelected) ...[
              const SizedBox(width: 8),
              Text(
                label,
                style: TextStyle(
                  color: primaryColor,
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
