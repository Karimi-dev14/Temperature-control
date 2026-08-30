import 'package:flutter/material.dart';
import 'package:temp/old/servis.dart';

class TempHumidityPage extends StatelessWidget {
  final double temperature;
  final double humidity;

  const TempHumidityPage({
    Key? key,
    required this.temperature,
    required this.humidity,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors:  [
             checkAlarm()? const Color.fromARGB(255, 248, 255, 190) : const Color.fromARGB(255, 190, 226, 255),
             checkAlarm()? const Color.fromARGB(255, 230, 171, 45) :const Color.fromARGB(255, 59, 128, 231),
            ],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: SafeArea(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _buildCard(
                icon: Icons.thermostat_outlined,
                label: "دما",
                value: temperature.toStringAsFixed(1),
                symbol:"°C",

                color: Colors.orange,
              ),
              SizedBox(height: 30),
              _buildCard(
                icon: Icons.water_drop_outlined,
                label: "رطوبت",
                value: humidity.toStringAsFixed(1),
                symbol: "%",
                color: Colors.lightBlueAccent,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCard({
    required IconData icon,
    required String label,
    required String value,
    required String symbol,
    required Color color,
  }) {
    return Container(
      width: 220,
      padding: EdgeInsets.symmetric(vertical: 25),
      margin: EdgeInsets.symmetric(horizontal: 20),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.1),
        borderRadius: BorderRadius.circular(25),
        boxShadow: [
          BoxShadow(
            color: Colors.black26,
            blurRadius: 15,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 50, color: color),
          SizedBox(height: 15),
          Text(label, style: TextStyle(color: Colors.white70, fontSize: 18)),
          SizedBox(height: 8),
          Text.rich(textDirection: TextDirection.ltr,
            TextSpan(
              children: [
                TextSpan(
                  text: "  $value",
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 32,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                TextSpan(
                  
                  text: " $symbol",
                  style: TextStyle(color: color.withOpacity(0.5), fontSize: 24, fontWeight: FontWeight.bold,),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
