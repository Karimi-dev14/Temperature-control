#include <SoftwareSerial.h>
#include <DHT.h>
#include <ArduinoJson.h>

#define DHTPIN 4
#define DHTTYPE DHT11
DHT dht(DHTPIN, DHTTYPE);

#define SIM800TX 2
#define SIM800RX 3
SoftwareSerial sim800(SIM800TX, SIM800RX);

#define FAN_PIN 5
#define HEATER_PIN 6
#define HUMIDIFIER_PIN 7
#define ALARM_PIN 8

#define APN "mtnirancell"

const String SERVER_URL =
  "http://sensor-proxy.test-majazy.workers.dev/";

int current_interval_seconds = 30;

float tempSum = 0;
float humSum = 0;
int sensorReadingCount = 0;

unsigned long lastSensorReadTime = 0;
unsigned long lastServerSyncTime = 0;


bool sim800Ready = false;
unsigned long lastSIM800RecoveryAttempt = 0;


// SIM800 HELPERS

void clearSIM800Buffer() {
  while (sim800.available()) {
    sim800.read();
  }
}


bool waitForText(const char* expected, unsigned long timeout = 3000) {

  unsigned long start = millis();
  String response = "";

  while (millis() - start < timeout) {

    while (sim800.available()) {

      char c = sim800.read();

      Serial.write(c);

      response += c;

      if (response.indexOf(expected) != -1) {
        return true;
      }
    }
  }

  return false;
}



bool sendCommandAndWaitOK(const char* command, unsigned long timeout = 3000) {

  clearSIM800Buffer();

  Serial.print(F(">> "));
  Serial.println(command);

  sim800.println(command);

  bool result = waitForText("OK", timeout);

  if (!result) {
    Serial.println(F("\n[!] No OK response"));
  }

  return result;
}



bool waitForNetworkRegistration(unsigned long timeout = 60000) {
  unsigned long start = millis();

  Serial.println(F("\n[SIM800] Waiting for network registration..."));

  while (millis() - start < timeout) {

    clearSIM800Buffer();

    sim800.println(F("AT+CREG?"));

    unsigned long checkStart = millis();
    String response = "";

    while (millis() - checkStart < 3000) {

      while (sim800.available()) {
        char c = sim800.read();
        Serial.write(c);
        response += c;
      }
    }

    // Registered on home network
    if (response.indexOf("+CREG: 0,1") != -1 || response.indexOf("+CREG: 1,1") != -1) {

      Serial.println(F("\n[+] SIM800 registered on network"));
      return true;
    }

    // Registered while roaming
    if (response.indexOf("+CREG: 0,5") != -1 || response.indexOf("+CREG: 1,5") != -1) {

      Serial.println(F("\n[+] SIM800 registered on network (ROAMING)"));
      return true;
    }

    Serial.println(F("[SIM800] Still searching for network..."));
    delay(1000);
  }

  Serial.println(F("\n[!] Network registration timeout"));
  return false;
}


String readHTTPResponse(int dataLength) {

  if (dataLength <= 0) return "";

  clearSIM800Buffer();
  sim800.println(F("AT+HTTPREAD"));

  String header = "";
  bool headerReceived = false;
  unsigned long timeout = millis() + 5000;

  while (millis() < timeout) {

    if (sim800.available()) {
      char c = sim800.read();
      Serial.write(c);

      header += c;

      int colon = header.indexOf("+HTTPREAD:");
      if (colon != -1) {
        int lineEnd = header.indexOf('\n', colon);


        if (lineEnd != -1) {
          headerReceived = true;
          break;
        }
      }
    }
  }

  if (!headerReceived) {
    Serial.println(F("[!] HTTPREAD header not received"));
    return "";
  }

  String body = "";
  body.reserve(dataLength);
  unsigned long bodyTimeout = millis() + 5000;

  while (body.length() < dataLength && millis() < bodyTimeout) {

    if (sim800.available()) {
      body += (char)sim800.read();
    }
  }

  if (body.length() != dataLength) {
    Serial.println(F("[!] Incomplete HTTP response"));
    return "";
  }

  return body;
}


// SERVER


bool syncWithServer(float avgTemp, float avgHum) {

  Serial.println(F("\n--- Syncing with Server (POST JSON) ---"));


  // Create Payload

  StaticJsonDocument<128> docOut;

  docOut["temperature"] =
    round(avgTemp * 10.0) / 10.0;

  docOut["humidity"] =
    round(avgHum * 10.0) / 10.0;


  String jsonPayload;

  serializeJson(docOut, jsonPayload);

  Serial.print(F("Payload: "));
  Serial.println(jsonPayload);


  Serial.println(F("1. Sending HTTPTERM"));

  clearSIM800Buffer();
  sim800.println(F("AT+HTTPTERM"));
  delay(500);

  while (sim800.available()) {
    Serial.write(sim800.read());
  }


  // Serial.println(F("2. Sending HTTPINIT & SSL"));

  // clearSIM800Buffer();
  // sim800.println(F("AT+HTTPSSL=1"));
  // waitForText("OK", 2000);


  Serial.println(F("2. Sending HTTPINIT"));

  clearSIM800Buffer();
  sim800.println(F("AT+HTTPINIT"));

  if (!waitForText("OK", 3000)) {
    Serial.println(F("[!] HTTPINIT failed"));
    sim800.println(F("AT+HTTPTERM"));
    return false;
  }


  Serial.println(F("3. Sending URL"));

  clearSIM800Buffer();
  sim800.print(F("AT+HTTPPARA=\"URL\",\""));
  sim800.print(SERVER_URL);
  sim800.println(F("\""));

  if (!waitForText("OK", 3000)) {
    Serial.println(F("[!] URL configuration failed"));
    sim800.println(F("AT+HTTPTERM"));
    delay(300);
    return false;
  }



  Serial.println(F("4. Sending CONTENT"));

  clearSIM800Buffer();
  sim800.println(
    F("AT+HTTPPARA=\"CONTENT\",\"application/json\""));

  if (!waitForText("OK", 3000)) {
    Serial.println(F("[!] CONTENT configuration failed"));
    sim800.println(F("AT+HTTPTERM"));
    delay(300);
    return false;
  }



  Serial.println(F("5. Sending HTTPDATA"));

  clearSIM800Buffer();
  sim800.print(F("AT+HTTPDATA="));
  sim800.print(jsonPayload.length());
  sim800.println(F(",10000"));

  // IMPORTANT:
  // SIM800 should respond with DOWNLOAD.
  if (!waitForText("DOWNLOAD", 5000)) {
    Serial.println(F("[!] SIM800 did not enter DATA mode"));
    sim800.println(F("AT+HTTPTERM"));
    delay(300);
    return false;
  }


  Serial.println(F("\n6. SIM800 READY FOR DATA"));
  Serial.print(F("Sending JSON: "));
  Serial.println(jsonPayload);

  clearSIM800Buffer();
  sim800.print(jsonPayload);

  if (!waitForText("OK", 5000)) {
    Serial.println(F("\n[!] JSON was not accepted by SIM800"));
    sim800.println(F("AT+HTTPTERM"));
    delay(300);
    return false;
  }

  Serial.println(F("\n[+] JSON accepted by SIM800"));



  Serial.println(F("7. Sending HTTPACTION"));

  clearSIM800Buffer();
  sim800.println(F("AT+HTTPACTION=1"));
  Serial.println(F("[+] Waiting for HTTPACTION response..."));

  unsigned long startAction = millis();
  bool actionReceived = false;
  int httpStatus = -1;
  int dataLength = -1;
  String actionResponse = "";

  while (millis() - startAction < 30000) {
    while (sim800.available()) {

      char c = sim800.read();
      Serial.write(c);
      actionResponse += c;

      // +HTTPACTION: 1,200,45
      int index = actionResponse.indexOf("+HTTPACTION:");

      if (index != -1) {
        int lineEnd = actionResponse.indexOf('\n', index);

        if (lineEnd != -1) {
          String line = actionResponse.substring(index, lineEnd);
          line.trim();

          Serial.print(F("\n[HTTPACTION] "));
          Serial.println(line);

          int firstComma = line.indexOf(',');
          int secondComma = line.indexOf(',', firstComma + 1);

          if (firstComma != -1 && secondComma != -1) {

            // String method = line.substring(12, firstComma);
            String status = line.substring(firstComma + 1, secondComma);
            String length = line.substring(secondComma + 1);

            // method.trim();
            status.trim();
            length.trim();

            httpStatus = status.toInt();
            dataLength = length.toInt();
            actionReceived = true;

            Serial.print(F("[+] HTTP Status Code: "));
            Serial.println(httpStatus);

            Serial.print(F("[+] Response Length: "));
            Serial.println(dataLength);

            break;
          }
        }
      }
    }

    if (actionReceived) break;
  }



  // HTTPACTION result

  if (!actionReceived) {

    Serial.println(
      F("\n[!] No HTTPACTION response received"));

    sim800.println(F("AT+HTTPTERM"));
    delay(500);
    return false;
  }


  if (httpStatus == 200) {
    Serial.println(F("[+] HTTP POST successful"));
    Serial.println(F("8. Reading server response"));

    String responseBody = readHTTPResponse(dataLength);
    responseBody.trim();

    if (responseBody.length() > 0) {

      Serial.print(F("Server response: "));
      Serial.println(responseBody);
      parseAndApplyServerResponse(responseBody);

    } else {
      Serial.println(F("[!] Empty HTTP response"));
    }
  } else {

    Serial.print(F("[!] HTTP Status Code: "));
    Serial.println(httpStatus);
    Serial.println(F("[!] HTTP POST was not successful"));

    clearSIM800Buffer();
    sim800.println(F("AT+HTTPTERM"));
    delay(500);
    return false;
  }


  Serial.println(F("9. Sending HTTPTERM"));

  clearSIM800Buffer();
  sim800.println(F("AT+HTTPTERM"));
  delay(500);

  while (sim800.available()) {
    Serial.write(sim800.read());
  }

  return true;
}



// SERVER RESPONSE PARSER

void parseAndApplyServerResponse(String rawJson) {

  Serial.print(F("Raw Server Response: "));
  Serial.println(rawJson);

  StaticJsonDocument<256> docIn;
  DeserializationError error = deserializeJson(docIn, rawJson);

  if (error) {
    Serial.print(F("[!] JSON Parsing Failed: "));
    Serial.println(error.f_str());
    return;
  }



  JsonObject relays = docIn["relays"];
  if (!relays.isNull()) {

    bool fanState =
      relays["fan"].as<int>() == 1;

    bool heaterState =
      relays["heater"].as<int>() == 1;

    bool humidifierState =
      relays["humidifier"].as<int>() == 1;

    bool alarmState =
      relays["alarm"].as<int>() == 1;

    digitalWrite(FAN_PIN, fanState ? HIGH : LOW);
    digitalWrite(HEATER_PIN, heaterState ? HIGH : LOW);
    digitalWrite(HUMIDIFIER_PIN, humidifierState ? HIGH : LOW);
    digitalWrite(ALARM_PIN, alarmState ? HIGH : LOW);
  }


  if (docIn.containsKey("interval")) {

    int newInterval = docIn["interval"].as<int>();

    if (newInterval >= 5 && newInterval <= 300) {
      current_interval_seconds = newInterval;

      Serial.print(F("[+] Dynamic Sync Interval Updated: "));
      Serial.println(current_interval_seconds);
    }
  }
}



bool initializeSIM800() {

  // make sure SIM800 is responding
  Serial.println(F("[SIM800] Checking modem..."));

  bool modemReady = false;

  for (int i = 0; i < 10; i++) {

    clearSIM800Buffer();
    sim800.println(F("AT"));

    if (waitForText("OK", 2000)) {
      modemReady = true;
      Serial.println(F("[+] SIM800 is responding"));
      break;
    }

    Serial.println(F("[SIM800] Modem not ready, retrying..."));
    delay(1000);
  }

  if (!modemReady) {
    Serial.println(F("[!] SIM800 did not respond"));
    return false;
  }



  // WAIT FOR NETWORK

  if (!waitForNetworkRegistration(60000)) {
    Serial.println(F("[!] Network registration failed"));
    return false;
  }



  // GPRS initialization

  Serial.println(F("AT+CIPSHUT"));
  clearSIM800Buffer();
  sim800.println(F("AT+CIPSHUT"));
  delay(1000);

  while (sim800.available()) {
    Serial.write(sim800.read());
  }


  // GPRS type

  Serial.println(F("AT+SAPBR=3,1,\"Contype\",\"GPRS\""));
  clearSIM800Buffer();
  sim800.println(F("AT+SAPBR=3,1,\"Contype\",\"GPRS\""));
  waitForText("OK", 3000);


  // APN

  Serial.println(F("AT+SAPBR=3,1,\"APN\",\"APN-NAME\""));
  clearSIM800Buffer();
  sim800.print(F("AT+SAPBR=3,1,\"APN\",\""));
  sim800.print(APN);
  sim800.println(F("\""));
  waitForText("OK", 3000);


  // Open GPRS bearer

  Serial.println(F("AT+SAPBR=1,1"));
  clearSIM800Buffer();
  sim800.println(F("AT+SAPBR=1,1"));


  bool gprsOpened = waitForText("OK", 10000);


  if (!gprsOpened) {
    Serial.println(F("[!] SAPBR open did not return OK"));
    return false;
  } else {
    Serial.println(F("[+] GPRS bearer opened"));
  }


  Serial.println(F("AT+SAPBR=2,1"));
  clearSIM800Buffer();
  sim800.println(F("AT+SAPBR=2,1"));

  bool bearerStatus = waitForText("+SAPBR:", 3000);

  if (bearerStatus) {
    Serial.println(F("\n[+] GPRS bearer status received"));
  } else {
    Serial.println(F("\n[!] Could not read GPRS bearer status"));
  }

  Serial.println(F("\n[✓] GPRS initialization sequence completed."));

  return true;
}


// SETUP
// ================================================================

void setup() {

  Serial.begin(9600);
  sim800.begin(9600);
  dht.begin();

  pinMode(FAN_PIN, OUTPUT);
  pinMode(HEATER_PIN, OUTPUT);
  pinMode(HUMIDIFIER_PIN, OUTPUT);
  pinMode(ALARM_PIN, OUTPUT);

  digitalWrite(FAN_PIN, LOW);
  digitalWrite(HEATER_PIN, LOW);
  digitalWrite(HUMIDIFIER_PIN, LOW);
  digitalWrite(ALARM_PIN, LOW);

  Serial.println(F("System Initializing... Setting up SIM800L GPRS"));
  delay(2000);

  sim800Ready = initializeSIM800();
}


// ================================================================
// LOOP


void loop() {
  unsigned long currentMillis = millis();

  // SENSOR READING

  if (currentMillis - lastSensorReadTime >= 2000) {

    lastSensorReadTime = currentMillis;

    float t = dht.readTemperature();
    float h = dht.readHumidity();

    Serial.print(F("DHT -> T="));
    Serial.print(t);
    Serial.print(F(" H="));
    Serial.println(h);

    if (!isnan(t) && !isnan(h)) {

      tempSum += t;
      humSum += h;

      sensorReadingCount++;

      Serial.print(F("Sensor -> T: "));
      Serial.print(t, 2);
      Serial.print(F(" | H: "));
      Serial.println(h, 2);
    }
  }




  // SERVER SYNC

  if (!sim800Ready) {
    if (currentMillis - lastSIM800RecoveryAttempt >= 10000) {
      lastSIM800RecoveryAttempt = millis();
      sim800Ready = initializeSIM800();
    }

    return;
  }



  if (currentMillis - lastServerSyncTime >= (unsigned long)current_interval_seconds * 1000) {

    lastServerSyncTime = currentMillis;
    if (sensorReadingCount > 0) {

      float avgTemp = tempSum / sensorReadingCount;
      float avgHum = humSum / sensorReadingCount;


      Serial.println();
      Serial.print(F("Average -> T: "));
      Serial.print(avgTemp, 2);
      Serial.print(F(" | H: "));
      Serial.println(avgHum, 2);


      bool success = syncWithServer(avgTemp, avgHum);

      if (!success) {
        Serial.println(F("[!] SIM800 communication failed"));
        sim800Ready = false;
      }


      tempSum = 0;
      humSum = 0;
      sensorReadingCount = 0;
    }
  }
}