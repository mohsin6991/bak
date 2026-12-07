package com.example.bak

import android.app.AppOpsManager
import android.app.usage.UsageEvents
import android.app.usage.UsageStatsManager
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import android.os.Process
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    companion object { const val OPEN_RULE_PAUSE = "com.example.bak.OPEN_RULE_PAUSE" }

    private var ruleChannel: MethodChannel? = null

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        if (intent.action == OPEN_RULE_PAUSE) {
            // The intent is only a wake-up hint. It carries no target or
            // authorization; Flutter must consume a real in-process event.
            ruleChannel?.invokeMethod("promptAvailable", null)
        }
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        ruleChannel = null
        super.cleanUpFlutterEngine(flutterEngine)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val messenger = flutterEngine.dartExecutor.binaryMessenger
        val rules = MethodChannel(messenger, "bak/rules")
        ruleChannel = rules
        rules.setMethodCallHandler { call, result ->
            val prefs = getSharedPreferences("opening", MODE_PRIVATE)
            val now = System.currentTimeMillis()
            // Chosen apps come as a list; accept a lone "target" for safety.
            fun targetList(): List<String> =
                call.argument<List<String>>("targets")
                    ?: call.argument<String>("target")?.let { listOf(it) }
                    ?: emptyList()
            try {
                when(call.method) {
                    "apps" -> result.success(eligibleApps())
                    "takePrompt" -> result.success(OpeningGuard.connected?.takePrompt())
                    "dismissPrompt" -> {
                        call.argument<String>("ticket")?.let { OpeningGuard.connected?.declinePrompt(it) }
                        result.success(null)
                    }
                    "autoPrompt" -> {
                        val guard = checkNotNull(OpeningGuard.connected)
                        guard.setAutoPrompt(call.argument<Boolean>("enabled") == true)
                        result.success(null)
                    }
                    "appUsage" -> result.success(foregroundMinutesTodayAll()?.filterKeys { it in eligibleApps() })
                    "status" -> result.success(mapOf(
                        "connected" to (OpeningGuard.connected != null),
                        "hasUsageAccess" to hasUsageAccess(),
                        "autoPrompt" to (OpeningGuard.connected?.hasAutoPrompt() == true),
                        "targets" to (prefs.getStringSet("targets", emptySet())?.toList() ?: emptyList<String>()),
                        "label" to prefs.getString("label", null),
                        "until" to prefs.getLong("until", 0), "allow" to prefs.getLong("allow", 0),
                        "last" to prefs.getLong("last", 0), "sched" to prefs.getBoolean("sched", false),
                        "days" to prefs.getInt("days", 0), "from" to prefs.getInt("from", 0),
                        "to" to prefs.getInt("to", 0), "limit" to prefs.getInt("limit", 0),
                        "opens" to prefs.getInt("opens", 0)))
                    "settings" -> { startActivity(Intent(Settings.ACTION_ACCESSIBILITY_SETTINGS)); result.success(null) }
                    "usageSettings" -> {
                        startActivity(Intent(Settings.ACTION_USAGE_ACCESS_SETTINGS))
                        result.success(null)
                    }
                    "start" -> {
                        val targets = targetList()
                        val eligible = eligibleApps()
                        check(targets.isNotEmpty() && targets.all { it in eligible })
                        check(OpeningGuard.connected != null)
                        val minutes = (call.argument<Int>("minutes") ?: 15).coerceIn(1, 180)
                        prefs.edit().clear()
                            .putStringSet("targets", targets.toSet())
                            .putString("label", targets.joinToString(", ") { eligible[it] ?: it })
                            .putLong("until", now + minutes * 60000L).apply()
                        OpeningGuard.connected?.clearPrompt()
                        OpeningGuard.connected?.configure()
                        result.success(null)
                    }
                    "schedule" -> {
                        val targets = targetList()
                        val eligible = eligibleApps()
                        check(targets.isNotEmpty() && targets.all { it in eligible })
                        check(OpeningGuard.connected != null)
                        val schedule = call.argument<Boolean>("sched") ?: false
                        val from = call.argument<Int>("from") ?: 0
                        val to = call.argument<Int>("to") ?: 0
                        val days = call.argument<Int>("days") ?: 0
                        val limit = call.argument<Int>("limit") ?: 0
                        val opens = call.argument<Int>("opens") ?: 0
                        check(from in 0..1439 && to in 0..1439 && days in 0..127)
                        check(limit in 0..1440 && opens >= 0)
                        check(!schedule || from != to)
                        check(limit == 0 || hasUsageAccess())
                        check(schedule || limit > 0 || opens > 0)
                        prefs.edit().clear()
                            .putStringSet("targets", targets.toSet())
                            .putString("label", targets.joinToString(", ") { eligible[it] ?: it })
                            .putBoolean("sched", schedule)
                            .putInt("days", days)
                            .putInt("from", from)
                            .putInt("to", to)
                            .putInt("limit", limit)
                            .putInt("opens", opens).apply()
                        OpeningGuard.connected?.clearPrompt()
                        OpeningGuard.connected?.configure()
                        result.success(null)
                    }
                    "break" -> {
                        check(prefs.getStringSet("targets", emptySet())?.isNotEmpty() == true)
                        check(OpeningGuard.connected != null)
                        val duration = call.argument<Int>("minutes") ?: 1
                        check(duration in listOf(1, 5, 10, 15, 30))
                        val ticket = call.argument<String>("ticket")
                        if (ticket != null) {
                            checkNotNull(OpeningGuard.connected).acceptPrompt(ticket, duration)
                        } else {
                            val until = prefs.getLong("until", 0)
                            val next = now + duration * 60000L
                            val end = if (until > now) minOf(next, until) else next
                            prefs.edit().putLong("allow", end).apply()
                        }
                        result.success(null)
                    }
                    "end", "resetRules" -> {
                        prefs.edit().clear().apply()
                        if (call.method == "resetRules") {
                            getSharedPreferences("intervention_options", MODE_PRIVATE).edit().clear().apply()
                        }
                        OpeningGuard.connected?.clearPrompt()
                        OpeningGuard.connected?.configure()
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            } catch (failure: RuntimeException) { result.error("unavailable",null,null) }
        }
        MethodChannel(messenger, "bak/usage", io.flutter.plugin.common.StandardMethodCodec.INSTANCE,
            messenger.makeBackgroundTaskQueue()).setMethodCallHandler { call, result ->
            when (call.method) {
                "summary" -> try {
                    val ops = getSystemService(APP_OPS_SERVICE) as AppOpsManager
                    val mode = ops.checkOpNoThrow(AppOpsManager.OPSTR_GET_USAGE_STATS, Process.myUid(), packageName)
                    if (mode != AppOpsManager.MODE_ALLOWED) {
                        result.success(mapOf("status" to "required"))
                    } else {
                        val now = System.currentTimeMillis()
                        val manager = getSystemService(USAGE_STATS_SERVICE) as UsageStatsManager
                        val events = manager.queryEvents(now - 3600000L, now)
                        val event = UsageEvents.Event()
                        val packages = mutableSetOf<String>()
                        while (events != null && events.hasNextEvent()) {
                            events.getNextEvent(event)
                            if (event.eventType == UsageEvents.Event.MOVE_TO_FOREGROUND) packages.add(event.packageName)
                        }
                        result.success(mapOf("status" to "granted", "count" to packages.size.takeIf { it > 0 }))
                    }
                } catch (failure: RuntimeException) {
                    result.error("unavailable", null, null)
                }
                "brainrot" -> try {
                    val totals = brainrotTotals()
                    if (totals == null) {
                        result.success(mapOf("status" to "required"))
                    } else {
                        val top = totals.entries.sortedByDescending { it.value }.take(3).map {
                            mapOf("name" to appLabel(it.key), "minutes" to (it.value / 60000L).toInt())
                        }
                        result.success(mapOf("status" to "granted",
                            "minutes" to (totals.values.sum() / 60000L).toInt(), "apps" to top))
                    }
                } catch (failure: RuntimeException) {
                    result.error("unavailable", null, null)
                }
                "watch" -> {
                    // Save the budget and (localized) copy for the background
                    // worker, request notification permission, and schedule the
                    // daily rot check. The worker re-reads the budget each run.
                    val budget = call.argument<Int>("budget") ?: 45
                    val title = call.argument<String>("title") ?: "Brainrot is setting in"
                    val body = call.argument<String>("body")
                        ?: "You've passed today's brainrot budget."
                    val guardTitle = call.argument<String>("guardTitle")
                        ?: "BAK isn't enforcing your rules"
                    val guardBody = call.argument<String>("guardBody")
                        ?: "Reopen BAK to resume blocking your chosen apps."
                    getSharedPreferences("brain", MODE_PRIVATE).edit()
                        .putInt("budget", budget).putString("title", title)
                        .putString("body", body).putString("guardTitle", guardTitle)
                        .putString("guardBody", guardBody).apply()
                    runOnUiThread {
                        try {
                            if (Build.VERSION.SDK_INT >= 33 &&
                                checkSelfPermission(android.Manifest.permission.POST_NOTIFICATIONS)
                                    != PackageManager.PERMISSION_GRANTED) {
                                requestPermissions(
                                    arrayOf(android.Manifest.permission.POST_NOTIFICATIONS), 7)
                            }
                            scheduleBrainWatch(this)
                            result.success(null)
                        } catch (failure: RuntimeException) {
                            result.error("unavailable", null, null)
                        }
                    }
                }
                "settings" -> runOnUiThread {
                    try {
                        startActivity(Intent(Settings.ACTION_USAGE_ACCESS_SETTINGS))
                        result.success(null)
                    } catch (failure: RuntimeException) {
                        result.error("unavailable", null, null)
                    }
                }
                else -> result.notImplemented()
            }
        }
    }
}
