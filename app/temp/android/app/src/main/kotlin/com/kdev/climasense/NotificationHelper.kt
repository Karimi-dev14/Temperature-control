package com.kdev.climasense

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.content.res.Configuration
import android.graphics.Color
import android.os.Build
import android.widget.RemoteViews
import androidx.core.app.NotificationCompat
import org.json.JSONObject
import java.util.Locale

class NotificationHelper(private val context: Context) {

    companion object {
        const val CHANNEL_NORMAL = "climasense_normal_channel"
        const val CHANNEL_ALARM = "climasense_alarm_channel"
        const val NOTIF_ID = 1001
    }

    init {
        createNotificationChannels()
    }

    private fun createNotificationChannels() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val manager = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager

            val normalChannel = NotificationChannel(
                CHANNEL_NORMAL,
                "Climate Monitoring Normal",
                NotificationManager.IMPORTANCE_LOW
            ).apply {
                setSound(null, null)
                enableVibration(false)
            }

            val alarmChannel = NotificationChannel(
                CHANNEL_ALARM,
                "Climate Alarm Alerts",
                NotificationManager.IMPORTANCE_HIGH
            ).apply {
                enableVibration(true)
                vibrationPattern = longArrayOf(0, 500, 200, 500)
            }

            manager.createNotificationChannel(normalChannel)
            manager.createNotificationChannel(alarmChannel)
        }
    }

    fun getSavedLanguageCode(): String {
        val prefs = context.getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
        val systemConfigJson = prefs.getString("flutter.system_config", null) 
            ?: prefs.getString("flutter.systemConfig", null)

        if (systemConfigJson != null) {
            try {
                val jsonObject = JSONObject(systemConfigJson)
                if (jsonObject.has("language_code")) {
                    return jsonObject.getString("language_code")
                }
            } catch (e: Exception) {
                e.printStackTrace()
            }
        }
        return prefs.getString("flutter.language_code", "fa") ?: "fa"
    }

    fun buildNotification(
        temp: String,
        humidity: String,
        isHardwareConnected: Boolean,
        isAlarm: Boolean,
        isAutoMode: Boolean = true,
        isAppInForeground: Boolean = false,
        shouldTriggerHeadsUp: Boolean = false
    ): Notification {

        val languageCode = getSavedLanguageCode()
        val locale = Locale(if (languageCode.startsWith("fa")) "fa" else "en")

        val config = Configuration(context.resources.configuration).apply {
            setLocale(locale)
            setLayoutDirection(locale)
        }
        val localizedContext = context.createConfigurationContext(config)

        val views = RemoteViews(context.packageName, R.layout.notification_custom)

        views.setTextViewText(R.id.tv_title, localizedContext.getString(R.string.notif_title))
        views.setTextViewText(R.id.tv_label_temp, localizedContext.getString(R.string.label_temp))
        views.setTextViewText(R.id.tv_label_humidity, localizedContext.getString(R.string.label_humidity))
        views.setTextViewText(R.id.tv_label_auto_mode, localizedContext.getString(R.string.label_auto_mode))

        val statusRes = if (isHardwareConnected) R.string.status_online else R.string.status_offline
        views.setTextViewText(R.id.tv_status_badge, localizedContext.getString(statusRes))
        views.setTextColor(R.id.tv_status_badge, if (isHardwareConnected) Color.parseColor("#10B981") else Color.parseColor("#EF4444"))

        val autoRes = if (isAutoMode) R.string.state_on else R.string.state_off
        views.setTextViewText(R.id.tv_auto_mode, localizedContext.getString(autoRes))
        views.setTextColor(R.id.tv_auto_mode, if (isAutoMode) Color.parseColor("#34D399") else Color.parseColor("#94A3B8"))

        views.setTextViewText(R.id.tv_temp, if (temp == "--") "--" else "$temp°C")
        views.setTextViewText(R.id.tv_humidity, if (humidity == "--") "--" else "$humidity%")

        if (isAlarm) {
            views.setInt(R.id.notif_main_container, "setBackgroundResource", R.drawable.bg_notif_glass_alarm)
            views.setTextColor(R.id.tv_temp, Color.parseColor("#F97316"))
        } else {
            views.setInt(R.id.notif_main_container, "setBackgroundResource", R.drawable.bg_notif_glass_normal)
            views.setTextColor(R.id.tv_temp, Color.parseColor("#38BDF8"))
        }

        val channelId = if (isAlarm && !isAppInForeground && shouldTriggerHeadsUp) {
            CHANNEL_ALARM
        } else {
            CHANNEL_NORMAL
        }

        val contentIntent = Intent(context, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP
        }
        val pendingIntent = PendingIntent.getActivity(
            context,
            0,
            contentIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        val iconRes = context.resources.getIdentifier("ic_notification", "drawable", context.packageName)
            .let { if (it != 0) it else android.R.drawable.stat_sys_warning }

        val statusText = if (isHardwareConnected) 
            localizedContext.getString(R.string.status_online) 
        else 
            localizedContext.getString(R.string.status_offline)
        
        val summaryText = "$temp°C | $humidity%"

        val builder = NotificationCompat.Builder(context, channelId)
            .setSmallIcon(iconRes)
            .setContentTitle(localizedContext.getString(R.string.notif_title))
            .setContentText("$summaryText ($statusText)")
            
            .setCustomContentView(views)
            .setCustomBigContentView(views)
            .setCustomHeadsUpContentView(views)
            .setContentIntent(pendingIntent)
            .setOngoing(true)
            .setOnlyAlertOnce(!shouldTriggerHeadsUp)

        if (channelId == CHANNEL_ALARM) {
            builder.setPriority(NotificationCompat.PRIORITY_MAX)
                .setCategory(NotificationCompat.CATEGORY_ALARM)
                .setDefaults(Notification.DEFAULT_VIBRATE)
        } else {
            builder.setPriority(NotificationCompat.PRIORITY_LOW)
        }

        return builder.build()
    }
}