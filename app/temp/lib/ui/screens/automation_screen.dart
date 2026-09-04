import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../logic/climate_controller.dart';
import '../../data/models/operating_mode.dart';
import '../../data/models/system_config.dart';

class AutomationScreen extends StatefulWidget {
  const AutomationScreen({super.key});

  @override
  State<AutomationScreen> createState() => AutomationScreenState();
}

class AutomationScreenState extends State<AutomationScreen> {
  late double _localMinTemp;
  late double _localMaxTemp;
  OperatingModeType? _localSelectedMode;

  bool _isInitialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_isInitialized) {
      final config = Provider.of<ClimateController>(
        context,
        listen: false,
      ).config;
      _localMinTemp = config.minTempThreshold;
      _localMaxTemp = config.maxTempThreshold;

      _localSelectedMode = config.selectedMode;

      _isInitialized = true;
    }
  }

  void refreshFromController() {
    final config = context.read<ClimateController>().config;

    setState(() {
      _localMinTemp = config.minTempThreshold;
      _localMaxTemp = config.maxTempThreshold;
      _localSelectedMode = config.selectedMode;
    });
  }

  @override
  Widget build(BuildContext context) {
    final controller = Provider.of<ClimateController>(context);
    final config = controller.config;
    final isPersian = config.languageCode == 'fa';

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 15, 20, 120),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeader(isPersian),
          const SizedBox(height: 20),

          _buildAutoModeToggleCard(context, controller, config, isPersian),
          const SizedBox(height: 24),

          Text(
            isPersian ? 'مدهای کاری پیش‌فرض' : 'Operating Mode Presets',
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            isPersian
                ? 'با انتخاب هر مود، استانداردهای دما به‌صورت خودکار تنظیم می‌شوند.'
                : 'Selecting a preset automatically configures standard temperature thresholds.',
            style: const TextStyle(fontSize: 12, color: Color(0xFF94A3B8)),
          ),
          const SizedBox(height: 16),

          _buildModeGrid(context, controller, config, isPersian),

          const SizedBox(height: 28),
          if (config.selectedMode == OperatingModeType.custom) ...[
            Text(
              isPersian ? 'تنظیم آستانه‌های دما' : 'Temperature Thresholds',
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 14),

            _buildThresholdSliders(context, controller, config, isPersian),
            const SizedBox(height: 24),

            _buildLogicSummaryCard(config, isPersian),
          ],
        ],
      ),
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
              isPersian ? 'اتوماسیون و سناریوها' : 'Automation & Rules',
              style: const TextStyle(
                fontSize: 21,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              isPersian
                  ? 'مدیریت قوانین و کنترل هوشمند تجهیزات'
                  : 'Manage intelligent equipment control rules',
              style: const TextStyle(fontSize: 12, color: Color(0xFF94A3B8)),
            ),
          ],
        ),
        Container(
          margin: EdgeInsets.symmetric(horizontal: 5),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xFF0EA5E9).withOpacity(0.15),
            shape: BoxShape.circle,
            border: Border.all(color: const Color(0xFF0EA5E9).withOpacity(0.4)),
          ),
          child: const Icon(
            Icons.psychology_rounded,
            color: Color(0xFF38BDF8),
            size: 26,
          ),
        ),
      ],
    );
  }

  Widget _buildAutoModeToggleCard(
    BuildContext context,
    ClimateController controller,
    SystemConfig config,
    bool isPersian,
  ) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: config.isAutoMode
              ? [
                  const Color(0xFF1E293B),
                  const Color(0xFF064E3B).withOpacity(0.6),
                ]
              : [
                  const Color(0xFF1E293B),
                  const Color(0xFF451A03).withOpacity(0.6),
                ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: config.isAutoMode
              ? const Color(0xFF10B981).withOpacity(0.5)
              : Colors.amber.withOpacity(0.5),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: (config.isAutoMode ? const Color(0xFF10B981) : Colors.amber)
                .withOpacity(0.15),
            blurRadius: 15,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: config.isAutoMode
                  ? const Color(0xFF10B981).withOpacity(0.2)
                  : Colors.amber.withOpacity(0.2),
              shape: BoxShape.circle,
            ),
            child: Icon(
              config.isAutoMode
                  ? Icons.autorenew_rounded
                  : Icons.touch_app_rounded,
              color: config.isAutoMode
                  ? const Color(0xFF34D399)
                  : Colors.amberAccent,
              size: 28,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  config.isAutoMode
                      ? (isPersian
                            ? 'کنترل خودکار فعال است'
                            : 'Auto Mode Enabled')
                      : (isPersian ? 'کنترل دستی' : 'Manual Mode Active'),
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  config.isAutoMode
                      ? (isPersian
                            ? 'دمای محیط به طور خودکار تنظیم میشود.'
                            : 'Fan & Heater switch automatically based on temp limits.')
                      : (isPersian
                            ? 'رله‌ها فقط از طریق داشبورد کنترل می‌شوند.'
                            : 'Relays are controlled only manually. Automation is paused.'),
                  style: const TextStyle(
                    fontSize: 11,
                    color: Color(0xFFCBD5E1),
                  ),
                ),
              ],
            ),
          ),
          SizedBox(width: 10),
          Switch.adaptive(
            value: config.isAutoMode,
            activeColor: const Color(0xFF10B981),
            onChanged: (val) {
              controller.toggleAutoMode(val);
            },
          ),
        ],
      ),
    );
  }

  Widget _buildModeGrid(
    BuildContext context,
    ClimateController controller,
    SystemConfig config,
    bool isPersian,
  ) {
    final modes = OperatingModeType.values;

    Widget buildCard(OperatingModeType mode) {
      final isSelected = _localSelectedMode == mode;
      final preset = OperatingModePreset.presets[mode];
      final Color modeColor = _getModeColor(mode);

      final String modeTitle = _getModeTitle(mode, isPersian);
      final IconData modeIcon = _getModeIcon(mode);

      final String subtitle = preset != null
          ? '${preset.minTempThreshold.toInt()}°C - ${preset.maxTempThreshold.toInt()}°C'
          : (isPersian ? 'دستی کاربر' : 'User Defined');

      return Expanded(
        child: GestureDetector(
          onTap: () async {
            if (preset != null) {
              setState(() {
                _localMinTemp = preset.minTempThreshold;
                _localMaxTemp = preset.maxTempThreshold;
                _localSelectedMode = mode;
              });
            } else {
              setState(() {
                _localSelectedMode = mode;
              });
            }

            await controller.setOperatingMode(mode);
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 250),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: isSelected
                    ? [
                        modeColor.withOpacity(0.35),
                        const Color(0xFF1E293B).withOpacity(0.85),
                      ]
                    : [
                        const Color(0xFF1E293B).withOpacity(0.6),
                        const Color(0xFF0F172A).withOpacity(0.5),
                      ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(
                color: isSelected
                    ? modeColor.withOpacity(0.8)
                    : Colors.white.withOpacity(0.08),
                width: isSelected ? 2 : 1,
              ),
              boxShadow: isSelected
                  ? [
                      BoxShadow(
                        color: modeColor.withOpacity(0.3),
                        blurRadius: 18,
                        offset: const Offset(0, 6),
                      ),
                    ]
                  : [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.15),
                        blurRadius: 8,
                        offset: const Offset(0, 3),
                      ),
                    ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? modeColor.withOpacity(0.25)
                            : Colors.white.withOpacity(0.06),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: isSelected
                              ? modeColor.withOpacity(0.5)
                              : Colors.white.withOpacity(0.05),
                        ),
                      ),
                      child: Icon(
                        modeIcon,
                        color: isSelected ? modeColor : const Color(0xFF94A3B8),
                        size: 26,
                      ),
                    ),
                    if (isSelected)
                      Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: modeColor.withOpacity(0.2),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.check_circle_rounded,
                          color: modeColor,
                          size: 18,
                        ),
                      ),
                  ],
                ),
                SizedBox(height: 20),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      modeTitle,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: isSelected
                            ? Colors.white
                            : const Color(0xFFE2E8F0),
                      ),
                    ),
                    const SizedBox(height: 5),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? modeColor.withOpacity(0.18)
                            : Colors.white.withOpacity(0.05),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        subtitle,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: isSelected
                              ? modeColor
                              : const Color(0xFF64748B),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Column(
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            buildCard(modes[0]),
            const SizedBox(width: 14),
            buildCard(modes[1]),
          ],
        ),
        const SizedBox(height: 14),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            buildCard(modes[2]),
            const SizedBox(width: 14),
            buildCard(modes[3]),
          ],
        ),
      ],
    );
  }

  Widget _buildThresholdSliders(
    BuildContext context,
    ClimateController controller,
    SystemConfig config,
    bool isPersian,
  ) {
    TemperatureControlMode currentMode =
        config.temperatureControlMode ??
        TemperatureControlMode.mean; // 'normal', 'mean', 'balance'
    double controlValue =
        config.temperatureControlValue ?? (_localMaxTemp + _localMinTemp) / 2;

    Future<void> updateThreshold(double index) async {
      double dTemp = _localMaxTemp - _localMinTemp;
      if (dTemp < index) {
        setState(() {
          double standardD = index - dTemp;
          _localMaxTemp += standardD;
        });
        await controller.setMaxTempThreshold(_localMaxTemp);
      }
    }

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B).withOpacity(0.7),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white.withOpacity(0.1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.local_fire_department_rounded,
                    color: Color(0xFFEF4444),
                    size: 20,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    isPersian
                        ? 'سقف مجاز دما (روشن شدن فن):'
                        : 'Max Temp (Fan ON):',
                    style: const TextStyle(
                      fontSize: 13,
                      color: Color(0xFFCBD5E1),
                    ),
                  ),
                ],
              ),
              Text(
                '${_localMaxTemp.toStringAsFixed(1)} °C',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFFEF4444),
                ),
              ),
            ],
          ),
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              activeTrackColor: const Color(0xFFEF4444),
              inactiveTrackColor: const Color(0xFF334155),
              thumbColor: const Color(0xFFEF4444),
              overlayColor: const Color(0xFFEF4444).withOpacity(0.2),
            ),
            child: Slider(
              value: _localMaxTemp,
              min: 15.0,
              max: 50.0,
              divisions: 70,
              onChanged: (val) {
                final mode =
                    config.temperatureControlMode ??
                    TemperatureControlMode.mean;

                double minDistance;

                switch (mode) {
                  case TemperatureControlMode.normal:
                    minDistance = 2.0;
                    break;

                  case TemperatureControlMode.mean:
                    minDistance = 10.0;
                    break;

                  case TemperatureControlMode.balance:
                    final balanceValue = config.temperatureControlValue ?? 2.0;
                    minDistance = balanceValue * 2.0;
                    break;
                }

                if (val >= _localMinTemp + minDistance) {
                  setState(() => _localMaxTemp = val);
                }
              },

              onChangeEnd: (val) async {
                final mode =
                    config.temperatureControlMode ??
                    TemperatureControlMode.mean;

                double minDistance;

                switch (mode) {
                  case TemperatureControlMode.normal:
                    minDistance = 2.0;
                    break;

                  case TemperatureControlMode.mean:
                    minDistance = 10.0;
                    break;

                  case TemperatureControlMode.balance:
                    final balanceValue = config.temperatureControlValue ?? 2.0;
                    minDistance = balanceValue * 2.0;
                    break;
                }

                if (val >= _localMinTemp + minDistance) {
                  await controller.setMaxTempThreshold(val);
                }
              },
            ),
          ),

          const Divider(color: Color(0xFF334155), height: 24),

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.ac_unit_rounded,
                    color: Color(0xFF38BDF8),
                    size: 20,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    isPersian
                        ? 'کف مجاز دما (روشن شدن هیتر):'
                        : 'Min Temp (Heater ON):',
                    style: const TextStyle(
                      fontSize: 13,
                      color: Color(0xFFCBD5E1),
                    ),
                  ),
                ],
              ),
              Text(
                '${_localMinTemp.toStringAsFixed(1)} °C',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF38BDF8),
                ),
              ),
            ],
          ),
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              activeTrackColor: const Color(0xFF38BDF8),
              inactiveTrackColor: const Color(0xFF334155),
              thumbColor: const Color(0xFF38BDF8),
              overlayColor: const Color(0xFF38BDF8).withOpacity(0.2),
            ),
            child: Slider(
              value: _localMinTemp,
              min: 0.0,
              max: 35.0,
              divisions: 70,
              onChanged: (val) {
                final mode =
                    config.temperatureControlMode ??
                    TemperatureControlMode.mean;

                double minDistance;

                switch (mode) {
                  case TemperatureControlMode.normal:
                    minDistance = 2.0;
                    break;

                  case TemperatureControlMode.mean:
                    minDistance = 10.0;
                    break;

                  case TemperatureControlMode.balance:
                    final balanceValue = config.temperatureControlValue ?? 2.0;
                    minDistance = balanceValue * 2.0;
                    break;
                }

                if (val <= _localMaxTemp - minDistance) {
                  setState(() => _localMinTemp = val);
                }
              },

              onChangeEnd: (val) async {
                final mode =
                    config.temperatureControlMode ??
                    TemperatureControlMode.mean;

                double minDistance;

                switch (mode) {
                  case TemperatureControlMode.normal:
                    minDistance = 2.0;
                    break;

                  case TemperatureControlMode.mean:
                    minDistance = 10.0;
                    break;

                  case TemperatureControlMode.balance:
                    final balanceValue = config.temperatureControlValue ?? 2.0;
                    minDistance = balanceValue * 2.0;
                    break;
                }

                if (val <= _localMaxTemp - minDistance) {
                  await controller.setMinTempThreshold(val);
                }
              },
            ),
          ),

          const Divider(color: Color(0xFF334155), height: 24),

          Row(
            children: [
              const Icon(
                Icons.tune_rounded,
                color: Color(0xFF818CF8),
                size: 18,
              ),
              const SizedBox(width: 6),
              Text(
                isPersian
                    ? 'شرایط توقف تجهیزات:'
                    : 'Equipment Shutdown Conditions:',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFFE2E8F0),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          Row(
            children: [
              _buildModeSelectorItem(
                context: context,
                title: isPersian ? 'عادی' : 'Normal',
                isSelected: currentMode == TemperatureControlMode.normal,
                onTap: () async {
                  setState(() {
                    controller.config.temperatureControlMode =
                        TemperatureControlMode.normal;
                  });

                  await controller.setTemperatureControlMode(
                    TemperatureControlMode.normal,
                  );
                },
              ),
              const SizedBox(width: 8),
              _buildModeSelectorItem(
                context: context,
                title: isPersian ? 'دمای میانی' : 'Mean Temp',
                isSelected: currentMode == TemperatureControlMode.mean,
                onTap: () async {
                  updateThreshold(10);

                  setState(() {
                    controller.config.temperatureControlMode =
                        TemperatureControlMode.mean;
                  });

                  await controller.setTemperatureControlMode(
                    TemperatureControlMode.mean,
                  );
                },
              ),
              const SizedBox(width: 8),
              _buildModeSelectorItem(
                context: context,
                title: isPersian ? 'حد تعادل' : 'Balance',
                isSelected: currentMode == TemperatureControlMode.balance,
                onTap: () async {
                  double initialBalance =
                      (controlValue >= 2.0 && controlValue <= 5.0)
                      ? controlValue
                      : 2.0;
                  setState(() {
                    controller.config.temperatureControlMode =
                        TemperatureControlMode.balance;
                  });
                  updateThreshold(initialBalance * 2);
                  await controller.setTemperatureControlMode(
                    TemperatureControlMode.balance,
                    balanceValue: initialBalance,
                  );
                },
              ),
            ],
          ),

          AnimatedCrossFade(
            duration: const Duration(milliseconds: 250),
            crossFadeState: currentMode == TemperatureControlMode.balance
                ? CrossFadeState.showSecond
                : CrossFadeState.showFirst,
            firstChild: const SizedBox.shrink(),
            secondChild: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0F172A).withOpacity(0.6),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: const Color(0xFF818CF8).withOpacity(0.2),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            isPersian ? 'میزان انحراف:' : 'Balance Offset:',
                            style: const TextStyle(
                              fontSize: 12,
                              color: Color(0xFF94A3B8),
                            ),
                          ),
                          Text(
                            '±${controlValue.toStringAsFixed(0)} °C',
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF818CF8),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [2.0, 3.0, 4.0, 5.0].map((val) {
                          final isSelected = (controlValue == val);
                          return GestureDetector(
                            onTap: () async {
                              updateThreshold(val * 2);
                              setState(() {
                                controller.config.temperatureControlValue = val;
                              });
                              await controller.setTemperatureControlMode(
                                TemperatureControlMode.balance,
                                balanceValue: val,
                              );
                            },
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 150),
                              width: 50,
                              height: 38,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? const Color(0xFF818CF8)
                                    : const Color(0xFF1E293B),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: isSelected
                                      ? const Color(0xFFA5B4FC)
                                      : Colors.white.withOpacity(0.08),
                                ),
                                boxShadow: isSelected
                                    ? [
                                        BoxShadow(
                                          color: const Color(
                                            0xFF818CF8,
                                          ).withOpacity(0.3),
                                          blurRadius: 8,
                                          offset: const Offset(0, 2),
                                        ),
                                      ]
                                    : [],
                              ),
                              child: Text(
                                '${val.toInt()}°',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                  color: isSelected
                                      ? Colors.white
                                      : const Color(0xFFCBD5E1),
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildModeSelectorItem({
    required BuildContext context,
    required String title,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 10),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: isSelected
                ? const Color(0xFF334155)
                : const Color(0xFF0F172A).withOpacity(0.5),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isSelected
                  ? const Color(0xFF818CF8)
                  : Colors.white.withOpacity(0.05),
              width: isSelected ? 1.5 : 1.0,
            ),
          ),
          child: Text(
            title,
            style: TextStyle(
              fontSize: 12,
              fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
              color: isSelected ? Colors.white : const Color(0xFF94A3B8),
            ),
          ),
        ),
      ),
    );
  }

Widget _buildLogicSummaryCard(SystemConfig config, bool isPersian) {
  final TemperatureControlMode mode =
      config.temperatureControlMode ?? TemperatureControlMode.mean;
  final double controlVal = config.temperatureControlValue ?? 2.0;

  double fanOffTemp;
  double heaterOffTemp;
  String modeDescription = '';

 
  switch (mode) {
    case TemperatureControlMode.normal:
      fanOffTemp = _localMaxTemp;
      heaterOffTemp = _localMinTemp;
      modeDescription = isPersian
          ? 'دما روی یک نقطه تنظیم می‌شود.'
          : 'Temperature is set to a single threshold.';
      break;
    case TemperatureControlMode.mean:
      final double mean = (_localMaxTemp + _localMinTemp) / 2;
      fanOffTemp = mean;
      heaterOffTemp = mean;
      modeDescription = isPersian
          ? 'دما بین یک بازه میانی نوسان می‌کند.'
          : 'Temperature fluctuates within a middle range.';
      break;
    case TemperatureControlMode.balance:
      fanOffTemp = _localMaxTemp - controlVal;
      heaterOffTemp = _localMinTemp + controlVal;
      modeDescription = isPersian
          ? 'دما در حد تعادل از یک نقطه نوسان می‌کند.'
          : 'Temperature fluctuates around a balanced point.';
      break;
  }

  final String fanText = _getDeviceRuleText(
    deviceName: isPersian ? 'فن' : 'Fan',
    onCondition: isPersian
        ? 'دمای بیشتر از ${_localMaxTemp.toStringAsFixed(1)}°C'
        : 'Temp > ${_localMaxTemp.toStringAsFixed(1)}°C',
    offCondition: isPersian
        ? 'دما کمتر از ${fanOffTemp.toStringAsFixed(1)}°C'
        : 'Temp < ${fanOffTemp.toStringAsFixed(1)}°C',
    isNormal: mode == TemperatureControlMode.normal,
    isPersian: isPersian,
  );

  final String heaterText = _getDeviceRuleText(
    deviceName: isPersian ? 'هیتر' : 'Heater',
    onCondition: isPersian
        ? 'دمای کمتر از ${_localMinTemp.toStringAsFixed(1)}°C'
        : 'Temp < ${_localMinTemp.toStringAsFixed(1)}°C',
    offCondition: isPersian
        ? 'دما بیشتر از ${heaterOffTemp.toStringAsFixed(1)}°C'
        : 'Temp > ${heaterOffTemp.toStringAsFixed(1)}°C',
    isNormal: mode == TemperatureControlMode.normal,
    isPersian: isPersian,
  );

  return Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: const Color(0xFF0F172A).withOpacity(0.6),
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: Colors.white.withOpacity(0.08)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(
              Icons.auto_awesome_rounded,
              color: Color(0xFF34D399),
              size: 20,
            ),
            const SizedBox(width: 8),
            Text(
              isPersian ? 'خلاصه عملکرد اتوماسیون' : 'Automation Overview',
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),

        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: const Color(0xFF818CF8).withOpacity(0.08),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: const Color(0xFF818CF8).withOpacity(0.2),
            ),
          ),
          child: Row(
            children: [
              const Icon(
                Icons.info_outline_rounded,
                color: Color(0xFF818CF8),
                size: 16,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  modeDescription,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    color: Color(0xFFE2E8F0),
                  ),
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 15),
        _buildDeviceCard(
          icon: Icons.toys_rounded,
          title: isPersian ? 'کنترل سیستم سرمایش' : 'Cooling',
          description: fanText,
          accentColor: const Color(0xFF38BDF8),
        ),
        const SizedBox(height: 8),
        _buildDeviceCard(
          icon: Icons.local_fire_department_rounded,
          title: isPersian ? 'کنترل سیستم گرمایش' : 'Heating',
          description: heaterText,
          accentColor: const Color(0xFFEF4444),
        ),
      ],
    ),
  );
}

  String _getDeviceRuleText({
    required String deviceName,
    required String onCondition,
    required String offCondition,
    required bool isNormal,
    required bool isPersian,
  }) {
    if (isNormal) {
      return isPersian
          ? '$deviceName با $onCondition روشن و در غیر این صورت خاموش است.'
          : '$deviceName turns ON when $onCondition, otherwise turns OFF.';
    }
    return isPersian
        ? '$deviceName با $onCondition روشن می‌شود و هنگامی که $offCondition شد خاموش می‌شود.'
        : '$deviceName turns ON when $onCondition and turns OFF when $offCondition.';
  }

  Widget _buildDeviceCard({
    required IconData icon,
    required String title,
    required String description,
    required Color accentColor,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: accentColor.withOpacity(0.06),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: accentColor.withOpacity(0.18)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: accentColor.withOpacity(0.15),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: accentColor, size: 18),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: accentColor,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  description,
                  style: const TextStyle(
                    fontSize: 11,
                    color: Color(0xFFCBD5E1),
                    height: 1.4,
                  ),
                ),
              ],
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

  Color _getModeColor(OperatingModeType mode) {
    switch (mode) {
      case OperatingModeType.greenhouse:
        return const Color.fromARGB(255, 36, 196, 97);
      case OperatingModeType.serverRoom:
        return const Color(0xFF0EA5E9);
      case OperatingModeType.home:
        return const Color(0xFFF59E0B);
      case OperatingModeType.custom:
        return const Color(0xFFA855F7);
    }
  }

  IconData _getModeIcon(OperatingModeType mode) {
    switch (mode) {
      case OperatingModeType.greenhouse:
        return Icons.eco_rounded;
      case OperatingModeType.serverRoom:
        return Icons.dns_rounded;
      case OperatingModeType.home:
        return Icons.home_rounded;
      case OperatingModeType.custom:
        return Icons.tune_rounded;
    }
  }
}
