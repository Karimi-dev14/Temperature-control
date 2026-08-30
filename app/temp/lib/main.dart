import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';
import 'package:temp/ui/screens/splash_screen.dart';

import 'logic/climate_controller.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
    ),
  );

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<ClimateController>(
      create: (_) => ClimateController(),
      child: Consumer<ClimateController>(
        builder: (context, controller, child) {
          final isPersian = controller.config.languageCode == 'fa';

          return MaterialApp(
            title: isPersian
                ? 'سیستم هوشمند کنترل اقلیم'
                : 'Smart Climate Control',
            home: Directionality(
              textDirection: isPersian ? TextDirection.rtl : TextDirection.ltr,
              child: const SplashScreen(),
            ),
            debugShowCheckedModeBanner: false,

            locale: Locale(controller.config.languageCode),
            supportedLocales: const [Locale('fa', 'IR'), Locale('en', 'US')],
            localizationsDelegates: const [
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],

            themeMode: ThemeMode.dark,
            darkTheme: ThemeData(
              useMaterial3: true,
              brightness: Brightness.dark,
              scaffoldBackgroundColor: const Color(0xFF0F172A), // Slate 900
              primaryColor: const Color(0xFF0EA5E9), // Sky 500
              colorScheme: const ColorScheme.dark(
                primary: Color(0xFF0EA5E9),
                secondary: Color(0xFF38BDF8),
                surface: Color(0xFF1E293B),
                error: Color(0xFFEF4444),
              ),
              fontFamily: isPersian ? 'Vazir' : 'Roboto',
              textTheme: TextTheme(
                displayLarge: const TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
                titleLarge: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
                bodyLarge: const TextStyle(
                  fontSize: 16,
                  color: Color(0xFFCBD5E1),
                ),
                bodyMedium: const TextStyle(
                  fontSize: 14,
                  color: Color(0xFF94A3B8),
                ),
              ),
            ),

            // home: Directionality(
            //   textDirection: isPersian ? TextDirection.rtl : TextDirection.ltr,
            //   child: const MainScreen(),
            // ),
          );
        },
      ),
    );
  }
}
