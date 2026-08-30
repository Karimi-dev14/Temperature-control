import 'package:flutter/material.dart';
import 'package:temp/old/defults.dart';
import 'package:temp/old/servis.dart';

class Setting extends StatefulWidget {
  const Setting({super.key});
  @override
  State<Setting> createState() => _Setting();
}

class _Setting extends State<Setting> {
  @override
  void initState() {
    super.initState();
    sendSettings(isAlarm: isAlarm, mode: mode, thresholdAlarm: thresholdAlarm);
  }

  @override
  void dispose() {
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // double width = MediaQuery.of(context).size.width;
    // double height = MediaQuery.of(context).size.height;

    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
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

        child: Center(
          child: Directionality(
            textDirection: TextDirection.ltr,

            child: Padding(
              padding: EdgeInsets.all(25),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 80),
                    child: SizedBox(
                      height: 500,
                      child: RotatedBox(
                        quarterTurns: -1,
                        child: SliderTheme(
                          data: SliderTheme.of(context).copyWith(
                            activeTrackColor: const Color.fromARGB(
                              255,
                              11,
                              101,
                              117,
                            ),
                            inactiveTrackColor: const Color.fromARGB(
                              94,
                              1,
                              136,
                              177,
                            ),
                            thumbColor: const Color.fromARGB(255, 0, 71, 83),
                            thumbShape: RoundSliderThumbShape(
                              enabledThumbRadius: 9,
                            ),
                          ),
                          child: Slider(
                            min: 0,
                            max: 90,
                            value: thresholdAlarm,
                            onChanged: (double value) {
                              setState(() {
                                thresholdAlarm = value;
                              });
                            },
                            onChangeEnd: (double value) async {
                              await sendSettings(
                                isAlarm: isAlarm,
                                mode: mode,
                                thresholdAlarm: thresholdAlarm,
                              );
                              checkAlarm();
                              saveSettings(
                                mode: mode,
                                alarmSystem: alarmSystem,
                                isAlarm: isAlarm,
                                thresholdAlarm: thresholdAlarm,
                              );
                            },
                          ),
                        ),
                      ),
                    ),
                  ),

                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 100),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      mainAxisAlignment: MainAxisAlignment.end,

                      children: [
                        Padding(
                          padding: EdgeInsets.fromLTRB(30, 25, 35, 0),
                          child: Text(
                            thresholdAlarm.toStringAsFixed(2).toString(),
                            style: TextStyle(
                              fontSize: 32,
                              fontWeight: FontWeight.bold,
                              color: const Color.fromARGB(255, 0, 79, 95),
                            ),
                          ),
                        ),

                        Padding(
                          padding: EdgeInsets.fromLTRB(30, 25, 30, 0),
                          child: ChoiceChip(
                            label: Icon(
                              alarmSystem ? Icons.alarm : Icons.alarm_off,
                              color: const Color.fromARGB(202, 0, 39, 46),
                              size: 33,
                            ),
                            selected: alarmSystem,
                            onSelected: (bool selected) {
                              setState(() {
                                alarmSystem = !alarmSystem;
                                checkAlarm();
                              });
                              saveSettings(
                                mode: mode,
                                alarmSystem: alarmSystem,
                                isAlarm: isAlarm,
                                thresholdAlarm: thresholdAlarm,
                              );
                            },
                            backgroundColor: const Color.fromARGB(
                              167,
                              68,
                              117,
                              126,
                            ),
                            selectedColor: const Color.fromARGB(
                              255,
                              22,
                              142,
                              163,
                            ),
                            elevation: 2,
                            shadowColor: const Color.fromARGB(206, 0, 0, 0),

                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                              side: BorderSide(
                                color: const Color.fromARGB(80, 151, 239, 255),
                                width: 1.5,
                              ),
                            ),
                            padding: EdgeInsets.symmetric(
                              horizontal: 20,
                              vertical: 15,
                            ),
                            showCheckmark: false,
                          ),
                        ),

                        Padding(
                          padding: EdgeInsets.fromLTRB(30, 25, 30, 0),
                          child: ChoiceChip(
                            label: Icon(
                              isAlarm ? Icons.volume_up : Icons.volume_off,
                              color: const Color.fromARGB(202, 0, 39, 46),
                              size: 33,
                            ),
                            selected: isAlarm,
                            onSelected: (bool selected) {
                              setState(() {
                                isAlarm = !isAlarm;
                              });
                              sendSettings(
                                isAlarm: isAlarm,
                                mode: mode,
                                thresholdAlarm: thresholdAlarm,
                              );
                              saveSettings(
                                mode: mode,
                                alarmSystem: alarmSystem,
                                isAlarm: isAlarm,
                                thresholdAlarm: thresholdAlarm,
                              );
                            },
                            backgroundColor: const Color.fromARGB(
                              167,
                              68,
                              117,
                              126,
                            ),
                            selectedColor: const Color.fromARGB(
                              255,
                              22,
                              142,
                              163,
                            ),
                            elevation: 2,
                            shadowColor: const Color.fromARGB(206, 0, 0, 0),

                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                              side: BorderSide(
                                color: const Color.fromARGB(80, 151, 239, 255),
                                width: 1.5,
                              ),
                            ),
                            padding: EdgeInsets.symmetric(
                              horizontal: 20,
                              vertical: 15,
                            ),
                            showCheckmark: false,
                          ),
                        ),
                        Padding(
                          padding: EdgeInsets.fromLTRB(30, 25, 30, 0),
                          child: ChoiceChip(
                            label: Icon(
                              mode ? Icons.arrow_upward : Icons.arrow_downward,
                              color: const Color.fromARGB(202, 0, 39, 46),
                              size: 33,
                            ),
                            selected: mode,
                            onSelected: (bool selected) {
                              setState(() {
                                mode = !mode;
                                checkAlarm();
                              });
                              sendSettings(
                                isAlarm: isAlarm,
                                mode: mode,
                                thresholdAlarm: thresholdAlarm,
                              );
                              saveSettings(
                                mode: mode,
                                alarmSystem: alarmSystem,
                                isAlarm: isAlarm,
                                thresholdAlarm: thresholdAlarm,
                              );
                            },
                            backgroundColor: const Color.fromARGB(
                              255,
                              22,
                              142,
                              163,
                            ),
                            selectedColor: const Color.fromARGB(
                              255,
                              22,
                              142,
                              163,
                            ),
                            elevation: 2,
                            shadowColor: const Color.fromARGB(206, 0, 0, 0),

                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                              side: BorderSide(
                                color: const Color.fromARGB(80, 151, 239, 255),
                                width: 1.5,
                              ),
                            ),
                            padding: EdgeInsets.symmetric(
                              horizontal: 20,
                              vertical: 15,
                            ),
                            showCheckmark: false,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
