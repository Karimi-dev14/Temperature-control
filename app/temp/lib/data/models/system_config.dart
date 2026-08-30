import 'package:temp/data/models/alarm_sounds.dart';
import '../../core/constants/app_constants.dart';
import 'operating_mode.dart';

enum AlarmType { phoneOnly, hardwareOnly, both, none, manual }

enum AlarmTriggerMode { coolerOnly, heaterOnly, both }

class SystemConfig {
  bool isAutoMode;
  OperatingModeType selectedMode;
  AlarmType alarmType;
  AlarmTriggerMode alarmTrigger;

  double maxTempThreshold;
  double minTempThreshold;

  int clientFetchIntervalSeconds;
  int sim800SendIntervalSeconds;

  AlarmSound alarmSound;
  String serverUrl;
  String languageCode;

  TemperatureControlMode? temperatureControlMode;
  double? temperatureControlValue;

  SystemConfig({
    this.isAutoMode = true,
    this.selectedMode = OperatingModeType.custom,
    this.alarmType = AlarmType.both,
    this.alarmTrigger = AlarmTriggerMode.both,
    this.maxTempThreshold = AppConstants.defaultMaxTemp,
    this.minTempThreshold = AppConstants.defaultMinTemp,
    this.clientFetchIntervalSeconds = AppConstants.defaulfetchIntervalSeconds,
    this.sim800SendIntervalSeconds = AppConstants.defaultSim800IntervalSeconds,
    this.alarmSound = AlarmSound.bibbib,
    this.serverUrl = AppConstants.defaultHost,
    this.languageCode = AppConstants.defaullanguageCode,
    this.temperatureControlMode = TemperatureControlMode.mean,
    this.temperatureControlValue = AppConstants.defaulttemperatureControlValue,
  });

  Map<String, dynamic> toJson() => {
    'isAutoMode': isAutoMode,
    'selectedMode': selectedMode.name,
    'alarmType': alarmType.name,
    'alarmTrigger': alarmTrigger.name,
    'maxTempThreshold': maxTempThreshold,
    'minTempThreshold': minTempThreshold,
    'clientFetchIntervalSeconds': clientFetchIntervalSeconds,
    'sim800SendIntervalSeconds': sim800SendIntervalSeconds,
    'alarmSoundFile': alarmSound.path,
    'serverUrl': serverUrl,
    'languageCode': languageCode,
    'temperature_control_mode': temperatureControlMode?.name ?? 'mean',
    'temperature_control_value': temperatureControlValue ?? 0.0,
  };

  factory SystemConfig.fromJson(Map<String, dynamic> json) {
    return SystemConfig(
      isAutoMode: json['isAutoMode'] ?? true,

      selectedMode: OperatingModeType.values.firstWhere(
        (e) => e.name == json['selectedMode'],
        orElse: () => OperatingModeType.custom,
      ),

      alarmType: AlarmType.values.firstWhere(
        (e) => e.name == json['alarmType'],
        orElse: () => AlarmType.both,
      ),

      alarmTrigger: AlarmTriggerMode.values.firstWhere(
        (e) => e.name == json['alarmTrigger'],
        orElse: () => AlarmTriggerMode.both,
      ),

      maxTempThreshold:
          (json['maxTempThreshold'] ?? AppConstants.defaultMaxTemp).toDouble(),

      minTempThreshold:
          (json['minTempThreshold'] ?? AppConstants.defaultMinTemp).toDouble(),

      clientFetchIntervalSeconds:
          json['clientFetchIntervalSeconds'] ??
          AppConstants.defaulfetchIntervalSeconds,

      sim800SendIntervalSeconds:
          json['sim800SendIntervalSeconds'] ??
          AppConstants.defaultSim800IntervalSeconds,

      alarmSound: AlarmSound.values.firstWhere(
        (e) => e.path == json['alarmSoundFile'],
        orElse: () => AppConstants.defaultAlarmSound,
      ),

      serverUrl: json['serverUrl'] ?? AppConstants.defaultHost,

      languageCode: json['languageCode'] ?? AppConstants.defaullanguageCode,

      temperatureControlMode: TemperatureControlMode.fromString(
        json['temperature_control_mode'] as String?,
      ),
      temperatureControlValue:
          (json['temperature_control_value'] as num?)?.toDouble() ?? 0.0,
    );
  }

  SystemConfig copyWith({
    bool? isAutoMode,
    OperatingModeType? selectedMode,
    AlarmType? alarmType,
    AlarmTriggerMode? alarmTrigger,
    double? maxTempThreshold,
    double? minTempThreshold,
    int? clientFetchIntervalSeconds,
    int? sim800SendIntervalSeconds,
    AlarmSound? alarmSound,
    String? serverUrl,
    String? languageCode,
    TemperatureControlMode? temperatureControlMode,
    double? temperatureControlValue,
  }) {
    return SystemConfig(
      isAutoMode: isAutoMode ?? this.isAutoMode,
      selectedMode: selectedMode ?? this.selectedMode,
      alarmType: alarmType ?? this.alarmType,
      alarmTrigger: alarmTrigger ?? this.alarmTrigger,
      maxTempThreshold: maxTempThreshold ?? this.maxTempThreshold,
      minTempThreshold: minTempThreshold ?? this.minTempThreshold,
      clientFetchIntervalSeconds:
          clientFetchIntervalSeconds ?? this.clientFetchIntervalSeconds,
      sim800SendIntervalSeconds:
          sim800SendIntervalSeconds ?? this.sim800SendIntervalSeconds,
      alarmSound: alarmSound ?? this.alarmSound,
      serverUrl: serverUrl ?? this.serverUrl,
      languageCode: languageCode ?? this.languageCode,
      temperatureControlMode:
          temperatureControlMode ?? this.temperatureControlMode,
      temperatureControlValue:
          temperatureControlValue ?? this.temperatureControlValue,
    );
  }
}
