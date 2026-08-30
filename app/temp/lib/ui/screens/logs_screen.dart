import 'dart:math';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shamsi_date/shamsi_date.dart';

import '../../logic/climate_controller.dart';
import '../../data/models/sensor_data.dart';

class LogsScreen extends StatefulWidget {
  const LogsScreen({super.key});

  @override
  State<LogsScreen> createState() => _LogsScreenState();
}

enum SelectedFilter { all, today, alerts }

class _LogsScreenState extends State<LogsScreen> {
  final ScrollController _scrollController = ScrollController();
  SelectedFilter _selectedFilter = SelectedFilter.all;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final controller = Provider.of<ClimateController>(context, listen: false);
      controller.setLogPageRunning(true);
      if (controller.logs.isEmpty && !controller.isLoadingLogs) {
        controller.fetchInitialLogs();
      }
    });
  }

  @override
  void dispose() {
    final controller = Provider.of<ClimateController>(context, listen: false);
    controller.setLogPageRunning(false);
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      final controller = Provider.of<ClimateController>(context, listen: false);
      if (!controller.isLoadingLogs && controller.hasMoreLogs) {
        controller.loadMoreLogs();
      }
    }
  }

  Future<void> _refreshLogs() async {
    final controller = Provider.of<ClimateController>(context, listen: false);
    await controller.fetchInitialLogs();
  }

  DateTime? _parseTimestamp(dynamic rawTime) {
    if (rawTime == null) return null;
    if (rawTime is DateTime) return rawTime;

    try {
      final String str = rawTime.toString().trim();
      final String formattedStr = str.contains('T')
          ? str
          : str.replaceAll(' ', 'T');
      return DateTime.parse(formattedStr);
    } catch (_) {
      return null;
    }
  }

  List<SensorData> _getFilteredLogs(
    List<SensorData> logs,
    double maxTemp,
    double minTemp,
  ) {
    final now = DateTime.now();

    return logs.where((item) {
      final DateTime? itemTime = _parseTimestamp(item.timestamp);

      if (_selectedFilter == SelectedFilter.today) {
        if (itemTime == null) return true;
        return itemTime.year == now.year &&
            itemTime.month == now.month &&
            itemTime.day == now.day;
      } else if (_selectedFilter == SelectedFilter.alerts) {
        return item.temperature > maxTemp || item.temperature < minTemp;
      }
      return true;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<ClimateController>(
      builder: (context, controller, child) {
        final isPersian = controller.config.languageCode == 'fa';
        final maxTemp = controller.config.maxTempThreshold;
        final minTemp = controller.config.minTempThreshold;
        final logs = controller.logs;
        final filteredLogs = _getFilteredLogs(logs, maxTemp, minTemp);

        return RefreshIndicator(
          onRefresh: _refreshLogs,
          color: const Color(0xFF0EA5E9),
          backgroundColor: const Color(0xFF1E293B),
          child: SingleChildScrollView(
            controller: _scrollController,
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 15, 20, 120),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildHeader(isPersian),
                const SizedBox(height: 20),

                _buildStatisticsSummary(logs, isPersian),
                const SizedBox(height: 24),

                Text(
                  isPersian
                      ? 'نمودار روند تغییرات اقلیم'
                      : 'Climate Trends Visualizer',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  isPersian
                      ? 'روند تغیرات دما (قرمز) و رطوبت (آبی) به همراه خطوط آستانه'
                      : 'Temperature (red) and humidity (blue) changes',
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFF94A3B8),
                  ),
                ),
                const SizedBox(height: 16),

                _buildChartCard(filteredLogs, maxTemp, minTemp, isPersian),
                const SizedBox(height: 28),

                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      isPersian ? 'تاریخچه ثبت داده‌ها' : 'Data Logs History',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    _buildFilterChips(isPersian),
                  ],
                ),
                const SizedBox(height: 16),

                if (controller.isLoadingLogs && logs.isEmpty)
                  const Center(
                    child: Padding(
                      padding: EdgeInsets.all(30),
                      child: CircularProgressIndicator(
                        color: Color(0xFF0EA5E9),
                      ),
                    ),
                  )
                else if (filteredLogs.isEmpty)
                  _buildEmptyState(isPersian)
                else
                  _buildLogsListView(
                    filteredLogs,
                    maxTemp,
                    minTemp,
                    isPersian,
                    controller.isLoadingLogs,
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildHeader(bool isPersian) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              isPersian ? 'تاریخچه و نمودارها' : 'Analytics & Logs',
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              isPersian
                  ? 'تحلیل نوسانات دما و گزارش‌های سنسور دستگاه'
                  : 'Analyze climate fluctuations & device logs',
              style: const TextStyle(fontSize: 12, color: Color(0xFF94A3B8)),
            ),
          ],
        ),
        IconButton(
          onPressed: _refreshLogs,
          icon: Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFF0EA5E9).withOpacity(0.15),
              shape: BoxShape.circle,
              border: Border.all(
                color: const Color(0xFF0EA5E9).withOpacity(0.4),
              ),
            ),
            child: const Icon(
              Icons.refresh_rounded,
              color: Color(0xFF38BDF8),
              size: 22,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildStatisticsSummary(List<SensorData> logs, bool isPersian) {
    if (logs.isEmpty) return const SizedBox.shrink();

    final temps = logs.map((e) => e.temperature).toList();
    final hums = logs.map((e) => e.humidity).toList();

    final double avgTemp = temps.reduce((a, b) => a + b) / temps.length;
    final double maxTemp = temps.reduce(max);
    final double minTemp = temps.reduce(min);
    final double avgHum = hums.reduce((a, b) => a + b) / hums.length;

    return Row(
      children: [
        Expanded(
          child: _buildMetricTile(
            title: isPersian ? 'میانگین دما' : 'Avg Temp',
            value: '${avgTemp.toStringAsFixed(1)}°C',
            icon: Icons.thermostat_outlined,
            color: const Color(0xFF10B981),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _buildMetricTile(
            title: isPersian ? 'بیشترین دما' : 'Peak Temp',
            value: '${maxTemp.toStringAsFixed(1)}°C',
            icon: Icons.arrow_upward_rounded,
            color: const Color(0xFFEF4444),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _buildMetricTile(
            title: isPersian ? 'کمترین دما' : 'Lowest Temp',
            value: '${minTemp.toStringAsFixed(1)}°C',
            icon: Icons.arrow_downward_rounded,
            color: const Color(0xFF38BDF8),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _buildMetricTile(
            title: isPersian ? 'میانگین رطوبت' : 'Avg Hum',
            value: '${avgHum.toStringAsFixed(0)}%',
            icon: Icons.water_drop_outlined,
            color: const Color(0xFFA855F7),
          ),
        ),
      ],
    );
  }

  Widget _buildMetricTile({
    required String title,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B).withOpacity(0.7),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white.withOpacity(0.08)),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(height: 6),
          Text(
            value,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 10, color: Color(0xFF94A3B8)),
          ),
        ],
      ),
    );
  }

  Widget _buildChartCard(
    List<SensorData> displayLogs,
    double maxTemp,
    double minTemp,
    bool isPersian,
  ) {
    return Container(
      height: 230,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B).withOpacity(0.7),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white.withOpacity(0.1)),
      ),
      child: displayLogs.isEmpty
          ? Center(
              child: Text(
                isPersian
                    ? 'داده‌ای برای رسم نمودار وجود ندارد'
                    : 'No data available for chart',
                style: const TextStyle(color: Color(0xFF64748B)),
              ),
            )
          : CustomPaint(
              size: Size.infinite,
              painter: ClimateChartPainter(
                logs: displayLogs,
                maxTempThreshold: maxTemp,
                minTempThreshold: minTemp,
              ),
            ),
    );
  }

  Widget _buildFilterChips(bool isPersian) {
    return Row(
      children: [
        _buildFilterChip(SelectedFilter.all, isPersian ? 'همه' : 'All'),
        const SizedBox(width: 4),
        _buildFilterChip(SelectedFilter.today, isPersian ? 'امروز' : 'Today'),
        const SizedBox(width: 4),
        _buildFilterChip(
          SelectedFilter.alerts,
          isPersian ? 'هشدارها' : 'Alerts',
        ),
      ],
    );
  }

  Widget _buildFilterChip(SelectedFilter key, String label) {
    final isSelected = _selectedFilter == key;
    return GestureDetector(
      onTap: () => setState(() => _selectedFilter = key),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected
              ? const Color.fromARGB(179, 6, 131, 189)
              : Colors.white.withOpacity(0.06),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? const Color(0xFF38BDF8) : Colors.transparent,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
            color: isSelected ? Colors.white : const Color(0xFF94A3B8),
          ),
        ),
      ),
    );
  }

  Widget _buildLogsListView(
    List<SensorData> logs,
    double maxTempThreshold,
    double minTempThreshold,
    bool isPersian,
    bool isLoadingLogs,
  ) {
    return Column(
      children: [
        ListView.separated(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: logs.length,
          separatorBuilder: (_, __) => const SizedBox(height: 10),
          itemBuilder: (context, index) {
            final item = logs[index];
            final isHighTempAlert = item.temperature > maxTempThreshold;
            final isLowTempAlert = item.temperature < minTempThreshold;
            final isAlert = isHighTempAlert || isLowTempAlert;

            Color statusColor = const Color(0xFF10B981);
            String alertText = isPersian ? 'وضعیت پایدار' : 'Optimal Climate';

            if (isHighTempAlert) {
              statusColor = const Color(0xFFEF4444);
              alertText = isPersian ? 'دمای بالا' : 'High Temp';
            } else if (isLowTempAlert) {
              statusColor = const Color(0xFF38BDF8);
              alertText = isPersian ? 'دمای پایین' : 'Low Temp';
            }

            final parsedTime = _parseTimestamp(item.timestamp);

            return Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: isAlert
                    ? statusColor.withOpacity(0.1)
                    : const Color(0xFF1E293B).withOpacity(0.6),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: isAlert
                      ? statusColor.withOpacity(0.35)
                      : Colors.white.withOpacity(0.06),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Column(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: statusColor.withOpacity(0.18),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              isAlert
                                  ? Icons.warning_amber_rounded
                                  : Icons.check_circle_outline_rounded,
                              color: statusColor,
                              size: 20,
                            ),
                          ),const SizedBox(height: 6),
                          Text(
                            alertText,
                            style: TextStyle(
                              fontSize: 9,
                              color: isAlert
                                  ? statusColor
                                  : const Color.fromARGB(255, 148, 184, 157),
                            ),
                          ),
                          
                        ],
                      ),
                      const SizedBox(width: 12),

                      _buildModernDateTimeCard(parsedTime, isPersian),
                    ],
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        '${item.temperature.toStringAsFixed(1)} °C',
                        style: TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.bold,
                          color: isAlert
                              ? statusColor
                              : const Color(0xFF38BDF8),
                        ),
                      ),
                      const SizedBox(height: 2),

                      Text(
                        '${isPersian ? "رطوبت:" : "Hum:"} ${item.humidity.toStringAsFixed(0)}%',
                        style: const TextStyle(
                          fontSize: 12,
                          color: Color(0xFF64748B),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        ),
        if (isLoadingLogs)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 16),
            child: CircularProgressIndicator(color: Color(0xFF0EA5E9)),
          ),
      ],
    );
  }


  Widget _buildModernDateTimeCard(DateTime? dt, bool isPersian) {
    if (dt == null) {
      return const Text('--:--', style: TextStyle(color: Colors.white));
    }

    final hour = dt.hour.toString().padLeft(2, '0');
    final minute = dt.minute.toString().padLeft(2, '0');
    final timeStr = '$hour:$minute';

    String dateStr = '';
    if (isPersian) {
      final jalali = Jalali.fromDateTime(dt);
      dateStr =
          '${jalali.year}/${jalali.month.toString().padLeft(2, '0')}/${jalali.day.toString().padLeft(2, '0')}';
    } else {
      dateStr =
          '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: const Color.fromARGB(255, 27, 42, 77).withOpacity(0.4),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color.fromARGB(255, 174, 255, 244).withOpacity(0.04)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            timeStr,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w900,
              color: Colors.white,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            dateStr,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w500,
              color: Color(0xFF94A3B8),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(bool isPersian) {
    return Container(
      padding: const EdgeInsets.all(30),
      alignment: Alignment.center,
      child: Column(
        children: [
          const Icon(
            Icons.filter_alt_off_outlined,
            color: Color(0xFF64748B),
            size: 48,
          ),
          const SizedBox(height: 12),
          Text(
            isPersian ? 'هیچ رکوردی یافت نشد.' : 'No log records.',
            style: const TextStyle(color: Color(0xFF94A3B8)),
          ),
        ],
      ),
    );
  }
}

class ClimateChartPainter extends CustomPainter {
  final List<SensorData> logs;
  final double maxTempThreshold;
  final double minTempThreshold;

  ClimateChartPainter({
    required this.logs,
    required this.maxTempThreshold,
    required this.minTempThreshold,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (logs.isEmpty) return;

    final double width = size.width;
    final double height = size.height;

    final temps = logs.map((e) => e.temperature).toList();
    final double maxTemp = max(temps.reduce(max), maxTempThreshold) + 2;
    final double minTemp = min(temps.reduce(min), minTempThreshold) - 2;
    final double tempRange = (maxTemp - minTemp) == 0 ? 1 : (maxTemp - minTemp);

   
    final gridPaint = Paint()
      ..color = Colors.white.withOpacity(0.04)
      ..strokeWidth = 1;

    for (int i = 1; i <= 3; i++) {
      final y = height * (i / 4);
      canvas.drawLine(Offset(0, y), Offset(width, y), gridPaint);
    }

  
    final normalizedMaxThreshold = (maxTempThreshold - minTemp) / tempRange;
    final yMaxLimit = height - (normalizedMaxThreshold * (height - 30)) - 15;
    _drawDashedLine(
      canvas,
      Offset(0, yMaxLimit),
      Offset(width, yMaxLimit),
      Paint()
        ..color = const Color(0xFFEF4444).withOpacity(0.4)
        ..strokeWidth = 1.2
        ..style = PaintingStyle.stroke,
    );

    final normalizedMinThreshold = (minTempThreshold - minTemp) / tempRange;
    final yMinLimit = height - (normalizedMinThreshold * (height - 30)) - 15;
    _drawDashedLine(
      canvas,
      Offset(0, yMinLimit),
      Offset(width, yMinLimit),
      Paint()
        ..color = const Color(0xFF38BDF8).withOpacity(0.4)
        ..strokeWidth = 1.2
        ..style = PaintingStyle.stroke,
    );

    if (logs.length == 1) return;

    final List<Offset> tempPoints = [];
    final List<Offset> humPoints = [];
    final double stepX = width / (logs.length - 1);

    for (int i = 0; i < logs.length; i++) {
      final x = width - (i * stepX);

      final normalizedTemp = (logs[i].temperature - minTemp) / tempRange;
      final yTemp = height - (normalizedTemp * (height - 30)) - 15;

      final normalizedHum = (logs[i].humidity / 100).clamp(0.0, 1.0);
      final yHum = height - (normalizedHum * (height - 30)) - 15;

      tempPoints.add(Offset(x, yTemp));
      humPoints.add(Offset(x, yHum));
    }

    final humPaint = Paint()
      ..color = const Color(0xFF0EA5E9).withOpacity(0.65)
      ..strokeWidth = 2.0
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    canvas.drawPath(_createSmoothPath(humPoints), humPaint);

    final tempPaint = Paint()
      ..color = const Color(0xFFEF4444)
      ..strokeWidth = 2.8
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    canvas.drawPath(_createSmoothPath(tempPoints), tempPaint);
  }

  Path _createSmoothPath(List<Offset> points) {
    final path = Path();
    if (points.isEmpty) return path;

    path.moveTo(points[0].dx, points[0].dy);

    if (points.length == 2) {
      path.lineTo(points[1].dx, points[1].dy);
      return path;
    }

    for (int i = 0; i < points.length - 1; i++) {
      final p0 = points[i];
      final p1 = points[i + 1];

      final controlPoint1 = Offset(p0.dx + (p1.dx - p0.dx) / 2, p0.dy);
      final controlPoint2 = Offset(p0.dx + (p1.dx - p0.dx) / 2, p1.dy);

      path.cubicTo(
        controlPoint1.dx,
        controlPoint1.dy,
        controlPoint2.dx,
        controlPoint2.dy,
        p1.dx,
        p1.dy,
      );
    }

    return path;
  }

  void _drawDashedLine(Canvas canvas, Offset p1, Offset p2, Paint paint) {
    const double dashWidth = 5;
    const double dashSpace = 4;
    double startX = p1.dx;

    while (startX < p2.dx) {
      canvas.drawLine(
        Offset(startX, p1.dy),
        Offset(min(startX + dashWidth, p2.dx), p1.dy),
        paint,
      );
      startX += dashWidth + dashSpace;
    }
  }

  @override
  bool shouldRepaint(covariant ClimateChartPainter oldDelegate) {
    return oldDelegate.logs != logs ||
        oldDelegate.maxTempThreshold != maxTempThreshold ||
        oldDelegate.minTempThreshold != minTempThreshold;
  }
}
