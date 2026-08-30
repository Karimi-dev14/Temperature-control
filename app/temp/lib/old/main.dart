import 'package:flutter/material.dart';
import 'package:temp/old/main_page.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});


  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'TempApp',
      debugShowCheckedModeBanner: false, 
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color.fromARGB(255, 58, 123, 183),
        ),
        fontFamily: 'Vazir',
        textTheme: const TextTheme(
          bodyMedium: TextStyle(fontSize: 16, color: Colors.black87),
        ),
      ),
      home: const Directionality(
        textDirection: TextDirection.rtl, 
        child: MainPage(),
      ),
    );
  }
}
