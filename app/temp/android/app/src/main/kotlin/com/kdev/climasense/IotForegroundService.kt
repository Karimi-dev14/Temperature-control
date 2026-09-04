package com.kdev.climasense

import android.app.NotificationManager
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.os.Build
import android.os.IBinder
import java.io.InputStream
import java.net.HttpURLConnection
import java.net.URL
import java.util.concurrent.Executors
import java.util.concurrent.ScheduledExecutorService
import java.util.concurrent.TimeUnit
import org.json.JSONObject

class IotForegroundService : Service() {

    private lateinit var notificationHelper: NotificationHelper
    private var scheduler: ScheduledExecutorService? = null
    private var lastAlarmState = false

    companion object {
        @Volatile
        var lastFlutterUpdateTimestamp: Long = 0L
        private const val DART_INACTIVE_THRESHOLD_MS = 10000L // 10 seconds
    }

    override fun onCreate() {
        super.onCreate()
        notificationHelper = NotificationHelper(this)
        System.setProperty("http.keepAlive", "false")
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        val initialNotification = notificationHelper.buildNotification(
            temp = "--",
            humidity = "--",
            isHardwareConnected = false,
            isAlarm = false,
            isAutoMode = true,
            isAppInForeground = false,
            shouldTriggerHeadsUp = false
        )

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            startForeground(
                NotificationHelper.NOTIF_ID,
                initialNotification,
                ServiceInfo.FOREGROUND_SERVICE_TYPE_DATA_SYNC
            )
        } else {
            startForeground(NotificationHelper.NOTIF_ID, initialNotification)
        }

        startFetchScheduler()
        return START_STICKY
    }

    override fun onTaskRemoved(rootIntent: Intent?) {
        super.onTaskRemoved(rootIntent)
        lastFlutterUpdateTimestamp = 0L
        
        if (scheduler == null || scheduler?.isShutdown == true) {
            startFetchScheduler()
        }
    }

    private fun startFetchScheduler() {
        stopFetchScheduler()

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

        scheduler = Executors.newSingleThreadScheduledExecutor()
        scheduler?.scheduleAtFixedRate({
            val isDartAlive = (System.currentTimeMillis() - lastFlutterUpdateTimestamp) < DART_INACTIVE_THRESHOLD_MS
            if (!isDartAlive) {
                executeFetchWithRetry(retryCount = 2)
            }
        }, 0, intervalSeconds, TimeUnit.SECONDS)
    }

    private fun stopFetchScheduler() {
        scheduler?.shutdownNow()
        scheduler = null
    }

    private fun executeFetchWithRetry(retryCount: Int) {
        val success = fetchDataAndEvaluate()
        if (!success && retryCount > 0) {
            try { Thread.sleep(500) } catch (_: Exception) {}
            executeFetchWithRetry(retryCount - 1)
        }
    }

    private fun fetchDataAndEvaluate(): Boolean {
        var conn: HttpURLConnection? = null
        var inputStream: InputStream? = null
        try {
            val prefs = getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
            var serverUrl = "http://192.168.1.100:5000"

            val systemConfigJson = prefs.getString("flutter.system_config", null)
                ?: prefs.getString("flutter.systemConfig", null)

            if (systemConfigJson != null) {
                val configObj = JSONObject(systemConfigJson)
                serverUrl = configObj.optString("server_url", serverUrl)
            }

            val url = URL("$serverUrl/api/latest-data?t=${System.currentTimeMillis()}")
            conn = (url.openConnection() as HttpURLConnection).apply {
                requestMethod = "GET"
                connectTimeout = 3000
                readTimeout = 3000
                setRequestProperty("Connection", "close")
                setRequestProperty("Cache-Control", "no-cache, no-store, must-revalidate")
                setRequestProperty("Pragma", "no-cache")
                setRequestProperty("Accept-Encoding", "identity")
                useCaches = false
                defaultUseCaches = false
                instanceFollowRedirects = false
            }

            val responseCode = conn.responseCode
            if (responseCode == 200) {
                inputStream = conn.inputStream
                val responseText = inputStream.bufferedReader().use { it.readText() }
                val json = JSONObject(responseText)

                val sensor = json.optJSONObject("sensor")
                val temp = sensor?.optDouble("temperature", 0.0) ?: 0.0
                val humidity = sensor?.optDouble("humidity", 0.0) ?: 0.0

                val hardware = json.optJSONObject("hardware")
                val isHardwareConnected = hardware?.optString("status") == "online"

                val config = json.optJSONObject("config")
                val maxTemp = config?.optDouble("max_temp", 30.0) ?: 30.0
                val minTemp = config?.optDouble("min_temp", 15.0) ?: 15.0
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
                return true
            } else {
                handleOfflineState()
                return false
            }
        } catch (e: Exception) {
            return false
        } finally {
            try {
                inputStream?.close()
            } catch (_: Exception) {}
            conn?.disconnect()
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
        stopFetchScheduler()
        super.onDestroy()
    }

    override fun onBind(intent: Intent?): IBinder? = null
}