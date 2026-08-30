AT
│
├── آیا خود SIM800 جواب می‌دهد؟
│
AT+CPIN?
│
├── آیا SIM آماده است؟
│
AT+CREG?
│
├── آیا به شبکه موبایل وصل شده؟
│
AT+CSQ
│
├── قدرت سیگنال چقدر است؟
│
AT+CGATT?
│
├── آیا Packet Data/GPRS متصل است؟
│
AT+SAPBR=3,1,"Contype","GPRS"
│
├── نوع اتصال را GPRS کن
│
AT+SAPBR=3,1,"APN","mtnirancell"
│
├── دروازه دیتای ایرانسل
│
AT+SAPBR=1,1
│
├── اتصال GPRS را باز کن
│
AT+SAPBR=2,1
│
├── IP گرفتم؟
│
AT+HTTPINIT
│
├── HTTP را راه‌اندازی کن
│
AT+HTTPPARA="CID",1
│
├── HTTP را روی GPRS شماره 1 بفرست
│
AT+HTTPPARA="URL","..."
│
├── مقصد را تعیین کن
│
AT+HTTPACTION=0
│
└── GET