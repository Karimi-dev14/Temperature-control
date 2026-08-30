import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/system_config.dart';

class StorageService {
  static const String _configKey = 'system_config';

  Future<void> saveConfig(SystemConfig config) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final String jsonString = json.encode(config.toJson());
      await prefs.setString(_configKey, jsonString);
    } catch (e) {
      print('[!] Error saving config to SharedPreferences: $e');
    }
  }

  Future<SystemConfig> loadConfig() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final String? jsonString = prefs.getString(_configKey);

      if (jsonString != null && jsonString.isNotEmpty) {
        final Map<String, dynamic> jsonMap = json.decode(jsonString);
        return SystemConfig.fromJson(jsonMap);
      }
    } catch (e) {
      print('[!] Error loading config from SharedPreferences: $e');
    }

    return SystemConfig();
  }

  Future<bool> clearConfig() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return await prefs.remove(_configKey);
    } catch (e) {
      print('[!] Error clearing config: $e');
      return false;
    }
  }
}