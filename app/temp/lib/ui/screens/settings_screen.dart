import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:audioplayers/audioplayers.dart';

import 'package:temp/core/constants/app_constants.dart';
import 'package:temp/data/models/alarm_sounds.dart';
import 'package:temp/ui/widgets/snackbar.dart';
import '../../logic/climate_controller.dart';
import '../../data/models/system_config.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => SettingsScreenState();
}

class SettingsScreenState extends State<SettingsScreen> {
  final TextEditingController _urlController = TextEditingController();

  late double _clientInterval;
  late double _sim800Interval;
  late AlarmType _alarmType;
  late AlarmTriggerMode _alarmTrigger;
  late AlarmSound _alarmSound;
  late String _languageCode;

  final AudioPlayer _audioPlayer = AudioPlayer();
  bool _isPlaying = false;
  bool _isFormInitialized = false;

  @override
  void initState() {
    super.initState();
    _audioPlayer.onPlayerComplete.listen((_) {
      if (mounted) setState(() => _isPlaying = false);
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final controller = context.watch<ClimateController>();

    if (!controller.isLoading && !_isFormInitialized) {
      _syncFormWithConfig(controller.config);
      _isFormInitialized = true;
    }
  }

  void _syncFormWithConfig(SystemConfig config) {
    _urlController.text = config.serverUrl;
    _clientInterval = config.clientFetchIntervalSeconds.toDouble();
    _sim800Interval = config.sim800SendIntervalSeconds.toDouble();
    _alarmType = config.alarmType;
    _alarmTrigger = config.alarmTrigger;
    _alarmSound = config.alarmSound;
    _languageCode = config.languageCode;
  }

  void refreshFromController() {
    final controller = context.read<ClimateController>();

    if (!controller.isLoading) {
      setState(() {
        _syncFormWithConfig(controller.config);
      });
    }
  }

  @override
  void dispose() {
    _audioPlayer.dispose();
    _urlController.dispose();
    super.dispose();
  }

  Future<void> _togglePlaySound() async {
    if (_isPlaying) {
      await _audioPlayer.stop();
      setState(() => _isPlaying = false);
    } else {
      await _audioPlayer.stop();
      await _audioPlayer.play(AssetSource(_alarmSound.path));
      setState(() => _isPlaying = true);
    }
  }

  void _saveSettings(BuildContext context) {
    final controller = context.read<ClimateController>();

    final updatedConfig = controller.config.copyWith(
      serverUrl: _urlController.text.trim(),
      clientFetchIntervalSeconds: _clientInterval.toInt(),
      sim800SendIntervalSeconds: _sim800Interval.toInt(),
      alarmType: _alarmType,
      alarmTrigger: _alarmTrigger,
      alarmSound: _alarmSound,
      languageCode: _languageCode,
    );

    controller.updateConfig(updatedConfig);

    showModernNotification(
      context,
      messageFa: 'تنظیمات با موفقیت ذخیره و اعمال شد.',
      messageEn: 'Settings saved successfully.',
      isPersian: _languageCode == 'fa',
    );
  }

  void _resetToDefaults(BuildContext context) {
    final controller = context.read<ClimateController>();
    final defaultConfig = SystemConfig();

    setState(() {
      _syncFormWithConfig(defaultConfig);
    });

    controller.updateConfig(defaultConfig);

    showModernNotification(
      context,
      messageFa: 'تنظیمات به حالت پیش‌فرض بازگشت.',
      messageEn: 'Reset to default settings.',
      type: NotificationType.info,
      isPersian: _languageCode == 'fa',
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<ClimateController>();

    if (controller.isLoading && !_isFormInitialized) {
      return const Center(
        child: CircularProgressIndicator(color: Color(0xFF38BDF8)),
      );
    }

    final isPersian = controller.config.languageCode == 'fa';

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 15, 20, 120),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeader(isPersian),
          const SizedBox(height: 20),
          _buildLanguageCard(controller, isPersian),
          const SizedBox(height: 20),
          _buildAlarmCard(isPersian),
          const SizedBox(height: 24),
          _buildNetworkCard(isPersian),
          const SizedBox(height: 20),
          _buildActionButtons(context, isPersian),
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
              isPersian ? 'تنظیمات سیستم' : 'System Settings',
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              isPersian
                  ? 'تنظیمات نمایش، سرور و هشدارها'
                  : 'Manage server, alarms, and app Display',
              style: const TextStyle(fontSize: 12, color: Color(0xFF94A3B8)),
            ),
          ],
        ),
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: const Color(0xFF0EA5E9).withOpacity(0.15),
            shape: BoxShape.circle,
            border: Border.all(color: const Color(0xFF0EA5E9).withOpacity(0.4)),
          ),
          child: const Icon(
            Icons.settings_suggest_rounded,
            color: Color(0xFF38BDF8),
            size: 26,
          ),
        ),
      ],
    );
  }

  Widget _buildLanguageCard(ClimateController controller, bool isPersian) {
    return _buildSectionCard(
      title: isPersian ? 'زبان برنامه' : 'App Language',
      icon: Icons.language_rounded,
      iconColor: const Color(0xFF38BDF8),
      child: Row(
        children: [
          Expanded(
            child: _buildLanguageOption(
              label: 'فارسی',
              code: 'fa',
              isSelected: _languageCode == 'fa',
              onTap: () {
                setState(() => _languageCode = 'fa');
                controller.setLanguage('fa');
              },
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _buildLanguageOption(
              label: 'English',
              code: 'en',
              isSelected: _languageCode == 'en',
              onTap: () {
                setState(() => _languageCode = 'en');
                controller.setLanguage('en');
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLanguageOption({
    required String label,
    required String code,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
        decoration: BoxDecoration(
          color: isSelected
              ? const Color(0xFF0EA5E9).withOpacity(0.2)
              : Colors.white.withOpacity(0.04),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected
                ? const Color(0xFF38BDF8)
                : Colors.white.withOpacity(0.1),
            width: isSelected ? 1.5 : 1,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              isSelected
                  ? Icons.radio_button_checked_rounded
                  : Icons.radio_button_off_rounded,
              size: 18,
              color: isSelected
                  ? const Color(0xFF38BDF8)
                  : const Color(0xFF64748B),
            ),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                color: isSelected ? Colors.white : const Color(0xFF94A3B8),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNetworkCard(bool isPersian) {
    return _buildSectionCard(
      title: isPersian ? 'سرور و ارتباطات' : 'Server & Network',
      icon: Icons.cloud_sync_rounded,
      iconColor: const Color(0xFF10B981),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            isPersian ? 'آدرس وب‌سرور (URL):' : 'Web Server URL:',
            style: const TextStyle(fontSize: 12, color: Color(0xFF94A3B8)),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _urlController,
            style: const TextStyle(color: Colors.white, fontSize: 13),
            decoration: InputDecoration(
              filled: true,
              fillColor: const Color(0xFF0F172A).withOpacity(0.6),
              hintText: AppConstants.defaultHost,
              hintStyle: const TextStyle(
                color: Color(0xFF64748B),
                fontSize: 12,
              ),
              prefixIcon: const Icon(
                Icons.link_rounded,
                color: Color(0xFF0EA5E9),
                size: 20,
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 12,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide(color: Colors.white.withOpacity(0.1)),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide(color: Colors.white.withOpacity(0.1)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: const BorderSide(color: Color(0xFF0EA5E9)),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                isPersian ? 'بازه بروزرسانی اپلیکیشن:' : 'App Refresh Rate:',
                style: const TextStyle(fontSize: 12, color: Color(0xFFCBD5E1)),
              ),
              Text(
                '${_clientInterval.toInt()} ${isPersian ? "ثانیه" : "sec"}',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF10B981),
                ),
              ),
            ],
          ),
          Slider(
            value: _clientInterval,
            min: 4,
            max: 60,
            divisions: 57,
            activeColor: const Color(0xFF10B981),
            inactiveColor: const Color(0xFF334155),
            onChanged: (val) => setState(() => _clientInterval = val),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                isPersian
                    ? 'بازه ارسال داده دستگاه (SIM800):'
                    : 'SIM800 Send Interval:',
                style: const TextStyle(fontSize: 12, color: Color(0xFFCBD5E1)),
              ),
              Text(
                '${_sim800Interval.toInt()} ${isPersian ? "ثانیه" : "sec"}',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF38BDF8),
                ),
              ),
            ],
          ),
          Slider(
            value: _sim800Interval,
            min: 15,
            max: 240,
            divisions: 210,
            activeColor: const Color(0xFF38BDF8),
            inactiveColor: const Color(0xFF334155),
            onChanged: (val) => setState(() => _sim800Interval = val),
          ),
        ],
      ),
    );
  }

  Widget _buildAlarmCard(bool isPersian) {
    return _buildSectionCard(
      title: isPersian ? 'تنظیمات هشدارها' : 'Alarm Settings',
      icon: Icons.notifications_active_rounded,
      iconColor: const Color(0xFFEF4444),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            isPersian ? 'نوع فعال‌سازی هشدار:' : 'Alarm Activation Type:',
            style: const TextStyle(fontSize: 12, color: Color(0xFF94A3B8)),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _buildAlarmTypeChip(
                AlarmType.both,
                isPersian ? 'اپلیکیشن و دستگاه' : 'Application and device',
              ),
              _buildAlarmTypeChip(
                AlarmType.phoneOnly,
                isPersian ? 'فقط اپلیکیشن' : 'Application Only',
              ),
              _buildAlarmTypeChip(
                AlarmType.hardwareOnly,
                isPersian ? 'فقط سخت‌افزار' : 'Buzzer Only',
              ),
              _buildAlarmTypeChip(
                AlarmType.manual,
                isPersian ? 'کنترل دستی' : 'Manual',
              ),
              _buildAlarmTypeChip(
                AlarmType.none,
                isPersian ? 'غیرفعال' : 'Disabled',
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            isPersian ? 'انتخاب حساسیت هشدار:' : 'Alarm Trigger Condition:',
            style: const TextStyle(fontSize: 12, color: Color(0xFF94A3B8)),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _buildAlarmTriggerChip(
                AlarmTriggerMode.both,
                isPersian ? 'افزایش و کاهش دما' : 'High & Low',
              ),
              _buildAlarmTriggerChip(
                AlarmTriggerMode.coolerOnly,
                isPersian ? 'افزایش دما' : 'High Temp',
              ),
              _buildAlarmTriggerChip(
                AlarmTriggerMode.heaterOnly,
                isPersian ? 'کاهش دما' : 'Low Temp',
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            isPersian ? 'زنگ هشدار اپلیکیشن:' : 'App Alarm Sound:',
            style: const TextStyle(fontSize: 12, color: Color(0xFF94A3B8)),
          ),
          const SizedBox(height: 8),

          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: const Color(0xFF0F172A).withOpacity(0.7),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white.withOpacity(0.1)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<AlarmSound>(
                      value: _alarmSound,
                      isExpanded: true,
                      dropdownColor: const Color(0xFF1E293B),
                      borderRadius: BorderRadius.circular(16),
                      icon: const Icon(
                        Icons.keyboard_arrow_down_rounded,
                        color: Color(0xFF38BDF8),
                      ),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                      items: AlarmSound.values.map((sound) {
                        final isSelected = sound == _alarmSound;
                        return DropdownMenuItem<AlarmSound>(
                          value: sound,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? const Color(0xFF38BDF8).withOpacity(0.15)
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.music_note_rounded,
                                  size: 16,
                                  color: isSelected
                                      ? const Color(0xFF38BDF8)
                                      : const Color(0xFF64748B),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  sound.title,
                                  style: TextStyle(
                                    color: isSelected
                                        ? const Color(0xFF38BDF8)
                                        : Colors.white,
                                    fontWeight: isSelected
                                        ? FontWeight.bold
                                        : FontWeight.normal,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      }).toList(),
                      onChanged: (val) async {
                        if (val != null) {
                          if (_isPlaying) await _audioPlayer.stop();
                          setState(() {
                            _alarmSound = val;
                            _isPlaying = false;
                          });
                        }
                      },
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                IconButton(
                  constraints: const BoxConstraints(),
                  padding: const EdgeInsets.all(8),
                  icon: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 200),
                    child: Icon(
                      _isPlaying
                          ? Icons.pause_circle_filled_rounded
                          : Icons.play_circle_fill_rounded,
                      key: ValueKey<bool>(_isPlaying),
                      color: _isPlaying
                          ? const Color(0xFFEF4444)
                          : const Color(0xFF38BDF8),
                      size: 26,
                    ),
                  ),
                  onPressed: _togglePlaySound,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAlarmTriggerChip(AlarmTriggerMode mode, String label) {
    final isSelected = _alarmTrigger == mode;
    return ChoiceChip(
      label: Text(label),
      selected: isSelected,
      selectedColor: const Color(0xFF0EA5E9).withOpacity(0.25),
      backgroundColor: Colors.white.withOpacity(0.04),
      side: BorderSide(
        color: isSelected
            ? const Color(0xFF38BDF8)
            : Colors.white.withOpacity(0.1),
      ),
      labelStyle: TextStyle(
        fontSize: 11,
        color: isSelected ? Colors.white : const Color(0xFF94A3B8),
        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
      ),
      onSelected: (_) => setState(() => _alarmTrigger = mode),
    );
  }

  Widget _buildAlarmTypeChip(AlarmType type, String label) {
    final isSelected = _alarmType == type;
    return ChoiceChip(
      label: Text(label),
      selected: isSelected,
      selectedColor: const Color(0xFFEF4444).withOpacity(0.25),
      backgroundColor: Colors.white.withOpacity(0.04),
      side: BorderSide(
        color: isSelected
            ? const Color(0xFFEF4444)
            : Colors.white.withOpacity(0.1),
      ),
      labelStyle: TextStyle(
        fontSize: 11,
        color: isSelected ? Colors.white : const Color(0xFF94A3B8),
        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
      ),
      onSelected: (_) => setState(() => _alarmType = type),
    );
  }

  Widget _buildSectionCard({
    required String title,
    required IconData icon,
    required Color iconColor,
    required Widget child,
  }) {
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
            children: [
              Icon(icon, color: iconColor, size: 22),
              const SizedBox(width: 10),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          child,
        ],
      ),
    );
  }

  Widget _buildActionButtons(BuildContext context, bool isPersian) {
    return Column(
      children: [
        SizedBox(
          width: double.infinity,
          height: 52,
          child: ElevatedButton(
            onPressed: () => _saveSettings(context),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color.fromARGB(117, 38, 160, 230),
              side: BorderSide(
                color: const Color.fromARGB(
                  255,
                  160,
                  233,
                  255,
                ).withOpacity(0.5),
              ),
              foregroundColor: Colors.white,
              elevation: 4,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.save_rounded, size: 20),
                const SizedBox(width: 8),
                Text(
                  isPersian ? 'ذخیره و اعمال تنظیمات' : 'Save & Apply Settings',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          height: 48,
          child: OutlinedButton(
            onPressed: () => _resetToDefaults(context),
            style: OutlinedButton.styleFrom(
              backgroundColor: const Color.fromARGB(82, 47, 68, 78),
              foregroundColor: const Color(0xFF94A3B8),
              side: BorderSide(color: Colors.white.withOpacity(0.3)),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.restart_alt_rounded, size: 18),
                const SizedBox(width: 8),
                Text(
                  isPersian ? 'بازنشانی تنظیمات پیش‌فرض' : 'Reset to Defaults',
                  style: const TextStyle(fontSize: 13),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
