package com.kdev.climasense

import android.app.NotificationManager
import android.app.Service
import android.content.Context
import android.content.Intent
import android.os.IBinder
import java.net.HttpURLConnection
import java.net.URL
import java.util.Timer
import java.util.TimerTask
import org.json.JSONObject
import kotlin.concurrent.thread

class IotForegroundService : Service() {

    private lateinit var notificationHelper: NotificationHelper
    private var timer: Timer? = null
    private var lastAlarmState = false

    override fun onCreate() {
        super.onCreate()
        notificationHelper = NotificationHelper(this)
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        when (intent?.action) {
            "START_BACKGROUND_TIMER" -> {
                startForeground(
                    NotificationHelper.NOTIF_ID,
                    notificationHelper.buildNotification(
                        temp = "--",
                        humidity = "--",
                        isHardwareConnected = true,
                        isAlarm = false,
                        isAutoMode = true,
                        isAppInForeground = false,
                        shouldTriggerHeadsUp = false
                    )
                )
                startFetchTimer()
            }
            "STOP_BACKGROUND_TIMER" -> {
                stopFetchTimer()
                stopSelf()
            }
        }
        return START_STICKY
    }

    private fun startFetchTimer() {
        stopFetchTimer()
        timer = Timer()

        val prefs = getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
        var intervalSeconds = 5L

        val systemConfigJson = prefs.getString("flutter.system_config", null)
            ?: prefs.getString("flutter.systemConfig", null)

        if (systemConfigJson != null) {
            try {
                val jsonObj = JSONObject(systemConfigJson)
                intervalSeconds = jsonObj.optLong("client_fetch_interval_seconds", 5L)
            } catch (e: Exception) {
                e.printStackTrace()
            }
        }

        timer?.scheduleAtFixedRate(object : TimerTask() {
            override fun run() {
                fetchDataAndEvaluate()
            }
        }, 0, intervalSeconds * 1000)
    }

    private fun stopFetchTimer() {
        timer?.cancel()
        timer = null
    }

    private fun fetchDataAndEvaluate() {
        thread {
            var conn: HttpURLConnection? = null
            try {
                val prefs = getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
                var serverUrl = "http://192.168.1.100:5000"

                val systemConfigJson = prefs.getString("flutter.system_config", null)
                    ?: prefs.getString("flutter.systemConfig", null)

                if (systemConfigJson != null) {
                    val configObj = JSONObject(systemConfigJson)
                    serverUrl = configObj.optString("server_url", serverUrl)
                }

                val url = URL("$serverUrl/api/latest-data")
                conn = (url.openConnection() as HttpURLConnection).apply {
                    requestMethod = "GET"
                    connectTimeout = 4000
                    readTimeout = 4000
                    setRequestProperty("Connection", "close")
                }

                if (conn.responseCode == 200) {
                    val responseText = conn.inputStream.bufferedReader().use { it.readText() }
                    val json = JSONObject(responseText)

                    val sensor = json.optJSONObject("sensor")
                    val temp = sensor?.optDouble("temperature", 0.0) ?: 0.0
                    val humidity = sensor?.optDouble("humidity", 0.0) ?: 0.0

                    val hardware = json.optJSONObject("hardware")
                    val isHardwareConnected = hardware?.optString("status") == "online"

                    val config = json.optJSONObject("config")
                    val maxTemp = config?.optDouble("max_temp", 30.0)
                        ?: config?.optDouble("max_temp", 30.0) ?: 30.0
                    val minTemp = config?.optDouble("min_temp", 15.0)
                        ?: config?.optDouble("min_temp", 15.0) ?: 15.0
                    val alarmType = config?.optString("alarm_type", "both") ?: "both"
                    val alarmTrigger = config?.optString("alarm_trigger", "both") ?: "both"
                    val isAutoMode = config?.optBoolean("is_auto_mode", true) ?: true

                    val isAlarmTriggered = checkIfAlarmShouldTrigger(
                        temp = temp,
                        isHardwareConnected = isHardwareConnected,
                        maxTemp = maxTemp,
                        minTemp = minTemp,
                        alarmType = alarmType,
                        alarmTrigger = alarmTrigger
                    )

                  
                    val shouldTriggerHeadsUp = isAlarmTriggered && !lastAlarmState
                    lastAlarmState = isAlarmTriggered

                    val notification = notificationHelper.buildNotification(
                        temp = String.format("%.1f", temp),
                        humidity = String.format("%.1f", humidity),
                        isHardwareConnected = isHardwareConnected,
                        isAlarm = isAlarmTriggered,
                        isAutoMode = isAutoMode,
                        isAppInForeground = false, 
                        shouldTriggerHeadsUp = shouldTriggerHeadsUp
                    )

                    val manager = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
                    manager.notify(NotificationHelper.NOTIF_ID, notification)

                } else {
                    handleOfflineState()
                }
            } catch (e: Exception) {
                e.printStackTrace()
                handleOfflineState()
            } finally {
                conn?.disconnect()
            }
        }
    }

    private fun checkIfAlarmShouldTrigger(
        temp: Double,
        isHardwareConnected: Boolean,
        maxTemp: Double,
        minTemp: Double,
        alarmType: String,
        alarmTrigger: String
    ): Boolean {
        if (!isHardwareConnected) return false

        val allowsPhoneAlarm = alarmType == "phoneOnly" || alarmType == "both"
        if (!allowsPhoneAlarm) return false

        val isHighTemp = temp > maxTemp
        val isLowTemp = temp < minTemp

        return when (alarmTrigger) {
            "coolerOnly" -> isHighTemp
            "heaterOnly" -> isLowTemp
            "both" -> isHighTemp || isLowTemp
            else -> false
        }
    }

    private fun handleOfflineState() {
        lastAlarmState = false
        val notification = notificationHelper.buildNotification(
            temp = "--",
            humidity = "--",
            isHardwareConnected = false,
            isAlarm = false,
            isAutoMode = false,
            isAppInForeground = false,
            shouldTriggerHeadsUp = false
        )
        val manager = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        manager.notify(NotificationHelper.NOTIF_ID, notification)
    }

    override fun onDestroy() {
        stopFetchTimer()
        super.onDestroy()
    }

    override fun onBind(intent: Intent?): IBinder? = null
}