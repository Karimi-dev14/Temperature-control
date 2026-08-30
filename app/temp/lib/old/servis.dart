import 'dart:async';
import 'package:flutter/widgets.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:temp/old/defults.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:shared_preferences/shared_preferences.dart';


Timer? _timer;

void startFetching(VoidCallback ref) {
  _timer = Timer.periodic(Duration(seconds: 30), (_) async {
    await update();
    ref();
    checkAlarm();
  });
}

void stopFetching() {
  _timer?.cancel();
}

Future<void> update() async {
  try {
    final response = await http.get(Uri.parse('$host/view'));

    if (response.statusCode == 200) {
      final data = json.decode(response.body);
      temperature = double.parse(data['temp'].toString());
      humidity = double.parse(data['hum'].toString());
    
    }
  } catch (e) {
    debugPrint("[!] Error fetching data: $e");
  }
}

Future<void> sendSettings({
  required bool isAlarm,
  required bool mode,
  required double thresholdAlarm,
}) async {
  try {
    String modeStr = mode ? "UP" : "DN";

    final url = Uri.parse(
      '$host/update?isAlarm=${isAlarm ? 1 : 0}&mode=$modeStr&thresholdAlarm=${thresholdAlarm.toStringAsFixed(2)}',
    );

    final response = await http.get(url);

    if (response.statusCode == 200) {
      debugPrint("[!] Settings sent successfully");
    } else {
      debugPrint("[!] Error sending settings: ${response.statusCode}");
    }
  } catch (e) {
    debugPrint("[!] Exception sending settings: $e");
  }
}

Future<List<dynamic>> fetchLogs() async {
  try {
    final response = await http.get(Uri.parse('$host/log'));

    if (response.statusCode == 200) {
      final List<dynamic> logs = json.decode(response.body);
      return logs;
    } else {
      return [];
    }
  } catch (e) {
    debugPrint("[!] Error fetching logs: $e");
    return [];
  }
}

//----------------------


Future<void> saveSettings({
  required bool mode,
  required bool alarmSystem,
  required bool isAlarm,
  required double thresholdAlarm,
}) async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.setBool('mode', mode);
  await prefs.setBool('alarmSystem', alarmSystem);
  await prefs.setBool('isAlarm', isAlarm);
  await prefs.setDouble('thresholdAlarm', thresholdAlarm);
}

Future<void> loadSettings() async {
  final prefs = await SharedPreferences.getInstance();
  
  mode = prefs.getBool('mode') ?? true;
  alarmSystem = prefs.getBool('alarmSystem') ?? false;
  isAlarm = prefs.getBool('isAlarm') ?? false;
  thresholdAlarm = prefs.getDouble('thresholdAlarm') ?? 26.0;
}

bool checkAlarm() {
  bool alarm =
      alarmSystem &&
      ((mode && temperature > thresholdAlarm) ||
          (!mode && temperature < thresholdAlarm));

  if (alarm) {
    playAlarm();
  } else {
    stopAlarm();
  }
  return alarm;
}

final AudioPlayer _audioPlayer = AudioPlayer();
void playAlarm() async {
  await _audioPlayer.play(AssetSource('sounds/alert.mp3'));
}

void stopAlarm() async {
  await _audioPlayer.stop();
}
