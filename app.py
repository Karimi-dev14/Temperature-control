from flask import Flask, request, jsonify
from datetime import datetime
from zoneinfo import ZoneInfo
import os
import json

app = Flask(__name__)

data_log = []

alarm_settings = {
    "isAlarm": 0,
    "MODE": "UP",
    "ThresholdAlarm": 30
}

if not os.path.exists("log.json"):
    with open("log.json", "w", encoding="utf-8") as f:
        json.dump([], f, ensure_ascii=False, indent=2)


@app.route('/get', methods=['GET'])
def receive_data():
    global data_log
    
    temp = request.args.get('temp')
    hum = request.args.get('hum')
    
    try:
        temp = float(temp)
        hum = float(hum)
    except (TypeError, ValueError):
        return "Invalid Data", 400

    
    if temp and hum:
        if len(data_log) == 0 or temp != data_log[-1]["temp"] or hum != data_log[-1]["hum"]:
            if len(data_log) >= 10 :
                log = []
                try:
                    with open("log.json", "r", encoding="utf-8") as f:
                        log = json.load(f)
                except json.JSONDecodeError:
                    log = []
                log.extend(data_log)
                with(open("log.json" , "w") as f):
                    json.dump(log,f)
                    data_log.clear()
            
            
            
            now = datetime.now(ZoneInfo("Asia/Tehran"))
            time_str = now.strftime("%Y-%m-%d %H:%M")
            
            entry = {
                "time": time_str,
                "temp": temp,
                "hum": hum
            }
            data_log.append(entry)
            
            print(f"New Data -> Temp: {temp}, Hum: {hum}")

    response_text = f"{alarm_settings['isAlarm']},{alarm_settings['MODE']},{alarm_settings['ThresholdAlarm']}"
    return response_text
    
    

@app.route('/view', methods=['GET'])
def view_data():
    if data_log:
        return jsonify(data_log[-1])
    return "No Data", 404


@app.route('/log', methods=['GET'])
def get_log():
    log = []
    if os.path.exists("log.json"):
        try:
            with open("log.json", "r", encoding="utf-8") as f:
                log = json.load(f)
        except json.JSONDecodeError:
            log = []

    log.extend(data_log)
    if log:
        return jsonify(log)
    return "No Data", 404

@app.route('/update', methods=['GET'])
def update():
 
    isAlarm = request.args.get('isAlarm')
    mode = request.args.get('mode')
    thresholdAlarm = request.args.get('thresholdAlarm')
    
    if isAlarm and mode and thresholdAlarm:
        alarm_settings["isAlarm"] = isAlarm
        alarm_settings["MODE"] = mode
        alarm_settings["ThresholdAlarm"] = thresholdAlarm
        return "OK",200

    return "error",500
    


if __name__ == '__main__':
    app.run(host='0.0.0.0', port=5000, debug=True)