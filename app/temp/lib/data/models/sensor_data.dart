class SensorData {
  final double temperature;
  final double humidity;
  final DateTime timestamp;

  SensorData({
    required this.temperature,
    required this.humidity,
    DateTime? timestamp,
  }) : timestamp = timestamp ?? DateTime.now();

  factory SensorData.fromJson(Map<String, dynamic> json) {
    return SensorData(
      temperature: double.tryParse(json['temperature'].toString()) ?? 0.0,
      humidity: double.tryParse(json['humidity'].toString()) ?? 0.0,
      timestamp: json['timestamp'] != null
          ? DateTime.tryParse(json['timestamp'].toString())?.toLocal()
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() => {
    'temperature': temperature,
    'humidity': humidity,
    'timestamp': timestamp.toIso8601String(),
  };
}
