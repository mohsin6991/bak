package com.example.bak

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.os.Build
import android.util.Log
import androidx.work.ExistingPeriodicWorkPolicy
import androidx.work.PeriodicWorkRequestBuilder
import androidx.work.Worker
import androidx.work.WorkManager
import androidx.work.WorkerParameters
import java.util.concurrent.TimeUnit

private const val CHANNEL = "brain"
private const val WORK = "brain-watch"
private const val NOTE = 42
private const val NOTE_GUARD = 43

/// Schedule the recurring background check. It runs every few hours but nudges
/// at most once per calendar day, the moment today's brainrot time crosses the
/// saved budget. KEEP means repeat calls don't reset the timer; the worker
/// re-reads the budget from prefs each run, so Settings changes take effect
/// without rescheduling.
fun scheduleBrainWatch(context: Context) {
    val work = PeriodicWorkRequestBuilder<BrainWatchWorker>(3, TimeUnit.HOURS).build()
    WorkManager.getInstance(context)
        .enqueueUniquePeriodicWork(WORK, ExistingPeriodicWorkPolicy.KEEP, work)
}

class BrainWatchWorker(context: Context, params: WorkerParameters) : Worker(context, params) {
    override fun doWork(): Result {
        val prefs = applicationContext.getSharedPreferences("brain", Context.MODE_PRIVATE)
        val today = brainDayKey()

        // Watchdog: a saved rule with the accessibility service disabled isn't
        // enforcing anything. Nudge once a day so silent failure is visible.
        val opening = applicationContext.getSharedPreferences("opening", Context.MODE_PRIVATE)
        val hasRule = opening.getStringSet("targets", emptySet())?.isNotEmpty() == true
        if (hasRule && !applicationContext.isGuardEnabled() && prefs.getString("guardNotified", null) != today) {
            notifyRotting(
                applicationContext,
                prefs.getString("guardTitle", null) ?: "BAK isn't enforcing your rules",
                prefs.getString("guardBody", null) ?: "Reopen BAK to resume blocking your chosen apps.",
                NOTE_GUARD,
            )
            prefs.edit().putString("guardNotified", today).apply()
        }

        val budget = prefs.getInt("budget", 45)
        val totals = try {
            applicationContext.brainrotTotals()
        } catch (failure: RuntimeException) {
            null
        }
        val minutes = totals?.let { (it.values.sum() / 60000L).toInt() }
        Log.i("BrainWatch", "run budget=$budget minutes=$minutes notified=${prefs.getString("notified", null)}")
        if (minutes == null) return Result.success() // usage access off: nothing to watch
        if (minutes < budget || prefs.getString("notified", null) == today) return Result.success()
        notifyRotting(
            applicationContext,
            prefs.getString("title", null) ?: "Brainrot is setting in",
            prefs.getString("body", null) ?: "You've passed today's brainrot budget.",
            NOTE,
        )
        prefs.edit().putString("notified", today).apply()
        return Result.success()
    }
}

private fun brainDayKey(): String {
    val c = java.util.Calendar.getInstance()
    return "%04d-%02d-%02d".format(
        c.get(java.util.Calendar.YEAR),
        c.get(java.util.Calendar.MONTH) + 1,
        c.get(java.util.Calendar.DAY_OF_MONTH),
    )
}

private fun notifyRotting(context: Context, title: String, body: String, id: Int) {
    val manager = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
    if (Build.VERSION.SDK_INT >= 26 && manager.getNotificationChannel(CHANNEL) == null) {
        manager.createNotificationChannel(
            NotificationChannel(CHANNEL, "Brain health", NotificationManager.IMPORTANCE_DEFAULT)
                .apply { description = "Nudges when your brain starts rotting." },
        )
    }
    val launch = context.packageManager.getLaunchIntentForPackage(context.packageName)
        ?.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
    val flags = if (Build.VERSION.SDK_INT >= 23) {
        PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT
    } else {
        PendingIntent.FLAG_UPDATE_CURRENT
    }
    val tap = launch?.let { PendingIntent.getActivity(context, 0, it, flags) }
    @Suppress("DEPRECATION")
    val builder = if (Build.VERSION.SDK_INT >= 26) {
        Notification.Builder(context, CHANNEL)
    } else {
        Notification.Builder(context)
    }
    val note = builder
        .setSmallIcon(android.R.drawable.ic_popup_reminder)
        .setContentTitle(title)
        .setContentText(body)
        .setStyle(Notification.BigTextStyle().bigText(body))
        .setAutoCancel(true)
        .apply { if (tap != null) setContentIntent(tap) }
        .build()
    manager.notify(id, note)
}
