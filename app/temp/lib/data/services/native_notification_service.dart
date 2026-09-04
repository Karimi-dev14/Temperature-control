import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

class NativeNotificationService {
  static const MethodChannel _channel =
      MethodChannel('com.kdev.climasense/notification_channel');

  static Future<void> updateLiveStatus({
    required String temp,
    required String humidity,
    required bool isHardwareConnected,
    required bool isAlarm,
  }) async {
    try {
      await _channel.invokeMethod('updateNotificationFromFlutter', {
        'temp': temp,
        'humidity': humidity,
        'isHardwareConnected': isHardwareConnected,
        'isAlarm': isAlarm,
      });
    } on PlatformException catch (e) {
      debugPrint('[!] PlatformException in NativeNotificationService: ${e.message}');
    } catch (e) {
      debugPrint('[!] Unexpected error in NativeNotificationService: $e');
    }
  }
}