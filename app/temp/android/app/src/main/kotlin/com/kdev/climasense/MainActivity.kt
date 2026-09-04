package com.kdev.climasense

import android.Manifest
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import android.os.Bundle
import androidx.annotation.NonNull
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity: FlutterActivity() {
    private val CHANNEL = "com.kdev.climasense/notification_channel"
    private val NOTIF_PERM_REQUEST_CODE = 1001

    override fun configureFlutterEngine(@NonNull flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "updateNotificationFromFlutter" -> {
                    
                    IotForegroundService.lastFlutterUpdateTimestamp = System.currentTimeMillis()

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

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        checkAndRequestNotificationPermission()
        ensureForegroundServiceRunning()
    }

    private fun ensureForegroundServiceRunning() {
        val intent = Intent(this, IotForegroundService::class.java)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            startForegroundService(intent)
        } else {
            startService(intent)
        }
    }

    private fun checkAndRequestNotificationPermission() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            if (ContextCompat.checkSelfPermission(this, Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED) {
                ActivityCompat.requestPermissions(
                    this,
                    arrayOf(Manifest.permission.POST_NOTIFICATIONS),
                    NOTIF_PERM_REQUEST_CODE
                )
            }
        }
    }
}