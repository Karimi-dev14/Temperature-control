import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/sensor_data.dart';
import '../models/relay_state.dart';

class ApiService {
  final String baseUrl;

  ApiService({required this.baseUrl});

  Future<Map<String, dynamic>?> fetchLatestFullData() async {
    try {
      final response = await http
          .get(Uri.parse('$baseUrl/api/latest-data'))
          .timeout(const Duration(seconds: 5));

      if (response.statusCode == 200) {
        return json.decode(response.body) as Map<String, dynamic>;
      } else {
        print(
          '[!] Server error fetchLatestFullData: Code ${response.statusCode}',
        );
      }
    } catch (e) {
      print('[!] Error fetching latest combined data: $e');
    }
    return null;
  }

  Future<SensorData?> fetchSensorData() async {
    try {
      final response = await http
          .get(Uri.parse('$baseUrl/view'))
          .timeout(const Duration(seconds: 5));

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return SensorData.fromJson(data);
      }
      
    } catch (e) {
      print('[!] Error fetching sensor data: $e');
      
    }

    return null;
  }

  Future<bool> sendRelayState(
    RelayState relays, {
    String changedBy = "FLUTTER_USER",
  }) async {
    try {
      final url = Uri.parse('$baseUrl/api/relay-state');
      final response = await http
          .post(
            url,
            headers: {'Content-Type': 'application/json'},
            body: json.encode({
              "fan": relays.fan ? 1 : 0,
              "heater": relays.heater ? 1 : 0,
              "humidifier": relays.humidifier ? 1 : 0,
              "alarm": relays.alarm ? 1 : 0,
              "changed_by": changedBy,
            }),
          )
          .timeout(const Duration(seconds: 5));

      return response.statusCode == 200;
    } catch (e) {
      print('[!] Error updating relay state: $e');
      return false;
    }
  }

  Future<bool> sendSim800Interval(int intervalSeconds) async {
    try {
      final url = Uri.parse('$baseUrl/api/update-interval');
      final response = await http
          .post(
            url,
            headers: {'Content-Type': 'application/json'},
            body: json.encode({
              "interval": intervalSeconds,
              "changed_by": "FLUTTER_SETTINGS",
            }),
          )
          .timeout(const Duration(seconds: 5));

      return response.statusCode == 200;
    } catch (e) {
      print('[!] Error updating SIM800 interval: $e');
      return false;
    }
  }

  Future<bool> sendControlConfig({
    required bool isAutoMode,
    required double maxTempThreshold,
    required double minTempThreshold,
    required String alarmType,
    required String alarmTrigger,
    required String temperatureControlMode,
    required double temperatureControlValue,
  }) async {
    try {
      final url = Uri.parse('$baseUrl/api/control-config');
      final response = await http
          .post(
            url,
            headers: {'Content-Type': 'application/json'},
            body: json.encode({
              "is_auto_mode": isAutoMode,
              "max_temp": maxTempThreshold,
              "min_temp": minTempThreshold,
              "alarm_type": alarmType,
              "alarm_trigger": alarmTrigger,
              "temperature_control_mode": temperatureControlMode,
              "temperature_control_value": temperatureControlValue,

              "changed_by": "FLUTTER_SETTINGS",
            }),
          )
          .timeout(const Duration(seconds: 5));

      return response.statusCode == 200;
    } catch (e) {
      print('[!] Error sending control config: $e');
      return false;
    }
  }

  Future<List<SensorData>> fetchLogs({int offset = 0, int limit = 50}) async {
    try {
      final response = await http
          .get(Uri.parse('$baseUrl/log?limit=$limit&offset=$offset'))
          .timeout(const Duration(seconds: 7));

      if (response.statusCode == 200) {
        final List<dynamic> list = json.decode(response.body);

        return list.map((item) => SensorData.fromJson(item)).toList();
      }

      print('[!] Log request failed: ${response.statusCode}');
    } catch (e) {
      print('[!] Error fetching logs: $e');
    }

    return [];
  }
}
