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
            val now = System.currentTimeMillis()
            // Chosen apps come as a list; accept a lone "target" for safety.
            fun targetList(): List<String> =
                call.argument<List<String>>("targets")
                    ?: call.argument<String>("target")?.let { listOf(it) }
                    ?: emptyList()
            try {
                val stores = ruleStores()
                val slot = RuleSlot.parse(call.argument<String>("slot"))
                val prefs = stores.getValue(slot)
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
                    "status" -> result.success(stores.getValue(RuleSlot.GENERAL).ruleStatus() + mapOf(
                        "connected" to (OpeningGuard.connected != null),
                        "hasUsageAccess" to hasUsageAccess(),
                        "autoPrompt" to (OpeningGuard.connected?.hasAutoPrompt() == true),
                        "presets" to stores.filterKeys { it != RuleSlot.GENERAL }
                            .map { (slot, store) -> slot.key to store.ruleStatus() }.toMap()
                    ))
                    "syncFocus" -> {
                        val focus = stores.getValue(RuleSlot.FOCUS)
                        val requested = targetList().toSet()
                        val remaining = call.argument<Number>("remainingMs")?.toLong() ?: 0L
                        val guard = OpeningGuard.connected
                        if (remaining <= 0 || requested.isEmpty() || guard == null) {
                            if (focus.ruleTargets().isNotEmpty()) {
                                focus.edit().clear().apply()
                                guard?.clearPrompt()
                                guard?.configure()
                            }
                            result.success(if (remaining > 0 && requested.isNotEmpty()) "permission" else "off")
                        } else {
                            val session = checkNotNull(call.argument<Number>("session")).toLong()
                            val windows = call.argument<List<List<Number>>>("workWindows")?.map { pair ->
                                require(pair.size == 2)
                                pair.map(Number::toLong)
                            }
                            val deadline = if (windows == null) focusDeadline(now, remaining) else {
                                require(remaining in 1L..210 * 60_000L)
                                now + remaining
                            }
                            val encodedWindows = windows?.let { encodeFocusWindows(now, remaining, it) }
                            val eligible = eligibleApps()
                            val selected = requested.intersect(eligible.keys)
                            if (selected.isEmpty()) {
                                focus.edit().clear().apply()
                                guard.clearPrompt()
                                guard.configure()
                                result.success("missing")
                            } else {
                                val sameRun = focus.getLong("focusSession", Long.MIN_VALUE) == session &&
                                    focus.ruleTargets() == selected && focus.getLong("until", 0) > now
                                val edit = focus.edit()
                                if (!sameRun) {
                                    edit.clear()
                                    guard.clearPrompt()
                                }
                                edit.putLong("focusSession", session)
                                    .putStringSet("targets", selected)
                                    .putString("label", selected.joinToString(", ") { eligible.getValue(it) })
                                    .putLong("until", deadline)
                                if (encodedWindows == null) edit.remove("focusWindows")
                                else edit.putString("focusWindows", encodedWindows)
                                edit.apply()
                                if (!sameRun) guard.configure()
                                result.success(if (selected.size == requested.size) "on" else "partial")
                            }
                        }
                    }
                    "settings" -> { startActivity(Intent(Settings.ACTION_ACCESSIBILITY_SETTINGS)); result.success(null) }
                    "usageSettings" -> {
                        startActivity(Intent(Settings.ACTION_USAGE_ACCESS_SETTINGS))
                        result.success(null)
                    }
                    "start" -> {
                        check(slot == RuleSlot.GENERAL)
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
                        check(slot != RuleSlot.DAILY || (!schedule && limit > 0 && opens == 0))
                        check(slot != RuleSlot.BEDTIME || (schedule && limit == 0 && opens == 0))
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
                        check(OpeningGuard.connected != null)
                        val duration = call.argument<Int>("minutes") ?: 1
                        check(duration in listOf(1, 5, 10, 15, 30))
                        val ticket = call.argument<String>("ticket")
                        if (ticket != null) {
                            checkNotNull(OpeningGuard.connected).acceptPrompt(ticket, duration)
                        } else {
                            check(slot != RuleSlot.FOCUS)
                            check(prefs.ruleTargets().isNotEmpty())
                            val until = prefs.getLong("until", 0)
                            check(until == 0L || until > now)
                            prefs.edit().putLong("allow", ruleBreakEnd(now, duration, until)).apply()
                        }
                        result.success(null)
                    }
                    "end", "resetRules" -> {
                        if (call.method == "resetRules") {
                            stores.values.forEach { it.edit().clear().apply() }
                            getSharedPreferences("intervention_options", MODE_PRIVATE).edit().clear().apply()
                        } else {
                            check(slot != RuleSlot.FOCUS)
                            prefs.edit().clear().apply()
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
