package com.example.zal_life

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import android.os.Build
import android.os.IBinder
import android.util.Log
import java.util.Calendar

class StepCounterService : Service(), SensorEventListener {

    companion object {
        private const val TAG = "StepCounterSvc"
        private const val CHANNEL_ID = "step_counter_channel"
        private const val NOTIFICATION_ID = 1001
        private const val ACTION_START = "com.example.zal_life.START_STEPS"
        private const val ACTION_STOP  = "com.example.zal_life.STOP_STEPS"

        const val PREFS = "step_counter_prefs"
        const val KEY_LAST_SENSOR    = "last_sensor_value"
        const val KEY_TODAY_BASELINE = "today_baseline"
        const val KEY_TODAY_STEPS    = "today_steps"
        const val KEY_TODAY_DATE     = "today_date"
        const val KEY_TOTAL_ALLTIME  = "total_alltime"

        const val PENDING_PREFIX     = "pending_hist_"

        /** Публичный флаг для MainActivity.isServiceRunning(). */
        @Volatile var isRunning: Boolean = false
            private set

        fun start(context: Context) {
            val i = Intent(context, StepCounterService::class.java)
                .apply { action = ACTION_START }
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                context.startForegroundService(i)
            } else {
                context.startService(i)
            }
        }

        fun stop(context: Context) {
            context.startService(
                Intent(context, StepCounterService::class.java)
                    .apply { action = ACTION_STOP }
            )
        }
    }

    private lateinit var sensorManager: SensorManager
    private lateinit var prefs: SharedPreferences
    private var stepCounter: Sensor? = null
    private var stepDetector: Sensor? = null
    private var sensorsRegistered = false

    // троттлинг
    private var lastPushAt = 0L
    private var lastNotifyAt = 0L
    private var lastNotifSteps = 0L
    private var lastPushSteps = 0L

    override fun onCreate() {
        super.onCreate()
        prefs = getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        sensorManager = getSystemService(Context.SENSOR_SERVICE) as SensorManager
        stepCounter  = sensorManager.getDefaultSensor(Sensor.TYPE_STEP_COUNTER)
        stepDetector = sensorManager.getDefaultSensor(Sensor.TYPE_STEP_DETECTOR)
        createNotificationChannel()
        Log.d(TAG, "created. counter=$stepCounter detector=$stepDetector")
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        if (intent?.action == ACTION_STOP) {
            stopSelf()
            return START_NOT_STICKY
        }

        // Android 14+: без ACTIVITY_RECOGNITION startForeground(HEALTH) крашится
        if (Build.VERSION.SDK_INT >= 34 && !hasActivityRecognition()) {
            Log.e(TAG, "❌ ACTIVITY_RECOGNITION не выдано — FGS не стартуем")
            stopSelf()
            return START_NOT_STICKY
        }

        if (!startForegroundSafely()) {
            Log.e(TAG, "❌ startForeground failed — останавливаемся")
            stopSelf()
            return START_NOT_STICKY
        }

        // Нет сенсора (бывает без ACTIVITY_RECOGNITION на Android 14+)
        if (stepCounter == null && stepDetector == null) {
            Log.e(TAG, "❌ step sensor недоступен (нет разрешения?)")
            showErrorNotification("Датчик шагов недоступен. Разрешите физическую активность.")
            stopSelf()
            return START_NOT_STICKY
        }

        startSensors()
        isRunning = true
        return START_STICKY
    }

    private fun hasActivityRecognition(): Boolean =
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            checkSelfPermission(android.Manifest.permission.ACTIVITY_RECOGNITION) ==
                    android.content.pm.PackageManager.PERMISSION_GRANTED
        } else true

    private fun startSensors() {
        if (sensorsRegistered) return
        val target = stepCounter ?: stepDetector ?: return
        try {
            val ok = sensorManager.registerListener(
                this, target, SensorManager.SENSOR_DELAY_NORMAL
            )
            if (!ok) {
                Log.e(TAG, "❌ registerListener=false — нет разрешения")
                showErrorNotification("Нет доступа к датчику шагов")
            } else {
                sensorsRegistered = true
                Log.d(TAG, "✅ Sensor registered")
            }
        } catch (e: SecurityException) {
            Log.e(TAG, "❌ SecurityException", e)
            showErrorNotification("Нет разрешения на активность")
        }
    }

    private fun showErrorNotification(msg: String) {
        try {
            val n = (if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O)
                Notification.Builder(this, CHANNEL_ID)
            else @Suppress("DEPRECATION") Notification.Builder(this))
                .setContentTitle("Шагомер: ошибка")
                .setContentText(msg)
                .setSmallIcon(android.R.drawable.ic_menu_directions)
                .setOngoing(true).build()
            (getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager)
                .notify(NOTIFICATION_ID, n)
        } catch (_: Throwable) {}
    }


    private fun updateNotificationError(msg: String) {
        try {
            val nm = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            val n = (if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O)
                Notification.Builder(this, CHANNEL_ID)
            else @Suppress("DEPRECATION") Notification.Builder(this))
                .setContentTitle("Шагомер: ошибка")
                .setContentText(msg)
                .setSmallIcon(android.R.drawable.ic_menu_directions)
                .setOngoing(true)
                .build()
            nm.notify(NOTIFICATION_ID, n)
        } catch (_: Throwable) {}
    }

    override fun onTaskRemoved(rootIntent: Intent?) {
        super.onTaskRemoved(rootIntent)
    }

    override fun onDestroy() {
        stopSensors()
        isRunning = false
        super.onDestroy()
    }

    override fun onBind(intent: Intent?): IBinder? = null

    // ───────────────────── SENSOR ─────────────────────

    override fun onSensorChanged(event: SensorEvent?) {
        if (event == null) return
        when (event.sensor.type) {
            Sensor.TYPE_STEP_COUNTER  -> handleStepCounter(event.values[0].toLong())
            Sensor.TYPE_STEP_DETECTOR -> incrementToday(1L)
        }
    }

    override fun onAccuracyChanged(sensor: Sensor?, accuracy: Int) {}

    private fun handleStepCounter(sensorValue: Long) {
        rolloverIfNewDay()

        val lastSensor = prefs.getLong(KEY_LAST_SENSOR, -1L)
        var todayBaseline = prefs.getLong(KEY_TODAY_BASELINE, -1L)

        // ─── 1. ПЕРВЫЙ ЗАПУСК: базируемся на текущем значении ───
        if (todayBaseline < 0) {
            todayBaseline = sensorValue
            prefs.edit()
                .putLong(KEY_TODAY_BASELINE, todayBaseline)
                .putLong(KEY_LAST_SENSOR, sensorValue)
                .apply()
            Log.d(TAG, "first init: baseline=$sensorValue")
            return
        }

        // ─── 2. РЕБУТ: сенсор обнулился ───
        if (lastSensor > 0 && sensorValue < lastSensor - 10) {
            val prevToday = prefs.getLong(KEY_TODAY_STEPS, 0L)
            // Новый baseline такой, что today = sensorValue - baseline
            // продолжает прибавлять от prevToday.
            val newBaseline = sensorValue - prevToday
            prefs.edit()
                .putLong(KEY_TODAY_BASELINE, newBaseline)
                .putLong(KEY_LAST_SENSOR, sensorValue)
                // KEY_TODAY_STEPS остаётся = prevToday
                .apply()
            Log.d(TAG, "reboot: last=$lastSensor new=$sensorValue " +
                    "prevToday=$prevToday newBaseline=$newBaseline")
            return
        }

        // ─── 3. НОРМАЛЬНЫЙ ХОД ───
        val today = (sensorValue - todayBaseline).coerceAtLeast(0L)
        val prevToday = prefs.getLong(KEY_TODAY_STEPS, 0L)
        val finalToday = maxOf(today, prevToday)

        val allTimeDelta = if (lastSensor > 0 && sensorValue >= lastSensor)
            sensorValue - lastSensor else 0L

        val total = prefs.getLong(KEY_TOTAL_ALLTIME, 0L) + allTimeDelta

        prefs.edit()
            .putLong(KEY_LAST_SENSOR, sensorValue)
            .putLong(KEY_TODAY_STEPS, finalToday)
            .putLong(KEY_TOTAL_ALLTIME, total)
            .apply()

        pushThrottled(finalToday, total)
        notifyThrottled(finalToday)
    }

    private fun incrementToday(delta: Long) {
        rolloverIfNewDay()
        val today = prefs.getLong(KEY_TODAY_STEPS, 0L) + delta
        val total = prefs.getLong(KEY_TOTAL_ALLTIME, 0L) + delta
        prefs.edit()
            .putLong(KEY_TODAY_STEPS, today)
            .putLong(KEY_TOTAL_ALLTIME, total)
            .apply()
        pushThrottled(today, total)
        notifyThrottled(today)
    }

    private fun rolloverIfNewDay() {
        val cal = Calendar.getInstance()
        val todayKey = "%04d-%02d-%02d".format(
            cal.get(Calendar.YEAR),
            cal.get(Calendar.MONTH) + 1,
            cal.get(Calendar.DAY_OF_MONTH),
        )
        val saved = prefs.getString(KEY_TODAY_DATE, "")
        if (saved == todayKey) return

        val lastSensor = prefs.getLong(KEY_LAST_SENSOR, -1L)
        val editor = prefs.edit()
            .putString(KEY_TODAY_DATE, todayKey)
            .putLong(KEY_TODAY_STEPS, 0L)
            .putLong(KEY_LAST_SENSOR, -1L)          // сброс — переинициализирует
            .putLong(
                KEY_TODAY_BASELINE,
                if (lastSensor >= 0) lastSensor else -1L,
            )
        editor.apply()
        Log.d(TAG, "rollover: date=$todayKey baseline=" +
                if (lastSensor >= 0) "$lastSensor" else "-1 (pending)")
    }

    private fun stepsToday(): Long {
        rolloverIfNewDay()
        return prefs.getLong(KEY_TODAY_STEPS, 0L)
    }

    // ───────────────────── THROTTLE ─────────────────────

    private fun pushThrottled(today: Long, total: Long) {
        val now = System.currentTimeMillis()
        if (now - lastPushAt > 1500 || today - lastPushSteps >= 100) {
            lastPushAt = now
            lastPushSteps = today
            StepCounterBridge.push(today, total)
        }
    }

    private fun notifyThrottled(steps: Long) {
        val now = System.currentTimeMillis()
        if (now - lastNotifyAt > 5000 || steps - lastNotifSteps >= 200) {
            lastNotifyAt = now
            lastNotifSteps = steps
            updateNotification(steps)
        }
    }


    private fun stopSensors() {
        if (!sensorsRegistered) return
        sensorManager.unregisterListener(this)
        sensorsRegistered = false
    }

    // ───────────────────── FOREGROUND ─────────────────────

    private fun startForegroundSafely(): Boolean {
        val notification = buildNotification(stepsToday())
        return try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                startForeground(
                    NOTIFICATION_ID,
                    notification,
                    android.content.pm.ServiceInfo.FOREGROUND_SERVICE_TYPE_HEALTH,
                )
            } else {
                startForeground(NOTIFICATION_ID, notification)
            }
            true
        } catch (e: SecurityException) {
            // Android 14+ без ACTIVITY_RECOGNITION
            Log.e(TAG, "startForeground: SecurityException " +
                    "(нет ACTIVITY_RECOGNITION?)", e)
            false
        } catch (t: Throwable) {
            Log.e(TAG, "startForeground failed", t)
            false
        }
    }

    // ───────────────────── NOTIFICATION ─────────────────────

    private fun createNotificationChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val ch = NotificationChannel(
                CHANNEL_ID,
                "Шагомер",
                NotificationManager.IMPORTANCE_LOW,
            ).apply {
                description = "Постоянный счётчик шагов"
                setShowBadge(false)
            }
            (getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager)
                .createNotificationChannel(ch)
        }
    }

    private fun buildNotification(steps: Long): Notification {
        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O)
            Notification.Builder(this, CHANNEL_ID)
        else
            @Suppress("DEPRECATION") Notification.Builder(this)

        return builder
            .setContentTitle("Шагомер работает")
            .setContentText("Сегодня: $steps шагов")
            .setSmallIcon(android.R.drawable.ic_menu_directions)
            .setOngoing(true)
            .setOnlyAlertOnce(true)
            .build()
    }

    private fun updateNotification(steps: Long) {
        try {
            val nm = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            nm.notify(NOTIFICATION_ID, buildNotification(steps))
        } catch (_: Throwable) {}
    }
}

object StepCounterBridge {
    var onSteps: ((today: Long, total: Long) -> Unit)? = null
    fun push(today: Long, total: Long) {
        onSteps?.invoke(today, total)
    }
}