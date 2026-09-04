import 'dart:ui';
import 'package:temp/data/models/alarm_sounds.dart';

class AppConstants {
  static const String defaultHost = "https://testtrader.pythonanywhere.com";

  static const int defaulfetchIntervalSeconds = 10;

  static const double defaultMaxTemp = 28.0;

  static const double defaultMinTemp = 18.0;

  static const double defaulttemperatureControlValue = 23;

  static const double defaultEmergencyTemp = 45.0;

  static const int defaultSim800IntervalSeconds = 30;

  static const AlarmSound defaultAlarmSound = AlarmSound.bibbib;

  static String defaullanguageCode =
      PlatformDispatcher.instance.locale.languageCode == 'fa' ? 'fa' : 'en';
}
