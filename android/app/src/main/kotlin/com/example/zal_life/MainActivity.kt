package com.example.zal_life

import android.Manifest
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.os.SystemClock
import android.os.VibrationEffect
import android.os.Vibrator
import android.provider.Settings
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {

    private val BOOT_CHANNEL      = "com.example.zal_life/boot"
    private val VIBRATION_CHANNEL = "com.example.zal_life/vibration"
    private val STEPS_CHANNEL     = "com.example.zal_life/steps"

    private var stepChannel: MethodChannel? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        stepChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, STEPS_CHANNEL)
        stepChannel?.setMethodCallHandler { call, result ->
            val prefs = getSharedPreferences(StepCounterService.PREFS, Context.MODE_PRIVATE)
            when (call.method) {
                "start"  -> {
                    // Не запускаем сервис без разрешения на Android 14+
                    if (!hasActivityRecognition() && Build.VERSION.SDK_INT >= 34) {
                        result.error("NO_PERMISSION",
                            "ACTIVITY_RECOGNITION не выдано", null)
                        return@setMethodCallHandler
                    }
                    StepCounterService.start(this)
                    result.success(true)
                }
                "stop"   -> { StepCounterService.stop(this); result.success(true) }
                "getToday" ->
                    result.success(prefs.getLong(StepCounterService.KEY_TODAY_STEPS, 0L).toInt())
                "getTotal" ->
                    result.success(prefs.getLong(StepCounterService.KEY_TOTAL_ALLTIME, 0L).toInt())
                "isServiceRunning" -> result.success(StepCounterService.isRunning)
                "hasActivityRecognition" -> result.success(hasActivityRecognition())
                "hasStepSensor" -> result.success(hasStepSensor())
                "getSensorStatus" -> {
                    result.success(mapOf(
                        "activityRecognition" to hasActivityRecognition(),
                        "stepCounter" to hasStepSensor(),
                        "serviceRunning" to StepCounterService.isRunning,
                        "androidSdk" to Build.VERSION.SDK_INT,
                    ))
                }
                "getPendingHistory" -> {
                    val map = mutableMapOf<String, Int>()
                    for ((k, v) in prefs.all) {
                        if (k.startsWith(StepCounterService.PENDING_PREFIX) && v is Long) {
                            map[k.removePrefix(StepCounterService.PENDING_PREFIX)] = v.toInt()
                        }
                    }
                    result.success(map)
                }
                "clearPendingHistory" -> {
                    call.argument<String>("date")?.let {
                        prefs.edit()
                            .remove(StepCounterService.PENDING_PREFIX + it)
                            .apply()
                    }
                    result.success(true)
                }
                else -> result.notImplemented()
            }
        }

        StepCounterBridge.onSteps = { today, total ->
            runOnUiThread {
                stepChannel?.invokeMethod(
                    "onSteps",
                    mapOf("today" to today.toInt(), "total" to total.toInt()),
                )
            }
        }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, BOOT_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "requestIgnoreBatteryOptimizations" -> {
                        try {
                            startActivity(
                                Intent(
                                    Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS,
                                    Uri.parse("package:$packageName"),
                                ).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                            )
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
                        duration = (args as? Number)?.toLong() ?: 30L
                        amplitude = VibrationEffect.DEFAULT_AMPLITUDE
                    }
                    vibrate(duration, amplitude)
                    result.success(null)
                } else result.notImplemented()
            }
    }

    override fun onResume() {
        super.onResume()
        // Запускаем только если есть разрешение (иначе Android 14+ крашит FGS)
        if (hasActivityRecognition() || Build.VERSION.SDK_INT < 34) {
            try { StepCounterService.start(this) }
            catch (e: Exception) {
                android.util.Log.e("MainActivity", "start FGS on resume", e)
            }
        }
    }

    override fun onDestroy() {
        StepCounterBridge.onSteps = null
        super.onDestroy()
    }

    private fun hasActivityRecognition(): Boolean {
        return ContextCompat.checkSelfPermission(
            this, Manifest.permission.ACTIVITY_RECOGNITION
        ) == PackageManager.PERMISSION_GRANTED
    }

    private fun hasStepSensor(): Boolean {
        val sm = getSystemService(Context.SENSOR_SERVICE) as android.hardware.SensorManager
        return sm.getDefaultSensor(android.hardware.Sensor.TYPE_STEP_COUNTER) != null ||
                sm.getDefaultSensor(android.hardware.Sensor.TYPE_STEP_DETECTOR) != null
    }

    private fun vibrate(milliseconds: Long, amplitude: Int) {
        val v = getSystemService(Context.VIBRATOR_SERVICE) as? Vibrator ?: return
        if (!v.hasVibrator()) return
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val amp = if (v.hasAmplitudeControl() && amplitude in 1..255)
                amplitude else VibrationEffect.DEFAULT_AMPLITUDE
            v.vibrate(VibrationEffect.createOneShot(milliseconds, amp))
        } else {
            @Suppress("DEPRECATION") v.vibrate(milliseconds)
        }
    }
}