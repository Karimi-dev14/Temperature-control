package com.kdev.climasense

import android.content.Intent
import androidx.annotation.NonNull
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity: FlutterActivity() {
    private val CHANNEL = "com.example.temp/notification_channel"

    override fun configureFlutterEngine(@NonNull flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "updateNotificationFromFlutter" -> {
                    val temp = call.argument<String>("temp") ?: "--"
                    val humidity = call.argument<String>("humidity") ?: "--"
                    val isHardwareConnected = call.argument<Boolean>("isHardwareConnected") ?: false
                    val isAlarm = call.argument<Boolean>("isAlarm") ?: false
                    val isAutoMode = call.argument<Boolean>("isAutoMode") ?: true

                    val helper = NotificationHelper(this)
                    
                    if (isHardwareConnected) {
                        val notif = helper.buildNotification(
                            temp = temp, 
                            humidity = humidity, 
                            isHardwareConnected = true, 
                            isAlarm = isAlarm,
                            isAutoMode = isAutoMode,
                            isAppInForeground = true,
                            shouldTriggerHeadsUp = false
                        )
                        val manager = getSystemService(NOTIFICATION_SERVICE) as android.app.NotificationManager
                        manager.notify(NotificationHelper.NOTIF_ID, notif)
                    } else {
                        val manager = getSystemService(NOTIFICATION_SERVICE) as android.app.NotificationManager
                        manager.cancel(NotificationHelper.NOTIF_ID)
                    }

                    result.success(true)
                }
                else -> result.notImplemented()
            }
        }
    }

    override fun onStop() {
        super.onStop()
        val intent = Intent(this, IotForegroundService::class.java).apply {
            action = "START_BACKGROUND_TIMER"
        }
        startService(intent)
    }

    override fun onStart() {
        super.onStart()
        val intent = Intent(this, IotForegroundService::class.java).apply {
            action = "STOP_BACKGROUND_TIMER"
        }
        startService(intent)
    }
}