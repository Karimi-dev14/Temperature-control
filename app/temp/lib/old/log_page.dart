import 'package:flutter/material.dart';
import 'package:temp/old/servis.dart';

class LogPage extends StatefulWidget {
  const LogPage({super.key});

  @override
  State<LogPage> createState() => _LogPageState();
}

class _LogPageState extends State<LogPage> {
  List<dynamic> logs = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    getLogs();
  }

  Future<void> getLogs() async {
    setState(() => isLoading = true);
    try {
      logs = await fetchLogs();
    } catch (e) {
      logs = [];
    }

    logs = logs.length <= 200 ? logs : logs.sublist(logs.length - 200);
    logs = logs.reversed.toList();

    setState(() => isLoading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              const Color.fromARGB(255, 190, 226, 255),
              const Color.fromARGB(255, 59, 128, 231),
            ],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: isLoading
            ? const Center(child: CircularProgressIndicator())
            : logs.isEmpty
            ? const Center(
                child: Text(
                  'هیچ داده‌ای موجود نیست',
                  style: TextStyle(fontSize: 18),
                ),
              )
            : RefreshIndicator(
                onRefresh: fetchLogs,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(5, 30, 5, 50),
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: logs.length,
                    itemBuilder: (context, index) {
                      final log = logs[index];
                      String date = "", time = "";
                      try {
                        final parts = log['time'].split(' ');
                        date = parts[0];
                        time = parts[1];
                      } catch (_) {
                        date = log['time'] ?? "";
                        time = "";
                      }

                      return Card(
                        color: const Color.fromARGB(190, 255, 255, 255),
                        elevation: 3,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        margin: const EdgeInsets.symmetric(vertical: 5),
                        child: Padding(
                          padding: const EdgeInsets.all(16.0),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '$time - $date',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    'دما: ${log['temp'].toString()}°C',
                                    style: const TextStyle(
                                      fontSize: 16,
                                      color: Colors.orange,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'رطوبت: ${log['hum'].toString()}%',
                                    style: const TextStyle(
                                      fontSize: 16,
                                      color: Colors.blue,
                                    ),
                                  ),
                                ],
                              ),
                              const Icon(
                                Icons.history,
                                size: 32,
                                color: Color.fromARGB(255, 58, 123, 183),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
      ),
    );
  }
}
