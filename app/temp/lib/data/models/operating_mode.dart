enum OperatingModeType { custom, greenhouse, serverRoom, home }

enum TemperatureControlMode {
  normal,
  mean,
  balance;

  static TemperatureControlMode fromString(String? value) {
    if (value == null) return TemperatureControlMode.mean;
    return TemperatureControlMode.values.firstWhere(
      (e) => e.name.toLowerCase() == value.toLowerCase(),
      orElse: () => TemperatureControlMode.mean,
    );
  }

  String toJson() => name;
}

class OperatingModePreset {
  final OperatingModeType type;
  final double maxTempThreshold;
  final double minTempThreshold;

  const OperatingModePreset({
    required this.type,
    required this.maxTempThreshold,
    required this.minTempThreshold,
  });

  static const Map<OperatingModeType, OperatingModePreset> presets = {
    OperatingModeType.greenhouse: OperatingModePreset(
      type: OperatingModeType.greenhouse,
      maxTempThreshold: 26.0,
      minTempThreshold: 18.0,
    ),
    OperatingModeType.serverRoom: OperatingModePreset(
      type: OperatingModeType.serverRoom,
      maxTempThreshold: 22.0,
      minTempThreshold: 15.0,
    ),
    OperatingModeType.home: OperatingModePreset(
      type: OperatingModeType.home,
      maxTempThreshold: 28.0,
      minTempThreshold: 20.0,
    ),
  };

  static OperatingModePreset? getPreset(OperatingModeType type) {
    return presets[type];
  }
}
