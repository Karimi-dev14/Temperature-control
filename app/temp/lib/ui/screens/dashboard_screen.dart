import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../logic/climate_controller.dart';
import '../../data/models/sensor_data.dart';
import '../../data/models/relay_state.dart';
import '../../data/models/operating_mode.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Provider.of<ClimateController>(context);
    final sensor = controller.sensorData;
    final relays = controller.relayState;
    final isPersian = controller.config.languageCode == 'fa';

    return RefreshIndicator(
      onRefresh: () async => controller.refreshData(),
      color: Theme.of(context).primaryColor,
      backgroundColor: const Color(0xFF1E293B),
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 15, 20, 110),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHeader(context, controller, isPersian),
            const SizedBox(height: 20),

            if (controller.isAlarmPlaying &&
                controller.isHardwareConnected && controller.config.isAutoMode) ...[
              _buildEmergencyBanner(context, controller, isPersian),
              const SizedBox(height: 20),
            ],

            _buildSensorCardsSection(context, sensor, controller, isPersian),
            const SizedBox(height: 25),

            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  isPersian ? 'کنترل تجهیزات' : 'Equipment Control',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                Container(
                  margin: EdgeInsets.symmetric(horizontal: 8),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: controller.config.isAutoMode
                        ? const Color(0xFF10B981).withOpacity(0.2)
                        : Colors.amber.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: controller.config.isAutoMode
                          ? const Color(0xFF10B981)
                          : Colors.amber,
                      width: 1,
                    ),
                  ),
                  child: Text(
                    controller.config.isAutoMode
                        ? (isPersian ? 'کنترل اتوماتیک' : 'Auto Mode')
                        : (isPersian ? 'کنترل دستی' : 'Manual Mode'),
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: controller.config.isAutoMode
                          ? const Color(0xFF34D399)
                          : Colors.amberAccent,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),

            _buildRelayGrid(context, controller, relays, isPersian),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(
    BuildContext context,
    ClimateController controller,
    bool isPersian,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'ClimaSense',
          style: const TextStyle(
            fontSize: 28,
            fontFamily: 'DebraRounded',
            fontWeight: FontWeight.w800,
            color: Colors.white,
          ),
        ),
        // const SizedBox(height: 4),
        Text(
          isPersian
              ? 'سیستم هوشمند پایش و کنترل اقلیم'
              : 'Smart Climate Monitoring & Control',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: Colors.white.withOpacity(0.65),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                if (!controller.isHardwareConnected)
                  _buildStatusBadge(
                    label: 'server',
                    isConnected: controller.isServerConnected,
                    isPersian: isPersian,
                  ),

                if (controller.isServerConnected) ...[
                  const SizedBox(width: 8),
                  _buildStatusBadge(
                    label: 'hardware',
                    isConnected: controller.isHardwareConnected,
                    isPersian: isPersian,
                  ),
                ],
              ],
            ),
            if (controller.config.isAutoMode)
              Container(
                margin: EdgeInsets.symmetric(horizontal: 4),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.white.withOpacity(0.15)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.tune, size: 16, color: Color(0xFF38BDF8)),
                    const SizedBox(width: 6),
                    Text(
                      _getModeTitle(controller.config.selectedMode, isPersian),
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ],
    );
  }

  Widget _buildStatusBadge({
    required String label,
    required bool isConnected,
    required bool isPersian,
  }) {
    final Color color = isConnected
        ? const Color(0xFF34D399)
        : (label == "server"
              ? const Color.fromARGB(255, 235, 113, 42)
              : const Color(0xFFEF4444));

    final String statusText = isConnected
        ? (label == "server"
              ? (isPersian ? 'متصل به سرور' : 'Server connected')
              : (isPersian ? 'دستگاه کنترل متصل است' : 'Device connected'))
        : (label == "server"
              ? (isPersian ? 'اتصال با سرور برقرار نیست' : 'Server offline')
              : (isPersian ? 'دستگاه کنترل آفلاین است' : 'Device offline'));

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withOpacity(0.15),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withOpacity(0.4), width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(shape: BoxShape.circle, color: color),
          ),
          const SizedBox(width: 5),
          Text(
            statusText,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmergencyBanner(
    BuildContext context,
    ClimateController controller,
    bool isPersian,
  ) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFEF4444).withOpacity(0.2),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFEF4444), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFEF4444).withOpacity(0.3),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: const BoxDecoration(
              color: Color(0xFFEF4444),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.warning_amber_rounded,
              color: Colors.white,
              size: 28,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isPersian ? 'هشدار دما!' : 'Temperature Warning!',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  isPersian
                      ? 'دما از حد مجاز عبور کرده است.'
                      : 'Temperature exceeded threshold.',
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFFFCA5A5),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSensorCardsSection(
    BuildContext context,
    SensorData? sensor,
    ClimateController controller,
    bool isPersian,
  ) {
    final double temp = sensor?.temperature ?? 0.0;
    final double hum = sensor?.humidity ?? 0.0;
    Color tempColor = Colors.cyanAccent;
    if (temp > controller.config.maxTempThreshold) {
      tempColor = const Color(0xFFEF4444);
    } else if (temp < controller.config.minTempThreshold) {
      tempColor = const Color(0xFF38BDF8);
    } else {
      tempColor = const Color(0xFF10B981);
    }

    return Row(
      children: [
        Expanded(
          child: _buildSensorTile(
            title: isPersian ? 'دمای محیط' : 'Ambient Temp',
            value: temp.toStringAsFixed(1),
            unit: '°C',
            icon: Icons.thermostat_rounded,
            accentColor: tempColor,
            subtitle: isPersian
                ? 'حد مجاز: ${controller.config.maxTempThreshold}°C'
                : 'Max Limit: ${controller.config.maxTempThreshold}°C',
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: _buildSensorTile(
            title: isPersian ? 'رطوبت نسبی' : 'Humidity',
            value: hum.toStringAsFixed(1),
            unit: '%',
            icon: Icons.water_drop_rounded,
            accentColor: const Color(0xFF38BDF8),
            subtitle: isPersian
                ? 'وضعیت: ${hum > 60 ? "مرطوب" : (hum < 20 ? "خشک" : "نرمال")}'
                : 'Status: ${hum > 60 ? "Humid" : (hum < 20 ? "Dry" : "Normal")}',
          ),
        ),
      ],
    );
  }

  Widget _buildSensorTile({
    required String title,
    required String value,
    required String unit,
    required IconData icon,
    required Color accentColor,
    required String subtitle,
  }) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B).withOpacity(0.7),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white.withOpacity(0.12)),
        boxShadow: [
          BoxShadow(
            color: accentColor.withOpacity(0.15),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                title,
                style: const TextStyle(fontSize: 13, color: Color(0xFF94A3B8)),
              ),
              Icon(icon, color: accentColor, size: 26),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                value,
                style: const TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              const SizedBox(width: 4),
              Text(
                unit,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: accentColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            subtitle,
            style: const TextStyle(fontSize: 11, color: Color(0xFF64748B)),
          ),
        ],
      ),
    );
  }

  Widget _buildRelayGrid(
    BuildContext context,
    ClimateController controller,
    RelayState relays,
    bool isPersian,
  ) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _buildRelayCard(
                title: isPersian ? 'فن (سرمایش)' : 'Cooling Fan',
                isActive: relays.fan,
                icon: Icons.mode_fan_off_rounded,
                activeIcon: Icons.toys_rounded,
                activeColor: const Color(0xFF0EA5E9),
                onToggle: (val) async {
                  await controller.toggleRelay(relayName: 'fan', value: val);
                },
                isPersian: isPersian,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildRelayCard(
                title: isPersian ? 'هیتر (گرمایش)' : 'Heater',
                isActive: relays.heater,
                icon: Icons.local_fire_department_outlined,
                activeIcon: Icons.local_fire_department_rounded,
                activeColor: const Color(0xFFF97316),
                onToggle: (val) async {
                  await controller.toggleRelay(relayName: 'heater', value: val);
                },
                isPersian: isPersian,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _buildRelayCard(
                title: isPersian ? 'رطوبت‌ساز' : 'Humidifier',
                isActive: relays.humidifier,
                icon: Icons.invert_colors_off_rounded,
                activeIcon: Icons.waves_rounded,
                activeColor: const Color(0xFF10B981),
                onToggle: (val) async {
                  await controller.toggleRelay(
                    relayName: 'humidifier',
                    value: val,
                  );
                },
                isPersian: isPersian,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildRelayCard(
                title: isPersian ? 'آلارم دستگاه' : 'Buzzer Alarm',
                isActive: relays.alarm,
                icon: Icons.notifications_off_outlined,
                activeIcon: Icons.notifications_active_rounded,
                activeColor: const Color(0xFFEF4444),
                onToggle: (val) async {
                  await controller.toggleRelay(relayName: 'alarm', value: val);
                },
                isPersian: isPersian,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildRelayCard({
    required String title,
    required bool isActive,
    required IconData icon,
    required IconData activeIcon,
    required Color activeColor,
    required Function(bool) onToggle,
    required bool isPersian,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isActive
            ? activeColor.withOpacity(0.15)
            : const Color(0xFF1E293B).withOpacity(0.6),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isActive
              ? activeColor.withOpacity(0.5)
              : Colors.white.withOpacity(0.08),
          width: 1.5,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Icon(
                isActive ? activeIcon : icon,
                color: isActive ? activeColor : const Color(0xFF64748B),
                size: 28,
              ),
              Switch.adaptive(
                value: isActive,
                onChanged: onToggle,
                activeColor: activeColor,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            title,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            isActive
                ? (isPersian ? 'روشن' : 'ON')
                : (isPersian ? 'خاموش' : 'OFF'),
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: isActive ? activeColor : const Color(0xFF64748B),
            ),
          ),
        ],
      ),
    );
  }

  String _getModeTitle(OperatingModeType mode, bool isPersian) {
    switch (mode) {
      case OperatingModeType.greenhouse:
        return isPersian ? 'گلخانه' : 'Greenhouse';
      case OperatingModeType.serverRoom:
        return isPersian ? 'اتاق سرور' : 'Server Room';
      case OperatingModeType.home:
        return isPersian ? 'محیط خانه' : 'Home';
      case OperatingModeType.custom:
        return isPersian ? 'شخصی‌سازی' : 'Custom';
    }
  }
}

// -----------------------------------------------

class PlaceholderScreen extends StatelessWidget {
  final String titleFa;
  final String titleEn;
  final IconData icon;

  const PlaceholderScreen({
    super.key,
    required this.titleFa,
    required this.titleEn,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final controller = Provider.of<ClimateController>(context);
    final isPersian = controller.config.languageCode == 'fa';

    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 60, color: const Color(0xFF0EA5E9)),
          const SizedBox(height: 16),
          Text(
            isPersian ? titleFa : titleEn,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            isPersian
                ? 'این صفحه در گام‌های بعدی پیاده‌سازی خواهد شد.'
                : 'This page will be implemented in the next steps.',
            style: const TextStyle(color: Color(0xFF94A3B8)),
          ),
        ],
      ),
    );
  }
}
