# ClimateSense

**ClimaSense** is an open-source climate management and monitoring system developed by **[karimi.dev](https://github.com/Karimi-dev14)**.

It is designed to provide a flexible and customizable solution for monitoring and managing environmental conditions in places such as **homes, workplaces, greenhouses, workshops, and other indoor environments**.

ClimateSense combines a mobile application, server-side software, and hardware components to allow users to monitor environmental conditions and control connected equipment remotely and automatically.

## Key Features

* **Real-time temperature monitoring**
* **Humidity monitoring**
* **Cooling fan management**
* **Heating system management**
* **Hardware and software alarm systems**
* **Automatic climate control**
* **Multiple temperature control modes**
* **Temperature and humidity history**
* **Temperature statistics and averages**
* **Remote monitoring and management from a mobile device**
* **Customizable thresholds and control parameters**
* **Support for custom hardware and connected equipment**
* **Open-source server and hardware-side software**

The system is designed to be extensible, allowing users to adapt the hardware and control logic to their own environment and requirements.

## Smart Temperature Control

ClimaSense provides an automatic temperature management system with three different control modes:

### Normal

A straightforward threshold-based control mode where the cooling and heating equipment operate according to the configured upper and lower temperature limits.

### Mean Temperature

A control strategy that uses the midpoint between the configured temperature limits as part of the equipment shutdown logic, helping reduce unnecessary switching around the thresholds.

### Balance

A configurable control mode that allows the user to define a balance offset and adjust how far the temperature must move back toward the desired range before the corresponding equipment is turned off.

A summary of the currently selected automation strategy is available at the bottom of the **Automation** page.

## Alarm System

ClimaSense supports both **hardware and software alarms**, with configurable alarm behavior.

The alarm system can be configured according to the user's requirements, including the conditions under which high or low temperatures should trigger an alarm.

> [!NOTE]
> Manually changing the alarm state from the Dashboard changes the alarm configuration to manual control. If automatic alarm behavior is required again, it can be reconfigured from the Settings page.

## Monitoring & History

The application keeps a history of sensor readings and provides tools for analyzing environmental conditions over time.

Users can view:

* Temperature and humidity history
* Climate trend charts
* Average temperature
* Average humidity
* Temperature alerts and abnormal readings

This makes it possible to monitor not only the current environmental state, but also how conditions have changed over time.

## Server & Hardware Connectivity

ClimaSense relies on communication between the mobile application, the server, and the connected hardware.

The application provides connection status indicators in the main Dashboard header, allowing users to check the current status of the **server** and **hardware device**.

> [!WARNING]
> If the application cannot communicate with the server, the information displayed by the application may be outdated or unavailable, and some features may not function correctly. Always verify the server and hardware connection status before relying on the displayed data or automatic control state.

## Synchronization

The synchronization interval between the hardware and server can be configured from the **Settings** page.

Users can adjust the synchronization interval according to their requirements and save the configuration for future use.

## Open Source & Custom Hardware

ClimaSense is intended to be more than a ready-to-use application. The project provides the software and hardware-side source code required to build and customize the system.

Users can assemble their own compatible hardware using commonly available components and adapt the system to their specific needs.

The hardware architecture is not limited to a single use case. Depending on the connected components, ClimaSense can be adapted for applications such as:

* Home climate monitoring
* Greenhouse climate control
* Workspace environmental monitoring
* Cooling and heating automation
* Custom IoT climate-control projects

The detailed hardware requirements, wiring instructions, server setup, application configuration, and development documentation are provided in the following sections of this repository.

## Project Structure

ClimaSense consists of several main components:

* **Mobile Application** — monitoring, configuration, visualization, and remote control
* **Server** — API, data processing, automation logic, configuration management, and communication with the hardware
* **Hardware / Firmware** — sensor reading, equipment control, and communication with the server

Each component can be developed and customized independently while working together as a complete climate management system.



## Development

ClimaSense is developed as an open-source project with the goal of providing a practical, customizable, and accessible climate-management platform.

The source code is available for developers who want to:

* Build their own climate-control system
* Modify the automation logic
* Add new sensors or actuators
* Extend the mobile application
* Customize the server
* Adapt the hardware to a different environment
* Learn from or contribute to the project

Detailed development, installation, hardware assembly, configuration, and deployment instructions are documented in the sections below.




## Hardware

The hardware-side code is written for **Arduino Uno** and **SIM800L**. If you want to modify the hardware configuration, you can adapt the code according to your hardware and server requirements.

### Required Components

* Arduino Uno
* SIM800L
* DHT11 or DHT22 temperature and humidity sensor

### Connections

1. Upload the hardware code to the Arduino.

2. Connect the **GND** of the Arduino, SIM800L, and the 5V power supply together.

3. Connect the **5V output** of the power supply to the **5V pin** of the Arduino power section and to the **VCC pin** of the sensor.

4. Connect the **TX pin of the SIM800L** to **Arduino pin 2**.

5. Connect the **RX pin of the SIM800L** to **Arduino pin 3**.

> [!WARNING]
> The SIM800L serial input voltage is approximately **3.4V**, while the Arduino GPIO output voltage is **5V**. Therefore, you must use a **resistor voltage divider** when connecting the Arduino TX output to the SIM800L RX input.

6. Connect the **signal pin of the temperature sensor** to **Arduino pin 4**.

7. Connect the **VCC and GND pins of the SIM800L** to the power supply through a **voltage regulator/buck converter**. **LM2596** is recommended.

> [!IMPORTANT]
> The safe operating voltage for the SIM800L is approximately **3.5V to 4.3V**. **4V is recommended**.

For stable SIM800L operation, the power supply should be capable of providing approximately **2A of current**.

It is also recommended to place a **1000µF to 3300µF capacitor** across the SIM800L **VCC and GND** pins to improve stability and help prevent voltage drops and SIM800L disconnections when connecting to the cellular network and Internet.

### Relays

The following Arduino pins are assigned to the connected devices:

* **Arduino pin 5:** Cooling fan
* **Arduino pin 6:** Heater
* **Arduino pin 7:** Additional device
* **Arduino pin 8:** Hardware alarm

Arduino pin 7 can be used for an additional device. Automatic control is not implemented for this pin in the current software, but it can be manually controlled.

By default, this device is referred to as the **humidifier** in the application.

Arduino pin 8 is assigned to the **hardware alarm**.

---

## Server

The backend of the application is implemented using **Flask**.

Upload the server files to your desired directory on the server and run `app.py` as a web service.

The database will be automatically created and initialized on the first execution.

You can replace the server root URL in the `app_constants.dart` file. However, the server URL can also be changed and saved directly from the **Settings** section of the application.

---

## Notes

### DHT22

If you are using a **DHT22** sensor, replace the `DHTTYPE` constant in the Arduino code with `DHT22`.

### Server URL

Before uploading the Arduino code, make sure to change the `SERVER_URL` variable to the **root URL of your server**.


---------
**ClimaSense — Monitor. Control. Automate.**