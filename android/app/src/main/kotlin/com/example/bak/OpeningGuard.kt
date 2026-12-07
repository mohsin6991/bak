package com.example.bak

import android.accessibilityservice.AccessibilityService
import android.app.AppOpsManager
import android.app.KeyguardManager
import android.app.usage.UsageEvents
import android.app.usage.UsageStatsManager
import android.content.Context
import android.content.Intent
import android.content.pm.ApplicationInfo
import android.os.Build
import android.os.PowerManager
import android.os.Process
import android.os.SystemClock
import android.provider.Settings
import android.telecom.TelecomManager
import android.view.accessibility.AccessibilityEvent
import android.widget.Toast

internal fun Context.eligibleApps(): Map<String,String> {
    val launcher = Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_LAUNCHER)
    val homes = packageManager.queryIntentActivities(Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_HOME), 0).map { it.activityInfo.packageName }
    val dialer = (getSystemService(Context.TELECOM_SERVICE) as? TelecomManager)?.defaultDialerPackage
    val keyboard = Settings.Secure.getString(contentResolver, Settings.Secure.DEFAULT_INPUT_METHOD)?.substringBefore('/')
    return packageManager.queryIntentActivities(launcher, 0).filter {
        val app = it.activityInfo.applicationInfo
        val entertainment = Build.VERSION.SDK_INT >= 26 && app.category in listOf(ApplicationInfo.CATEGORY_GAME, ApplicationInfo.CATEGORY_VIDEO, ApplicationInfo.CATEGORY_SOCIAL)
        app.packageName !in homes && app.packageName !in listOf(packageName,dialer,keyboard) &&
            (app.flags and ApplicationInfo.FLAG_SYSTEM == 0 || entertainment)
    }.associate { it.activityInfo.packageName to it.loadLabel(packageManager).toString() }
}

// Packages the OS classifies as game, video or social: the "brainrot" set the
// decaying-brain meter measures. Category is only available from API 26.
internal fun Context.distractingPackages(): Set<String> {
    if (Build.VERSION.SDK_INT < 26) return emptySet()
    val launcher = Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_LAUNCHER)
    return packageManager.queryIntentActivities(launcher, 0).filter {
        it.activityInfo.applicationInfo.category in listOf(
            ApplicationInfo.CATEGORY_GAME, ApplicationInfo.CATEGORY_VIDEO, ApplicationInfo.CATEGORY_SOCIAL)
    }.map { it.activityInfo.packageName }.toSet()
}

internal fun Context.appLabel(pkg: String): String = try {
    packageManager.getApplicationLabel(packageManager.getApplicationInfo(pkg, 0)).toString()
} catch (failure: RuntimeException) { pkg }

internal fun Context.hasUsageAccess(): Boolean {
    val ops = getSystemService(Context.APP_OPS_SERVICE) as AppOpsManager
    return ops.checkOpNoThrow(AppOpsManager.OPSTR_GET_USAGE_STATS, Process.myUid(), packageName) ==
        AppOpsManager.MODE_ALLOWED
}

// A selected day is the day the block begins, including overnight blocks.
internal fun inRuleWindow(minute: Int, dow: Int, days: Int, from: Int, to: Int): Boolean {
    if (from == to) return false
    val inWindow = if (from < to) minute in from until to else minute >= from || minute < to
    val startDay = if (from > to && minute < to) (dow + 6) % 7 else dow
    return inWindow && (days == 0 || (days and (1 shl startDay)) != 0)
}

// Foreground milliseconds per distracting package so far today, or null when
// usage access is off. Shared by the live brain meter (MainActivity) and the
// background watcher (BrainWatchWorker) so both measure brainrot the same way.
internal fun Context.brainrotTotals(): Map<String, Long>? {
    val ops = getSystemService(Context.APP_OPS_SERVICE) as AppOpsManager
    val mode = ops.checkOpNoThrow(AppOpsManager.OPSTR_GET_USAGE_STATS, Process.myUid(), packageName)
    if (mode != AppOpsManager.MODE_ALLOWED) return null
    val distracting = distractingPackages()
    val day = java.util.Calendar.getInstance().apply {
        set(java.util.Calendar.HOUR_OF_DAY, 0); set(java.util.Calendar.MINUTE, 0)
        set(java.util.Calendar.SECOND, 0); set(java.util.Calendar.MILLISECOND, 0)
    }.timeInMillis
    val now = System.currentTimeMillis()
    val manager = getSystemService(Context.USAGE_STATS_SERVICE) as UsageStatsManager
    val events = manager.queryEvents(day, now)
    val event = UsageEvents.Event()
    val open = HashMap<String, Long>()
    val totals = HashMap<String, Long>()
    while (events != null && events.hasNextEvent()) {
        events.getNextEvent(event)
        val pkg = event.packageName ?: continue
        if (pkg !in distracting) continue
        when (event.eventType) {
            UsageEvents.Event.MOVE_TO_FOREGROUND -> open[pkg] = event.timeStamp
            UsageEvents.Event.MOVE_TO_BACKGROUND -> open.remove(pkg)?.let {
                if (event.timeStamp > it) totals[pkg] = (totals[pkg] ?: 0L) + (event.timeStamp - it)
            }
        }
    }
    for ((pkg, began) in open) if (now > began) totals[pkg] = (totals[pkg] ?: 0L) + (now - began)
    return totals
}

// Foreground minutes today for a single package, or null when usage access is
// off. Lets the service enforce a per-app daily time limit the same way the
// brain meter measures brainrot.
internal fun Context.foregroundMinutesToday(pkg: String): Int? {
    val ops = getSystemService(Context.APP_OPS_SERVICE) as AppOpsManager
    if (ops.checkOpNoThrow(AppOpsManager.OPSTR_GET_USAGE_STATS, Process.myUid(), packageName) != AppOpsManager.MODE_ALLOWED) return null
    val day = java.util.Calendar.getInstance().apply {
        set(java.util.Calendar.HOUR_OF_DAY, 0); set(java.util.Calendar.MINUTE, 0)
        set(java.util.Calendar.SECOND, 0); set(java.util.Calendar.MILLISECOND, 0)
    }.timeInMillis
    val now = System.currentTimeMillis()
    val manager = getSystemService(Context.USAGE_STATS_SERVICE) as UsageStatsManager
    val events = manager.queryEvents(day, now)
    val event = UsageEvents.Event()
    var total = 0L
    var began = 0L
    while (events != null && events.hasNextEvent()) {
        events.getNextEvent(event)
        if (event.packageName != pkg) continue
        when (event.eventType) {
            UsageEvents.Event.MOVE_TO_FOREGROUND -> began = event.timeStamp
            UsageEvents.Event.MOVE_TO_BACKGROUND -> if (began > 0 && event.timeStamp > began) { total += event.timeStamp - began; began = 0 }
        }
    }
    if (began > 0 && now > began) total += now - began
    return (total / 60000L).toInt()
}

// Foreground minutes today for every package, or null when usage access is
// off. One pass over the day's events; used to annotate the app picker with
// how long each app has been used today.
internal fun Context.foregroundMinutesTodayAll(): Map<String, Int>? {
    val ops = getSystemService(Context.APP_OPS_SERVICE) as AppOpsManager
    if (ops.checkOpNoThrow(AppOpsManager.OPSTR_GET_USAGE_STATS, Process.myUid(), packageName) != AppOpsManager.MODE_ALLOWED) return null
    val day = java.util.Calendar.getInstance().apply {
        set(java.util.Calendar.HOUR_OF_DAY, 0); set(java.util.Calendar.MINUTE, 0)
        set(java.util.Calendar.SECOND, 0); set(java.util.Calendar.MILLISECOND, 0)
    }.timeInMillis
    val now = System.currentTimeMillis()
    val manager = getSystemService(Context.USAGE_STATS_SERVICE) as UsageStatsManager
    val events = manager.queryEvents(day, now)
    val event = UsageEvents.Event()
    val open = HashMap<String, Long>()
    val totals = HashMap<String, Long>()
    while (events != null && events.hasNextEvent()) {
        events.getNextEvent(event)
        val pkg = event.packageName ?: continue
        when (event.eventType) {
            UsageEvents.Event.MOVE_TO_FOREGROUND -> open[pkg] = event.timeStamp
            UsageEvents.Event.MOVE_TO_BACKGROUND -> open.remove(pkg)?.let {
                if (event.timeStamp > it) totals[pkg] = (totals[pkg] ?: 0L) + (event.timeStamp - it)
            }
        }
    }
    for ((pkg, began) in open) if (now > began) totals[pkg] = (totals[pkg] ?: 0L) + (now - began)
    return totals.mapValues { (it.value / 60000L).toInt() }
}

// Whether BAK's accessibility service is enabled in system settings. Reads the
// persisted setting, so it is correct from any process (the background
// watchdog runs even when the service itself is not connected).
internal fun Context.isGuardEnabled(): Boolean {
    val flat = Settings.Secure.getString(contentResolver, Settings.Secure.ENABLED_ACCESSIBILITY_SERVICES) ?: return false
    val component = "$packageName/$packageName.OpeningGuard"
    return flat.split(':').any { it.equals(component, ignoreCase = true) }
}

// Enforces BAK's opening rules: one or more chosen apps, blocked by an
// immediate 15-minute timer, a daily time-of-day schedule, a per-app daily
// time limit, and/or a daily cap on how many times they may be opened. It can
// only redirect to Home (it cannot veto a launch); the target may flash first.
class OpeningGuard : AccessibilityService() {
    companion object { var connected: OpeningGuard? = null
        private set }
    private val prefs get() = getSharedPreferences("opening", MODE_PRIVATE)
    private var lastCount = 0L
    private var lastPrompt: Long? = null
    private val ui get() = getSharedPreferences("intervention_options", MODE_PRIVATE)
    private var pending: OpeningPrompt? = null

    internal fun hasAutoPrompt(): Boolean = ui.getBoolean("enabled", false)

    internal fun setAutoPrompt(enabled: Boolean) {
        ui.edit().putBoolean("enabled", enabled).apply()
        if (!enabled) pending = null
    }

    internal fun clearPrompt() { pending = null }

    internal fun takePrompt(): Map<String, String>? {
        val request = pending ?: return null
        if (!hasAutoPrompt() || request.delivered || !request.isValid(25000L) ||
            request.app !in targets()
        ) return null
        request.delivered = true
        return mapOf("ticket" to request.id, "label" to request.label)
    }

    internal fun acceptPrompt(ticket: String, minutes: Int) {
        val request = checkNotNull(pending)
        check(hasAutoPrompt() && request.id == ticket && request.delivered &&
            request.isValid(180000L) && request.app in targets())
        val now = System.currentTimeMillis()
        val ruleEnd = prefs.getLong("until", 0)
        val next = now + minutes * 60000L
        // Keep this exception scoped to the app that triggered the pause.
        prefs.edit().putString("appAllowTarget", request.app)
            .putLong("appAllowUntil", if (ruleEnd > now) minOf(next, ruleEnd) else next)
            .apply()
        pending = null
    }

    internal fun declinePrompt(ticket: String) {
        if (pending?.id == ticket) pending = null
    }

    private fun offerPrompt(app: String) {
        if (!hasAutoPrompt()) return
        if (getSystemService(PowerManager::class.java)?.isInteractive != true ||
            getSystemService(KeyguardManager::class.java)?.isKeyguardLocked != false) return
        val now = SystemClock.elapsedRealtime()
        if (lastPrompt?.let { now - it < 1800L } == true) return
        lastPrompt = now
        val request = OpeningPrompt(java.util.UUID.randomUUID().toString(), app, appLabel(app), now)
        pending = request
        try {
            // No overlay or full-screen-intent permission. Android can decline
            // a background activity start; in that case the Home redirect stays.
            startActivity(Intent(this, MainActivity::class.java)
                .setAction(MainActivity.OPEN_RULE_PAUSE)
                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP))
        } catch (failure: RuntimeException) {
            pending = null
        }
    }

    private data class OpeningPrompt(
        val id: String, val app: String, val label: String, val createdAt: Long,
        var delivered: Boolean = false,
    ) {
        fun isValid(maxAge: Long): Boolean =
            SystemClock.elapsedRealtime() - createdAt in 0L..maxAge
    }

    private fun targets(): Set<String> = prefs.getStringSet("targets", emptySet()) ?: emptySet()

    fun configure() {
        val info = serviceInfo ?: return
        val set = targets()
        info.packageNames = if (set.isEmpty()) arrayOf(packageName) else set.toTypedArray()
        serviceInfo = info
    }
    override fun onServiceConnected() { connected=this; configure() }
    override fun onDestroy() { connected=null; super.onDestroy() }
    override fun onInterrupt() {}

    // Whether a saved schedule window covers the moment. A window may wrap past
    // midnight (from > to). days is a 7-bit mask with bit 0 = Sunday .. bit 6 =
    // Saturday (0 means every day), matching the Dart editor.
    private fun scheduleActive(cal: java.util.Calendar): Boolean {
        if (!prefs.getBoolean("sched", false)) return false
        val from = prefs.getInt("from", 0)
        val to = prefs.getInt("to", 0)
        val minute = cal.get(java.util.Calendar.HOUR_OF_DAY) * 60 + cal.get(java.util.Calendar.MINUTE)
        val dow = cal.get(java.util.Calendar.DAY_OF_WEEK) - 1 // Calendar SUNDAY=1 -> bit 0
        val days = prefs.getInt("days", 0)
        return inRuleWindow(minute, dow, days, from, to)
    }

    override fun onAccessibilityEvent(event: AccessibilityEvent?) {
        if (event?.eventType != AccessibilityEvent.TYPE_WINDOW_STATE_CHANGED) return
        val pkg = event.packageName?.toString() ?: return
        if (pkg !in targets() || pkg !in eligibleApps()) return
        val now = System.currentTimeMillis()
        if (now < prefs.getLong("allow", 0) ||
            (pkg == prefs.getString("appAllowTarget", null) &&
                now < prefs.getLong("appAllowUntil", 0))
        ) return

        val immediate = now < prefs.getLong("until", 0)
        val scheduled = scheduleActive(java.util.Calendar.getInstance())
        val limit = prefs.getInt("limit", 0)
        val overLimit = limit > 0 && (foregroundMinutesToday(pkg) ?: 0) >= limit

        // Unlock allowance: count genuine opens (debounced to one per 1.5s) and
        // block once the day's quota is spent.
        val opens = prefs.getInt("opens", 0)
        var overOpens = false
        if (opens > 0) {
            val today = dayKey()
            if (prefs.getString("openDay", null) != today) prefs.edit().putString("openDay", today).putInt("openCount", 0).apply()
            if (now - lastCount > 1500) {
                lastCount = now
                prefs.edit().putInt("openCount", prefs.getInt("openCount", 0) + 1).apply()
            }
            overOpens = prefs.getInt("openCount", 0) > opens
        }

        if (!(immediate || scheduled || overLimit || overOpens)) return
        if (performGlobalAction(GLOBAL_ACTION_HOME)) {
            prefs.edit().putLong("last", now).apply()
            Toast.makeText(this, "BAK returned you home. Manage this rule in BAK.", Toast.LENGTH_SHORT).show()
            offerPrompt(pkg)
        }
    }

    private fun dayKey(): String {
        val c = java.util.Calendar.getInstance()
        return "%04d-%02d-%02d".format(c.get(java.util.Calendar.YEAR), c.get(java.util.Calendar.MONTH) + 1, c.get(java.util.Calendar.DAY_OF_MONTH))
    }
}
