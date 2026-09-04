from datetime import datetime, timezone
from state import state_manager
import database

def process_climate_automation(temp: float, humidity: float) -> dict:

    snapshot = state_manager.get_snapshot()
    config = snapshot["config"]
    relays = dict(snapshot["relays"])
    
    hardware_status = state_manager.get_sim800_status().get("status")
    if hardware_status == "offline":
        # relays["fan"] = 0
        # relays["heater"] = 0
        # relays["humidifier"] = 0
        # relays["alarm"] = 0
        return relays
    
    print("========== AUTOMATION ==========")
    print("CONFIG:", config)
    print("RELAYS BEFORE:", relays)
    
    is_auto_mode = config["is_auto_mode"]
    max_temp = config["max_temp"]
    min_temp = config["min_temp"]
    alarm_type = config["alarm_type"]
    alarm_trigger = config["alarm_trigger"]
    
    control_mode = config.get("temperature_control_mode", "mean")
    control_value = config.get("temperature_control_value", 23.0)
      
      
    if is_auto_mode:
        
        if control_mode == "mean":
            off_temp = (max_temp+min_temp)/2
            
            if temp > max_temp:
                relays["fan"] = 1
            elif temp < off_temp:
                relays["fan"] = 0

            if temp < min_temp:
                relays["heater"] = 1
            elif temp > off_temp:
                relays["heater"] = 0
            
            
        elif control_mode == "normal":
            # relays["fan"] = 1 if temp > max_temp else 0
            # relays["heater"] = 1 if temp < min_temp else 0
            normalize_value_on = 0.3
            normalize_value_off = 0.7
            
            if temp > max_temp + normalize_value_on:
                relays["fan"] = 1
            elif temp < max_temp - normalize_value_off:
                relays["fan"] = 0

            if temp < min_temp - normalize_value_on:
                relays["heater"] = 1
            elif temp > min_temp + normalize_value_off:
                relays["heater"] = 0
            
        elif control_mode == "balance": 
            
            if temp > max_temp:
                relays["fan"] = 1
            elif temp < max_temp - control_value:
                relays["fan"] = 0

            if temp < min_temp:
                relays["heater"] = 1
            elif temp > min_temp + control_value:
                relays["heater"] = 0
       
        

    #-------ALARM-------


    if alarm_type == "manual":
        pass
    else:
        allows_hardware_alarm = alarm_type in ["hardwareOnly", "both"]
        if allows_hardware_alarm:
            is_high_temp = temp > max_temp
            is_low_temp = temp < min_temp

            should_trigger_alarm = False
            if alarm_trigger == "coolerOnly":
                should_trigger_alarm = is_high_temp
            elif alarm_trigger == "heaterOnly":
                should_trigger_alarm = is_low_temp
            elif alarm_trigger == "both":
                should_trigger_alarm = is_high_temp or is_low_temp

            relays["alarm"] = 1 if should_trigger_alarm else 0
        else:
            relays["alarm"] = 0



    old_relays = snapshot["relays"]
    if relays != old_relays:
        state_manager.update_relays(relays)
        now_str = datetime.now(timezone.utc).strftime('%Y-%m-%dT%H:%M:%S+00:00')
        database.log_relay_change(
            relays=relays,
            interval=snapshot["interval"],
            changed_by="AUTO_ENGINE",
            timestamp_str=now_str
        )

    print("RELAYS AFTER:", relays)
    print("================================")
    return relays