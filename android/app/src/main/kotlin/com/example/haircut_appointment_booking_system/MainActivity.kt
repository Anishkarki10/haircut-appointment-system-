package com.example.haircut_appointment_booking_system

import android.app.NotificationManager
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.provider.Settings
import androidx.core.app.NotificationManagerCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        GoogleAccountPicker(this).attach(flutterEngine)

        // Check notification access and the appointment channel after returning.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "kapaltime/reminders")
            .setMethodCallHandler { call, result ->
                try {
                    when (call.method) {
                        "status" -> {
                            val importance = if (Build.VERSION.SDK_INT >= 26) {
                                (getSystemService(NOTIFICATION_SERVICE) as NotificationManager)
                                    .getNotificationChannel("customer_reminder")?.importance
                            } else null

                            result.success(mapOf(
                                "alerts" to NotificationManagerCompat.from(this).areNotificationsEnabled(),
                                "blocked" to (importance == NotificationManager.IMPORTANCE_NONE),
                                "quiet" to (importance != null && importance < NotificationManager.IMPORTANCE_HIGH)
                            ))
                        }
                        "notifications", "channel" -> result.success(openSettings(call.method))
                        else -> result.notImplemented()
                    }
                } catch (error: Exception) {
                    result.error("settings_unavailable", "Cannot access Android settings", null)
                }
            }
    }

    // Some phones only provide the general settings page for the app.
    private fun openSettings(page: String): Boolean {
        val uri = Uri.parse("package:$packageName")
        val options = mutableListOf<Intent>()
        if (Build.VERSION.SDK_INT >= 26) {
            if (page == "channel") {
                options.add(Intent(Settings.ACTION_CHANNEL_NOTIFICATION_SETTINGS)
                    .putExtra(Settings.EXTRA_APP_PACKAGE, packageName)
                    .putExtra(Settings.EXTRA_CHANNEL_ID, "customer_reminder"))
            }
            options.add(Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS)
                .putExtra(Settings.EXTRA_APP_PACKAGE, packageName))
        }
        options.add(Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, uri))
        for (option in options) {
            if (runCatching { startActivity(option) }.isSuccess) return true
        }
        return false
    }
}