#include <SoftwareSerial.h>
#include <DHT.h>

#define DHTPIN 4
#define DHTTYPE DHT11
DHT dht(DHTPIN, DHTTYPE);

#define SIM800TX 2
#define SIM800RX 3
SoftwareSerial sim800(SIM800TX, SIM800RX);

#define AlarmPin 5

const int SEND_CYCLE = 15;
int send_cycle = SEND_CYCLE;
const String HOST = "https://testtrader.pythonanywhere.com/get";

float tempSum = 0;
float humSum = 0;
int SensorReadingCount = 0;
void readSensors(float currentTemp, float currentHum) {
  if (!isnan(currentTemp) && !isnan(currentHum)) {
    tempSum += currentTemp;
    humSum += currentHum;
    SensorReadingCount++;
  }
}




void waitForResponse() {
  delay(500);
  while (sim800.available()) {
    Serial.write(sim800.read());
  }
}


bool waitOK(unsigned long timeout = 2000) {
  unsigned long start = millis();
  String r = "";

  while (millis() - start < timeout) {
    while (sim800.available()) {
      char c = sim800.read();
      r += c;
      if (r.indexOf("OK") != -1) return true;
      if (r.indexOf("ERROR") != -1) return false;
    }
  }
  return false;
}

void syncWithServer(float avgTemp, float avgHum) {
  Serial.println(F("\n--- Connecting to PythonAnywhere ---"));

  // 1. پاکسازی کامل
  sim800.println(F("AT+HTTPTERM"));
  delay(500);
  while(sim800.available()) sim800.read();

  sim800.println(F("AT+HTTPINIT"));
  delay(1000);
  waitForResponse();

  // 2. ارسال آدرس به صورت قطعه قطعه (برای حل مشکل قاطی شدن حروف)
  sim800.print(F("AT+HTTPPARA=\"URL\",\""));
  sim800.print(F("http://testtrader.pythonanywhere.com/get")); // استفاده از http برای پایداری بیشتر
  sim800.print(F("?temp="));
  sim800.print(avgTemp);
  sim800.print(F("&hum="));
  sim800.print(avgHum);
  sim800.println(F("\"")); 

  waitOK();
  delay(2000); // زمان کافی برای پردازش آدرس طولانی
  waitForResponse();

  // 3. اجرای درخواست
  sim800.println(F("AT+HTTPACTION=0"));

  unsigned long start = millis();
  bool actionDone = false;
  while (millis() - start < 25000) { 
    if (sim800.available()) {
      String r = sim800.readString();
      Serial.print(r);
      if (r.indexOf(F("+HTTPACTION: 0,200")) != -1) {
        actionDone = true;
        break;
      }
      if (r.indexOf(F("+HTTPACTION: 0,60")) != -1) {
        Serial.println(F("\n[DNS/Network Error] Check Signal/APN"));
        break;
      }
    }
  }

  if (actionDone) {
    sim800.println(F("AT+HTTPREAD"));
    delay(2000);
    if (sim800.available()) {
      String response = sim800.readString();
      parseResponse(response);
    }
  }
  
  sim800.println(F("AT+HTTPTERM"));
  delay(500);
}





bool isAlarm = 0;
String MODE = "UP";
int ThresholdAlarm = 30;
void parseResponse(String raw) {

  int commaIndex = raw.indexOf(',');
  if (commaIndex == -1) return; 

  int startLine = raw.lastIndexOf('\n', commaIndex) + 1;
  String data = raw.substring(startLine);
  data.trim(); 

  Serial.print(F("Final Data to Parse: ")); 
  Serial.println(data);

  int firstComma = data.indexOf(',');
  int secondComma = data.indexOf(',', firstComma + 1);

  if (firstComma != -1 && secondComma != -1) {
    String part1 = data.substring(0, firstComma);
    isAlarm = (part1.toInt() == 1); 

    MODE = data.substring(firstComma + 1, secondComma);
    MODE.trim();

 
    String part3 = data.substring(secondComma + 1);
    ThresholdAlarm = part3.toInt();

    Serial.println(F("<<<< SETTINGS UPDATED >>>>"));
    Serial.print(F("Status: ")); Serial.println(isAlarm ? "ON" : "OFF");
    Serial.print(F("Mode: ")); Serial.println(MODE);
    Serial.print(F("Threshold: ")); Serial.println(ThresholdAlarm);
    Serial.println(F("--------------------------"));
  }

}


void controlHardware(float Temp) {
  if (isAlarm && ((MODE == "UP" && Temp > ThresholdAlarm) || (MODE == "DN" && Temp < ThresholdAlarm))) {
    digitalWrite(AlarmPin, HIGH);
    send_cycle = 3;
  } else {
    digitalWrite(AlarmPin, LOW);
    send_cycle = SEND_CYCLE;
  }
}



//----------------- START ------------------



void setup() {
  Serial.begin(9600);
  dht.begin();

  sim800.begin(9600);
  sim800.println("AT+CIPSHUT");
  delay(1000);

  pinMode(AlarmPin, OUTPUT);

  Serial.println("System Initializing...");
  delay(5000);

  sim800.println("AT+SAPBR=3,1,\"Contype\",\"GPRS\"");
  delay(1000);
  sim800.println("AT+SAPBR=3,1,\"APN\",\"mtnirancell\"");
  delay(1000);
  sim800.println("AT+SAPBR=1,1");
  delay(4000);
  sim800.println("AT+SAPBR=2,1");
  delay(1000);

  // sim800.println(F("AT+HTTPSSL=1"));
  // delay(100);
}

void loop() {
  float currentTemp = dht.readTemperature();
  float currentHum = dht.readHumidity();
  readSensors(currentTemp, currentHum);

  if (SensorReadingCount >= send_cycle) {
    float avgT = tempSum / SensorReadingCount;
    float avgH = humSum / SensorReadingCount;

    syncWithServer(avgT, avgH);

    tempSum = 0;
    humSum = 0;
    SensorReadingCount = 0;
  }

  controlHardware(currentTemp);

  delay(4000);
}
