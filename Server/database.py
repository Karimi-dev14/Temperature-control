import sqlite3
import config

def get_connection():
    return sqlite3.connect(config.DB_NAME)

def setup_database():
    conn = get_connection()
    cursor = conn.cursor()

    cursor.execute('''
        CREATE TABLE IF NOT EXISTS sensor_logs (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            temperature REAL NOT NULL,
            humidity REAL NOT NULL,
            timestamp DATETIME DEFAULT CURRENT_TIMESTAMP
        )
    ''')

    cursor.execute('''
        CREATE TABLE IF NOT EXISTS relay_history (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            fan INTEGER NOT NULL DEFAULT 0,
            heater INTEGER NOT NULL DEFAULT 0,
            humidifier INTEGER NOT NULL DEFAULT 0,
            alarm INTEGER NOT NULL DEFAULT 0,
            sim800_interval INTEGER NOT NULL DEFAULT 15,
            changed_by TEXT NOT NULL,
            timestamp DATETIME DEFAULT CURRENT_TIMESTAMP
        )
    ''')

    cursor.execute('''
        CREATE TABLE IF NOT EXISTS system_config (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            is_auto_mode INTEGER NOT NULL DEFAULT 1,
            max_temp_threshold REAL NOT NULL DEFAULT 30.0,
            min_temp_threshold REAL NOT NULL DEFAULT 15.0,
            temperature_control_mode TEXT NOT NULL DEFAULT 'mean',
            temperature_control_value REAL NOT NULL DEFAULT 23,
            alarm_type TEXT NOT NULL DEFAULT 'both',
            alarm_trigger TEXT NOT NULL DEFAULT 'both',
            updated_at DATETIME DEFAULT CURRENT_TIMESTAMP
        )
    ''')


    cursor.execute('SELECT COUNT(*) FROM system_config')
    if cursor.fetchone()[0] == 0:
        cursor.execute('''
            INSERT INTO system_config (is_auto_mode, max_temp_threshold, min_temp_threshold, temperature_control_mode, temperature_control_value, alarm_type, alarm_trigger)
            VALUES (1, 28.0, 18.0,'mean', 23.0, 'both', 'both')
        ''')

    cursor.execute('SELECT COUNT(*) FROM relay_history')
    if cursor.fetchone()[0] == 0:
        cursor.execute('''
            INSERT INTO relay_history (fan, heater, humidifier, alarm, sim800_interval, changed_by)
            VALUES (0, 0, 0, 0, ?, 'SYSTEM_INIT')
        ''', (config.DEFAULT_SIM800_INTERVAL,))


    cursor.execute('CREATE INDEX IF NOT EXISTS idx_sensor_time ON sensor_logs(timestamp)')
    cursor.execute('CREATE INDEX IF NOT EXISTS idx_relay_time ON relay_history(timestamp)')

    conn.commit()
    conn.close()
    print("[✓] Database initialized with all required tables and indexes.")



def save_sensor_data(temp: float, hum: float, timestamp_str: str):

    conn = get_connection()
    cursor = conn.cursor()
    cursor.execute('''
        INSERT INTO sensor_logs (temperature, humidity, timestamp)
        VALUES (?, ?, ?)
    ''', (temp, hum, timestamp_str))

    cursor.execute('SELECT COUNT(id) FROM sensor_logs')
    total_count = cursor.fetchone()[0]
    if total_count >= config.MAX_LOG_RECORDS:
        cursor.execute(f'''
            DELETE FROM sensor_logs 
            WHERE id IN (
                SELECT id FROM sensor_logs ORDER BY id ASC LIMIT {config.PRUNE_DELETE_COUNT}
            )
        ''')
        print(f"[✓] Auto-Prune Triggered: Removed oldest {config.PRUNE_DELETE_COUNT} sensor records.")

    conn.commit()
    conn.close()


def log_relay_change(relays: dict, interval: int, changed_by: str, timestamp_str: str):

    conn = get_connection()
    cursor = conn.cursor()
    cursor.execute('''
        INSERT INTO relay_history (fan, heater, humidifier, alarm, sim800_interval, changed_by, timestamp)
        VALUES (?, ?, ?, ?, ?, ?, ?)
    ''', (relays["fan"], relays["heater"], relays["humidifier"], relays["alarm"], interval, changed_by, timestamp_str))
    conn.commit()
    conn.close()


def save_system_config(config_data: dict):
    conn = get_connection()
    cursor = conn.cursor()
    cursor.execute('''
        INSERT INTO system_config (
            is_auto_mode, max_temp_threshold, min_temp_threshold, 
            temperature_control_mode, temperature_control_value, 
            alarm_type, alarm_trigger
        )
        VALUES (?, ?, ?, ?, ?, ?, ?)
    ''', (
        1 if config_data["is_auto_mode"] else 0,
        config_data["max_temp_threshold"],
        config_data["min_temp_threshold"],
        config_data["temperature_control_mode"],
        config_data["temperature_control_value"],
        config_data["alarm_type"],
        config_data["alarm_trigger"]
    ))
    conn.commit()
    conn.close()


def get_logs(limit: int = 50, offset: int = 0):

    conn = get_connection()
    cursor = conn.cursor()
    cursor.execute('''
        SELECT temperature, humidity, timestamp
        FROM sensor_logs
        ORDER BY id DESC
        LIMIT ? OFFSET ?
    ''', (limit, offset))
    rows = cursor.fetchall()
    conn.close()
    return [{"temperature": r[0], "humidity": r[1], "timestamp": r[2]} for r in rows]


def load_initial_db_state():
    conn = get_connection()
    cursor = conn.cursor()
    
    cursor.execute('''
        SELECT fan, heater, humidifier, alarm, sim800_interval 
        FROM relay_history 
        ORDER BY id DESC LIMIT 1
    ''')
    relay_row = cursor.fetchone()

    cursor.execute('''
        SELECT is_auto_mode, max_temp_threshold, min_temp_threshold, 
               temperature_control_mode, temperature_control_value, 
               alarm_type, alarm_trigger
        FROM system_config
        ORDER BY id DESC LIMIT 1
    ''')
    config_row = cursor.fetchone()
    conn.close()

    relays = {"fan": 0, "heater": 0, "humidifier": 0, "alarm": 0}
    interval = config.DEFAULT_SIM800_INTERVAL
    if relay_row:
        relays = {"fan": relay_row[0], "heater": relay_row[1], "humidifier": relay_row[2], "alarm": relay_row[3]}
        interval = relay_row[4]

    config_dict = {
        "is_auto_mode": True,
        "max_temp_threshold": 28.0,
        "min_temp_threshold": 18.0,
        "temperature_control_mode": "mean",
        "temperature_control_value": 23.0,
        "alarm_type": "both",
        "alarm_trigger": "both"
    }
    
    if config_row:
        config_dict = {
            "is_auto_mode": bool(config_row[0]),
            "max_temp_threshold": config_row[1],
            "min_temp_threshold": config_row[2],
            "temperature_control_mode": config_row[3],
            "temperature_control_value": config_row[4],
            "alarm_type": config_row[5],
            "alarm_trigger": config_row[6]
        }

    return relays, interval, config_dict