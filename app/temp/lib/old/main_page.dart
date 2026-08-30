import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:temp/old/defults.dart';
import 'package:temp/old/home_page.dart';
import 'package:temp/old/log_page.dart';
import 'package:temp/old/servis.dart';
import 'package:temp/old/settings_page.dart';

class MainPage extends StatefulWidget {
  const MainPage({Key? key}) : super(key: key);

  @override
  State<MainPage> createState() => _MainPageState();
}

class _MainPageState extends State<MainPage> {
  int _selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    update().then((_) => setState(() {}));
    startFetching(refresh);
    loadSettings();
  }

  @override
  void dispose() {
    stopFetching();
    super.dispose();
  }

  void refresh() {
    setState(() {});
  }

  List<Widget> _pages() => [
    TempHumidityPage(temperature: temperature, humidity: humidity),
    Setting(),
    LogPage(),
  ];

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBody: true,
      body: _pages()[_selectedIndex],
      bottomNavigationBar: ClipRRect(
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(25),
          topRight: Radius.circular(25),
        ),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
          child: Container(
            color: Colors.white.withOpacity(0.2),
            child: BottomNavigationBar(
              backgroundColor: Colors.transparent,
              elevation: 0,
              currentIndex: _selectedIndex,
              onTap: _onItemTapped,
              selectedItemColor: const Color.fromARGB(255, 202, 231, 255),
              unselectedItemColor: const Color.fromARGB(71, 253, 253, 253),
              showUnselectedLabels: true,
              items: const [
                BottomNavigationBarItem(
                  icon: Icon(Icons.thermostat),
                  label: "دما",
                ),
                BottomNavigationBarItem(
                  icon: Icon(Icons.alarm),
                  label: "هشدار",
                ),
                BottomNavigationBarItem(
                  icon: Icon(Icons.history),
                  label: "تاریخچه",
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
