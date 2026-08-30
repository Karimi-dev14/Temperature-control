from datetime import datetime, timezone
import threading
from database import load_initial_db_state
# from collections import deque

class StateManager:
    def __init__(self):
        self._lock = threading.Lock()
        
        self.latest_sensor = {
            "temperature": 0.0,
            "humidity": 0.0,
            "timestamp": None
        }
        
        self.last_sim800_connection = None
        # self.recent_logs = deque(maxlen=50)
        
        self.relays = {
            "fan": 0,
            "heater": 0,
            "humidifier": 0,
            "alarm": 0
        }
        
        self.interval = 30

        self.config = {
            "is_auto_mode": True,
            "max_temp_threshold": 28.0,
            "min_temp_threshold": 18.0,
            "alarm_type": "both",        # phoneOnly, hardwareOnly, both, none
            "alarm_trigger": "both",      # coolerOnly, heaterOnly, both
            "temperature_control_mode": "mean",
            "temperature_control_value": 23,
        }
        
        

    def initialize_from_db(self):
        with self._lock:
            relays, interval, config_dict = load_initial_db_state()
            # self.recent_logs = deque(get_logs(), maxlen=50)
            self.relays = relays
            self.interval = interval
            self.config = config_dict
            print(f"[✓] State initialized in RAM -> AutoMode: {self.config['is_auto_mode']}, Relays: {self.relays}")


    def update_sensor_data(self, temp: float, hum: float, timestamp_str: str):
        with self._lock:
            sensor = {
                "temperature": temp,
                "humidity": hum,
                "timestamp": timestamp_str
            }

            self.latest_sensor = sensor
            # self.recent_logs.appendleft(dict(sensor))

    def update_relays(self, new_relays: dict):
        with self._lock:
            self.relays.update(new_relays)

    def update_interval(self, new_interval: int):
        with self._lock:
            self.interval = new_interval

    def update_config(self, is_auto_mode: bool = None, max_temp: float = None, 
                      min_temp: float = None, alarm_type: str = None, alarm_trigger: str = None,
                      temperature_control_mode: str = None, temperature_control_value: float = None):
        with self._lock:
            if is_auto_mode is not None:
                self.config["is_auto_mode"] = is_auto_mode
            if max_temp is not None:
                self.config["max_temp_threshold"] = max_temp
            if min_temp is not None:
                self.config["min_temp_threshold"] = min_temp
            if alarm_type is not None:
                self.config["alarm_type"] = alarm_type
            if alarm_trigger is not None:
                self.config["alarm_trigger"] = alarm_trigger
            if temperature_control_mode is not None:
                self.config["temperature_control_mode"] = temperature_control_mode
            if temperature_control_value is not None:
                self.config["temperature_control_value"] = temperature_control_value
                
    
    def update_sim800_connection(self, timestamp_str: str):
        with self._lock:
            self.last_sim800_connection = timestamp_str
            
    def get_sim800_status(self):
        with self._lock:
            last_sim800_connection = self.last_sim800_connection
            interval = self.interval


        hardware_status = "offline"
        elapsed_seconds = None

        if last_sim800_connection:
            last_time = datetime.fromisoformat(last_sim800_connection)
            elapsed_seconds = int((datetime.now(timezone.utc) - last_time).total_seconds())
            timeout = interval * 2
            if elapsed_seconds <= timeout:
                hardware_status = "online"
                
        return {
                "status": hardware_status,
                "last_seen": last_sim800_connection,
                "elapsed_seconds": elapsed_seconds,
            }


    def get_snapshot(self):
    
        with self._lock:
            return {
                "latest_sensor": dict(self.latest_sensor),
                "relays": dict(self.relays),
                "interval": self.interval,
                "config": dict(self.config),
                "sim800_connection": self.last_sim800_connection
                # "recent_logs": list(self.recent_logs)
            }

state_manager = StateManager()