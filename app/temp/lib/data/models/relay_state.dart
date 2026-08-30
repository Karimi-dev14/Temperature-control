class RelayState {
  bool fan;        
  bool heater;     
  bool humidifier; 
  bool alarm;      

  RelayState({
    this.fan = false,
    this.heater = false,
    this.humidifier = false,
    this.alarm = false,
  });

  factory RelayState.fromJson(Map<String, dynamic> json) {
    return RelayState(
      fan: json['fan'] == 1,
      heater: json['heater'] == 1,
      humidifier: json['humidifier'] == 1,
      alarm: json['alarm'] == 1,
    );
  }

  Map<String, dynamic> toJson() => {
    'fan': fan,
    'heater': heater,
    'humidifier': humidifier,
    'alarm': alarm,
  };

  RelayState copyWith({
    bool? fan,
    bool? heater,
    bool? humidifier,
    bool? alarm,
  }) {
    return RelayState(
      fan: fan ?? this.fan,
      heater: heater ?? this.heater,
      humidifier: humidifier ?? this.humidifier,
      alarm: alarm ?? this.alarm,
    );
  }
}