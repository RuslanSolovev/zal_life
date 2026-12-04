package com.example.zal_life

import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.SystemClock
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import android.os.Vibrator
import android.os.Build
import android.os.VibrationEffect

class MainActivity : FlutterActivity() {

    private val BOOT_CHANNEL = "com.example.zal_life/boot"
    private val VIBRATION_CHANNEL = "com.example.zal_life/vibration"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, BOOT_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "isAfterBoot" -> result.success(wasRebootedSinceLastRun())
                    "markBootChecked" -> {
                        saveCurrentBootTime()
                        result.success(true)
                    }
                    "requestIgnoreBatteryOptimizations" -> {
                        try {
                            val intent = Intent(
                                Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS,
                                Uri.parse("package:$packageName")
                            )
                            intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                            startActivity(intent)
                            result.success(true)
                        } catch (e: Exception) {
                            result.error("BATTERY", e.message, null)
                        }
                    }
                    else -> result.notImplemented()
                }
            }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, VIBRATION_CHANNEL)
            .setMethodCallHandler { call, result ->
                if (call.method == "vibrate") {
                    val args = call.arguments
                    val duration: Long
                    val amplitude: Int
                    if (args is Map<*, *>) {
                        duration = (args["duration"] as? Number)?.toLong() ?: 30L
                        amplitude = (args["amplitude"] as? Number)?.toInt()
                            ?: VibrationEffect.DEFAULT_AMPLITUDE
                    } else {
                        // Backward compatibility — если прилетит просто число
                        duration = (args as? Number)?.toLong() ?: 30L
                        amplitude = VibrationEffect.DEFAULT_AMPLITUDE
                    }
                    triggerVibration(duration, amplitude)
                    result.success(null)
                } else {
                    result.notImplemented()
                }
            }
    }

    private fun triggerVibration(milliseconds: Long, amplitude: Int) {
        val vibrator = getSystemService(Context.VIBRATOR_SERVICE) as? Vibrator
        if (vibrator != null && vibrator.hasVibrator()) {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                val amp = if (vibrator.hasAmplitudeControl() && amplitude in 1..255)
                    amplitude else VibrationEffect.DEFAULT_AMPLITUDE
                vibrator.vibrate(
                    VibrationEffect.createOneShot(milliseconds, amp)
                )
            } else {
                @Suppress("DEPRECATION")
                vibrator.vibrate(milliseconds)
            }
        }
    }

    private fun wasRebootedSinceLastRun(): Boolean {
        val prefs = getSharedPreferences("boot_prefs", Context.MODE_PRIVATE)
        val previousBoot = prefs.getLong("last_boot", 0L)
        val currentBoot = currentBootTime()
        return previousBoot > 0 && (currentBoot - previousBoot) > 10_000L
    }

    private fun saveCurrentBootTime() {
        val prefs = getSharedPreferences("boot_prefs", Context.MODE_PRIVATE)
        prefs.edit().putLong("last_boot", currentBootTime()).apply()
    }

    private fun currentBootTime(): Long {
        return System.currentTimeMillis() - SystemClock.elapsedRealtime()
    }
}