import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:temp/data/services/native_notification_service.dart';

import '../data/models/sensor_data.dart';
import '../data/models/relay_state.dart';
import '../data/models/system_config.dart';
import '../data/models/operating_mode.dart';
import '../data/services/api_service.dart';
import '../data/services/storage_service.dart';

class ClimateController extends ChangeNotifier {
  late ApiService _apiService;
  final StorageService _storageService = StorageService();
  final AudioPlayer _audioPlayer = AudioPlayer();

  SensorData? _currentSensorData;
  RelayState _relayState = RelayState();
  SystemConfig _config = SystemConfig();

  bool _isLoading = true;
  bool _isServerConnected = false;
  bool _isHardwareConnected = false;
  bool _isAlarmPlaying = false;
  Timer? _fetchTimer;

  List<SensorData> _logs = [];
  bool _isLoadingLogs = false;
  bool _hasMoreLogs = true;
  static const int _logsPageSize = 50;

  bool _isLogPageRunning = false;

  OperatingModeType? _pendingOperatingMode;
  bool _isSyncingOperatingMode = false;

  // Getters
  SensorData? get sensorData => _currentSensorData;
  RelayState get relayState => _relayState;
  SystemConfig get config => _config;
  bool get isLoading => _isLoading;
  bool get isServerConnected => _isServerConnected;
  bool get isHardwareConnected => _isHardwareConnected;
  bool get isAlarmPlaying => _isAlarmPlaying;
  List<SensorData> get logs => _logs;
  bool get isLoadingLogs => _isLoadingLogs;
  bool get hasMoreLogs => _hasMoreLogs;
  bool get isLogPageRunning => _isLogPageRunning;

  void setLogPageRunning(bool value) {
    _isLogPageRunning = value;
  }

  ClimateController() {
    _init();
  }

  Future<void> _init() async {
    try {
      _isLoading = true;
      notifyListeners();

      _config = await _storageService.loadConfig();
      _apiService = ApiService(baseUrl: _config.serverUrl);
      await _requestNotificationPermission();

      // await _syncControlConfigToServer();
      await _fetchAndUpdateData();
      await fetchInitialLogs();

      startFetchingData();
    } catch (e) {
      debugPrint('[!] Error during ClimateController init: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void startFetchingData() {
    _fetchTimer?.cancel();
    _fetchTimer = Timer.periodic(
      Duration(seconds: _config.clientFetchIntervalSeconds),
      (_) => _fetchAndUpdateData(),
    );
  }

  Future<void> refreshData() async {
    await _fetchAndUpdateData();
  }

  Future<void> _requestNotificationPermission() async {}

  Future<void> _fetchAndUpdateData() async {
    try {
      final fullData = await _apiService.fetchLatestFullData();

      if (fullData != null) {
        _isServerConnected = true;

        if (fullData.containsKey('hardware') && fullData['hardware'] != null) {
          _isHardwareConnected = fullData['hardware']['status'] == "online";
        } else {
          _isHardwareConnected = false;
        }

        if (fullData.containsKey('sensor') && fullData['sensor'] != null) {
          _currentSensorData = SensorData.fromJson(fullData['sensor']);
        }

        if (fullData.containsKey('relays') && fullData['relays'] != null) {
          _relayState = RelayState.fromJson(fullData['relays']);
        }

        if (fullData.containsKey('config') && fullData['config'] != null) {
          _updateUIConfig(fullData['config'] as Map<String, dynamic>);
        }

        if (fullData.containsKey('interval') && fullData['interval'] != null) {
          _config.sim800SendIntervalSeconds = fullData['interval'] as int;
        }

        _evaluatePhoneAlarmStatus();
        await _syncNativeNotification();
        _updateLogsWithLatest(_currentSensorData!);
      } else {
        _isServerConnected = false;
        _isHardwareConnected = false;
        _stopPhoneAlarm();
      }
    } catch (e) {
      debugPrint('[!] Error in _fetchAndUpdateData: $e');
      _isServerConnected = false;
      _isHardwareConnected = false;
    }

    notifyListeners();
  }

  void _updateUIConfig(serverConfig) {
    _config = _config.copyWith(
      isAutoMode: serverConfig.containsKey('is_auto_mode')
          ? serverConfig['is_auto_mode']
          : null,

      alarmType: serverConfig.containsKey('alarm_type')
          ? AlarmType.values.firstWhere(
              (e) => e.name == serverConfig['alarm_type'],
              orElse: () => _config.alarmType,
            )
          : null,

      alarmTrigger: serverConfig.containsKey('alarm_trigger')
          ? AlarmTriggerMode.values.firstWhere(
              (e) => e.name == serverConfig['alarm_trigger'],
              orElse: () => _config.alarmTrigger,
            )
          : null,

      maxTempThreshold: serverConfig.containsKey('max_temp')
          ? (serverConfig['max_temp'] as num?)?.toDouble()
          : null,

      minTempThreshold: serverConfig.containsKey('min_temp')
          ? (serverConfig['min_temp'] as num?)?.toDouble()
          : null,

      temperatureControlMode:
          serverConfig.containsKey('temperature_control_mode')
          ? TemperatureControlMode.fromString(
              serverConfig['temperature_control_mode'] as String?,
            )
          : null,

      temperatureControlValue:
          serverConfig.containsKey('temperature_control_value')
          ? (serverConfig['temperature_control_value'] as num?)?.toDouble()
          : null,
    );
  }

  Future<void> _syncNativeNotification() async {
    if (_isHardwareConnected && _currentSensorData != null) {
      await NativeNotificationService.updateLiveStatus(
        temp: _currentSensorData!.temperature.toStringAsFixed(1),
        humidity: _currentSensorData!.humidity.toStringAsFixed(1),
        isHardwareConnected: true,
        isAlarm: _isAlarmPlaying,
      );
    } else {
      await NativeNotificationService.updateLiveStatus(
        temp: '--',
        humidity: '--',
        isHardwareConnected: false,
        isAlarm: false,
      );
    }
  }

  void _evaluatePhoneAlarmStatus() {
    if (_currentSensorData == null || !_isHardwareConnected) {
      _stopPhoneAlarm();
      return;
    }

    final bool allowsPhoneAlarm =
        _config.alarmType == AlarmType.phoneOnly ||
        _config.alarmType == AlarmType.both;

    if (!allowsPhoneAlarm) {
      _stopPhoneAlarm();
      return;
    }

    final double temp = _currentSensorData!.temperature;
    final bool isHighTemp = temp > _config.maxTempThreshold;
    final bool isLowTemp = temp < _config.minTempThreshold;

    bool shouldTriggerAlarm = false;

    switch (_config.alarmTrigger) {
      case AlarmTriggerMode.coolerOnly:
        shouldTriggerAlarm = isHighTemp;
        break;
      case AlarmTriggerMode.heaterOnly:
        shouldTriggerAlarm = isLowTemp;
        break;
      case AlarmTriggerMode.both:
        shouldTriggerAlarm = isHighTemp || isLowTemp;
        break;
    }

    if (shouldTriggerAlarm) {
      _startPhoneAlarm();
    } else {
      _stopPhoneAlarm();
    }
  }

  void _updateLogsWithLatest(SensorData newLog) {
    if (_logs.isEmpty || !_isLogPageRunning) return;

    final latestLog = _logs.first;

    if (latestLog.timestamp != newLog.timestamp) {
      _logs.insert(0, newLog);

      if (_logs.length > _logsPageSize) {
        _logs.removeLast();
      }

      notifyListeners();
    }
  }

  Future<void> fetchInitialLogs() async {
    _isLoadingLogs = true;
    _hasMoreLogs = true;
    _logs.clear();
    notifyListeners();

    try {
      final fetchedLogs = await _apiService.fetchLogs(
        offset: 0,
        limit: _logsPageSize,
      );

      _logs = fetchedLogs;
      if (fetchedLogs.length < _logsPageSize) {
        _hasMoreLogs = false;
      }
    } catch (e) {
      debugPrint('[!] Error fetching initial logs: $e');
    } finally {
      _isLoadingLogs = false;
      notifyListeners();
    }
  }

  Future<void> loadMoreLogs() async {
    if (_isLoadingLogs || !_hasMoreLogs) return;

    _isLoadingLogs = true;
    notifyListeners();

    try {
      final newLogs = await _apiService.fetchLogs(
        offset: _logs.length,
        limit: _logsPageSize,
      );

      if (newLogs.isEmpty) {
        _hasMoreLogs = false;
      } else {
        _logs.addAll(newLogs);
        if (newLogs.length < _logsPageSize) {
          _hasMoreLogs = false;
        }
      }
    } catch (e) {
      debugPrint('[!] Error loading more logs: $e');
    } finally {
      _isLoadingLogs = false;
      notifyListeners();
    }
  }

  Future<void> _startPhoneAlarm() async {
    if (!_isAlarmPlaying) {
      try {
        _isAlarmPlaying = true;
        await _audioPlayer.play(AssetSource(_config.alarmSound.path));
        _audioPlayer.setReleaseMode(ReleaseMode.loop);
      } catch (e) {
        debugPrint("[!] Error playing alarm audio: $e");
      }
    }
  }

  Future<void> _stopPhoneAlarm() async {
    if (_isAlarmPlaying) {
      _isAlarmPlaying = false;
      await _audioPlayer.stop();
    }
  }

  Future<void> toggleAutoMode(bool isAuto) async {
    _config.isAutoMode = isAuto;
    await _storageService.saveConfig(_config);
    notifyListeners();
    await _syncControlConfigToServer();
  }

  Future<void> setOperatingMode(OperatingModeType mode) async {
    _pendingOperatingMode = mode;
    if (_isSyncingOperatingMode) return;

    _isSyncingOperatingMode = true;
    try {
      while (_pendingOperatingMode != null) {
        final selectedMode = _pendingOperatingMode;
        _pendingOperatingMode = null;

        if (selectedMode == null) continue;
        _config.selectedMode = selectedMode;

        if (selectedMode != OperatingModeType.custom) {
          final preset = OperatingModePreset.presets[selectedMode];

          if (preset != null) {
            _config.maxTempThreshold = preset.maxTempThreshold;
            _config.minTempThreshold = preset.minTempThreshold;

            _config.temperatureControlMode = TemperatureControlMode.mean;
            _config.temperatureControlValue =
                (preset.maxTempThreshold + preset.minTempThreshold) / 2;
          }
        }

        _config.isAutoMode = true;
        await updateConfig(_config);
      }
    } finally {
      _isSyncingOperatingMode = false;
    }
  }

  Future<void> setTemperatureControlMode(
    TemperatureControlMode mode, {
    double? balanceValue,
  }) async {
    _config.temperatureControlMode = mode;
    _config.selectedMode = OperatingModeType.custom;

    switch (mode) {
      case TemperatureControlMode.normal:
        _config.temperatureControlValue = 0.0;
        break;

      case TemperatureControlMode.mean:
        _config.temperatureControlValue =
            (_config.maxTempThreshold + _config.minTempThreshold) / 2.0;
        break;

      case TemperatureControlMode.balance:
        _config.temperatureControlValue = balanceValue ?? 2.0;
        break;
    }

    await updateConfig(_config);
  }

  Future<void> setMaxTempThreshold(double value) async {
    _config.maxTempThreshold = value;
    _config.selectedMode = OperatingModeType.custom;

    await updateConfig(_config);
    notifyListeners();
  }

  Future<void> setMinTempThreshold(double value) async {
    _config.minTempThreshold = value;
    _config.selectedMode = OperatingModeType.custom;

    await updateConfig(_config);
    notifyListeners();
  }

  Future<void> toggleRelay({
    required String relayName,
    required bool value,
  }) async {
    switch (relayName) {
      case 'fan':
        _relayState = _relayState.copyWith(fan: value);
        _config.isAutoMode = false;
        break;

      case 'heater':
        _relayState = _relayState.copyWith(heater: value);
        _config.isAutoMode = false;
        break;

      case 'humidifier':
        _relayState = _relayState.copyWith(humidifier: value);
        break;

      case 'alarm':
        _relayState = _relayState.copyWith(alarm: value);
        _config.alarmType = AlarmType.manual;
        break;
    }

    notifyListeners();
    if (relayName != 'humidifier') {
      await _storageService.saveConfig(_config);
      await _syncControlConfigToServer();
    }
    await _apiService.sendRelayState(_relayState);
  }

  Future<void> setLanguage(String languageCode) async {
    if (_config.languageCode == languageCode) return;
    _config.languageCode = languageCode;
    await _storageService.saveConfig(_config);
    notifyListeners();
  }

  Future<void> updateConfig(SystemConfig newConfig) async {
    bool fetchIntervalChanged =
        _config.clientFetchIntervalSeconds !=
        newConfig.clientFetchIntervalSeconds;
    bool sim800IntervalChanged =
        _config.sim800SendIntervalSeconds !=
        newConfig.sim800SendIntervalSeconds;
    bool urlChanged = _config.serverUrl != newConfig.serverUrl;

    _config = newConfig;

    if (urlChanged) {
      _apiService = ApiService(baseUrl: _config.serverUrl);
    }

    await _storageService.saveConfig(_config);
    await _syncControlConfigToServer();

    if (sim800IntervalChanged) {
      _syncSim800Interval();
    }

    if (fetchIntervalChanged) {
      startFetchingData();
    }

    notifyListeners();
  }

  Future<void> _syncControlConfigToServer() async {
    await _apiService.sendControlConfig(
      isAutoMode: _config.isAutoMode,
      maxTempThreshold: _config.maxTempThreshold,
      minTempThreshold: _config.minTempThreshold,
      alarmType: _config.alarmType.name,
      alarmTrigger: _config.alarmTrigger.name,
      temperatureControlMode:
          (_config.temperatureControlMode ?? TemperatureControlMode.mean).name,
      temperatureControlValue: _config.temperatureControlValue ?? 0.0,
    );
  }

  Future<void> _syncSim800Interval() async {
    await _apiService.sendSim800Interval(_config.sim800SendIntervalSeconds);
  }

  @override
  void dispose() {
    _fetchTimer?.cancel();
    _audioPlayer.dispose();
    super.dispose();
  }
}
