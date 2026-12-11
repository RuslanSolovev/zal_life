package com.example.zal_life

import android.Manifest
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import android.util.Log

class BootReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val action = intent.action ?: return
        if (action != Intent.ACTION_BOOT_COMPLETED &&
            action != Intent.ACTION_LOCKED_BOOT_COMPLETED) return

        Log.d(TAG, "BOOT received: $action")

        // Android 14+: не стартуем FGS без ACTIVITY_RECOGNITION (упадёт)
        if (Build.VERSION.SDK_INT >= 34) {
            val granted = context.checkSelfPermission(
                Manifest.permission.ACTIVITY_RECOGNITION
            ) == PackageManager.PERMISSION_GRANTED
            if (!granted) {
                Log.e(TAG, "❌ No ACTIVITY_RECOGNITION — skip FGS start")
                return
            }
        }

        try {
            StepCounterService.start(context)
            Log.d(TAG, "✅ FGS start attempted")
        } catch (e: SecurityException) {
            Log.e(TAG, "❌ SecurityException", e)
        } catch (e: Exception) {
            Log.e(TAG, "❌ Failed to start", e)
        }
    }

    companion object { private const val TAG = "BootReceiver" }
}