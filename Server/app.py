from flask import Flask, request, jsonify
from datetime import datetime,timezone
import config
import database
from state import state_manager
from automation import process_climate_automation

app = Flask(__name__)

database.setup_database()
state_manager.initialize_from_db()


@app.route('/api/sensor-data', methods=['POST'])
def receive_sensor_data_json():
    try:
        data = request.get_json(force=True)
        temp = float(data.get('temperature', 0.0))
        hum = float(data.get('humidity', 0.0))
        now_str = datetime.now(timezone.utc).strftime('%Y-%m-%dT%H:%M:%S+00:00')

        snapshot = state_manager.get_snapshot()
        previous_sensor = snapshot["latest_sensor"]

        value_changed = (
            previous_sensor["timestamp"] is None
            or previous_sensor["temperature"] != temp
            or previous_sensor["humidity"] != hum
        )


        state_manager.update_sim800_connection(now_str)
        
        if value_changed:
            state_manager.update_sensor_data(temp, hum, now_str)
            database.save_sensor_data(temp, hum, now_str)

    
        updated_relays = process_climate_automation(temp, hum)
        snapshot = state_manager.get_snapshot()

        return jsonify({
            "status": "success",
            "relays": updated_relays,
            "interval": snapshot["interval"]
        }), 200

    except Exception as e:
        return jsonify({"status": "error", "message": str(e)}), 400



@app.route('/api/latest-data', methods=['GET'])
def get_latest_data():
    try:
        snapshot = state_manager.get_snapshot()
        last_sim800_connection = snapshot["sim800_connection"]

        hardware_status = "offline"
        elapsed_seconds = None

        if last_sim800_connection:
            last_time = datetime.fromisoformat(last_sim800_connection)
            elapsed_seconds = int((datetime.now(timezone.utc) - last_time).total_seconds())
            timeout = snapshot["interval"] * 2
            if elapsed_seconds <= timeout:
                hardware_status = "online"
                
        response = {
            "sensor": snapshot["latest_sensor"],
            "relays": snapshot["relays"],
            "interval": snapshot["interval"],
            "config": snapshot["config"],
            "hardware": {
                "status": hardware_status,
                "last_seen": last_sim800_connection,
                "elapsed_seconds": elapsed_seconds
            }
        }


        include_logs = request.args.get('include_logs', 'false').lower() == 'true'
        if include_logs:
            response["logs"] = database.get_logs(limit=30, offset=0)

        return jsonify(response), 200

    except Exception as e:
        return jsonify({"status": "error", "message": str(e)}), 400


@app.route('/api/control-config', methods=['POST'])
def update_control_config():
    try:
        data = request.get_json(force=True)
        
        is_auto_mode = data.get("is_auto_mode")
        max_temp = data.get("max_temp")
        min_temp = data.get("min_temp")
        alarm_type = data.get("alarm_type")
        alarm_trigger = data.get("alarm_trigger")
        temperature_control_mode = data.get("temperature_control_mode","mean")
        temperature_control_value = float(data.get("temperature_control_value", 23)
)

    
        state_manager.update_config(
            is_auto_mode=is_auto_mode,
            max_temp=float(max_temp),
            min_temp=float(min_temp),
            alarm_type=alarm_type,
            alarm_trigger=alarm_trigger,
            temperature_control_mode=temperature_control_mode,
            temperature_control_value=temperature_control_value
        )

        snapshot = state_manager.get_snapshot()
        database.save_system_config(snapshot["config"])
        
        print(f"snapshot : {snapshot}")
        latest_sensor = snapshot["latest_sensor"]
        if latest_sensor is not None:
            process_climate_automation(
                latest_sensor["temperature"],
                latest_sensor["humidity"]
            )

        return jsonify({"status": "success", "config": snapshot["config"]}), 200

    except Exception as e:
        return jsonify({"status": "error", "message": str(e)}), 400


@app.route('/api/relay-state', methods=['POST'])
def update_relay_state():
    try:
        data = request.get_json(force=True)
        changed_by = data.get("changed_by", "FLUTTER_USER")
        snapshot = state_manager.get_snapshot()
        
        print("========== RELAY REQUEST ==========")
        print("REQUEST:", data)
        
        new_relays = {
            "fan": int(data.get("fan", snapshot["relays"]["fan"])),
            "heater": int(data.get("heater", snapshot["relays"]["heater"])),
            "humidifier": int(data.get("humidifier", snapshot["relays"]["humidifier"])),
            "alarm": int(data.get("alarm", snapshot["relays"]["alarm"]))
        }

        if new_relays != snapshot["relays"]:
            state_manager.update_relays(new_relays)
            now_str = datetime.now(timezone.utc).strftime('%Y-%m-%dT%H:%M:%S+00:00')
            database.log_relay_change(new_relays, snapshot["interval"], changed_by, now_str)

        return jsonify({"status": "success", "relays": state_manager.get_snapshot()["relays"]}), 200

    except Exception as e:
        return jsonify({"status": "error", "message": str(e)}), 400


@app.route('/api/update-interval', methods=['POST'])
def update_sim800_interval():
    try:
        data = request.get_json(force=True)
        new_interval = int(data.get("interval", config.DEFAULT_SIM800_INTERVAL))
        changed_by = data.get("changed_by", "FLUTTER_SETTINGS")
        snapshot = state_manager.get_snapshot()

        if new_interval != snapshot["interval"]:
            state_manager.update_interval(new_interval)
            now_str = datetime.now(timezone.utc).strftime('%Y-%m-%dT%H:%M:%S+00:00')
            database.log_relay_change(snapshot["relays"], new_interval, changed_by, now_str)

        return jsonify({"status": "success", "interval": new_interval}), 200

    except Exception as e:
        return jsonify({"status": "error", "message": str(e)}), 400


@app.route('/log', methods=['GET'])
def legacy_log():
    try:
        limit = min(max(request.args.get('limit', default=50, type=int), 1), 50)
        offset = max(request.args.get('offset', default=0, type=int), 0)

        logs = database.get_logs(limit=limit, offset=offset)
        return jsonify(logs), 200
    except Exception as e:
        return jsonify([]), 500


@app.route('/view', methods=['GET'])
def legacy_view():
    return jsonify(state_manager.get_snapshot()["latest_sensor"]), 200

@app.route('/', methods=['GET'])
def index():
    return "Industrial Smart Climate Control Server is Online & Active!", 200

if __name__ == '__main__':
    print(f"[*] Starting Web Server on http://{config.SERVER_HOST}:{config.SERVER_PORT}")
    app.run(host=config.SERVER_HOST, port=config.SERVER_PORT, debug=True)