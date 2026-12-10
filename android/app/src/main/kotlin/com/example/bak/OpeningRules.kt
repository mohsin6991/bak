package com.example.bak

import android.content.Context
import android.content.SharedPreferences

internal enum class RuleSlot(val key: String, val file: String) {
    GENERAL("general", "opening"),
    DAILY("daily", "opening_daily"),
    BEDTIME("bedtime", "opening_bedtime"),
    FOCUS("focus", "opening_focus");

    companion object {
        fun parse(key: String?): RuleSlot = if (key == null) GENERAL else entries.first { it.key == key }
    }
}

internal fun Context.ruleStores(): Map<RuleSlot, SharedPreferences> {
    val stores = RuleSlot.entries.associateWith { getSharedPreferences(it.file, Context.MODE_PRIVATE) }
    val migration = getSharedPreferences("opening_schema", Context.MODE_PRIVATE)
    if (!migration.getBoolean("presets_v1", false)) {
        val legacy = stores.getValue(RuleSlot.GENERAL)
        val slot = if (legacy.ruleTargets().isEmpty() || legacy.getLong("until", 0) != 0L ||
            legacy.getInt("opens", 0) != 0) null else {
            val scheduled = legacy.getBoolean("sched", false)
            val hasLimit = legacy.getInt("limit", 0) > 0
            when {
                hasLimit && !scheduled -> RuleSlot.DAILY
                scheduled && !hasLimit -> RuleSlot.BEDTIME
                else -> null
            }
        }
        if (slot != null) {
            val destination = stores.getValue(slot)
            if (destination.ruleTargets().isEmpty()) {
                val copy = destination.edit().clear()
                legacy.all.forEach { (key, value) ->
                    when (value) {
                        is Int -> copy.putInt(key, value)
                        is Long -> copy.putLong(key, value)
                        is Boolean -> copy.putBoolean(key, value)
                        is String -> copy.putString(key, value)
                        is Set<*> -> copy.putStringSet(key, value.filterIsInstance<String>().toSet())
                    }
                }
                // Keep the old rule if migration cannot persist the new one.
                if (!copy.commit()) return stores
            }
            if (!legacy.edit().clear().commit()) return stores
        }
        migration.edit().putBoolean("presets_v1", true).apply()
    }
    return stores
}

internal fun SharedPreferences.ruleTargets(): Set<String> = getStringSet("targets", emptySet()) ?: emptySet()

internal fun SharedPreferences.ruleStatus(): Map<String, Any?> = mapOf(
    "targets" to ruleTargets().toList(), "label" to getString("label", null),
    "until" to getLong("until", 0), "allow" to getLong("allow", 0),
    "last" to getLong("last", 0), "sched" to getBoolean("sched", false),
    "days" to getInt("days", 0), "from" to getInt("from", 0), "to" to getInt("to", 0),
    "limit" to getInt("limit", 0), "opens" to getInt("opens", 0)
)

internal fun ruleBreakEnd(now: Long, minutes: Int, timerEnd: Long): Long {
    val requested = now + minutes * 60_000L
    return if (timerEnd > now) minOf(requested, timerEnd) else requested
}

internal fun SharedPreferences.allowsApp(app: String, now: Long): Boolean =
    now < getLong("allow", 0) || now < getLong("appAllow/$app", 0) ||
        (app == getString("appAllowTarget", null) && now < getLong("appAllowUntil", 0))

// Each matching, unpaused rule enforces independently. A missing usage
// permission disables only the daily-usage condition, not other rules.
internal fun ruleBlocks(immediate: Boolean, scheduled: Boolean, limit: Int, used: Int?, overOpens: Boolean): Boolean =
    immediate || scheduled || (limit > 0 && used != null && used >= limit) || overOpens

internal fun blockingRules(
    matching: List<SharedPreferences>,
    now: Long,
    scheduled: (SharedPreferences) -> Boolean,
    usage: () -> Int?,
    overOpens: (SharedPreferences) -> Boolean,
): List<SharedPreferences> = matching.filter { rule ->
    val limit = rule.getInt("limit", 0)
    ruleBlocks(
        now < rule.timedBlockEnd(now),
        scheduled(rule),
        limit,
        if (limit > 0) usage() else null,
        overOpens(rule),
    )
}

// A selected day is the day the block begins, including overnight blocks.
internal fun inRuleWindow(minute: Int, dow: Int, days: Int, from: Int, to: Int): Boolean {
    if (from == to) return false
    val inWindow = if (from < to) minute in from until to else minute >= from || minute < to
    val startDay = if (from > to && minute < to) (dow + 6) % 7 else dow
    return inWindow && (days == 0 || (days and (1 shl startDay)) != 0)
}

internal fun matchingRules(
    stores: Collection<SharedPreferences>, app: String, now: Long,
): List<SharedPreferences> = stores.filter {
    app in it.ruleTargets() && !it.allowsApp(app, now) &&
        it.getLong("until", 0).let { end ->
            end == 0L || (end > now && it.timedBlockEnd(now) > now)
        }
}

// The native guard can expire the focus rule even if Flutter is in the
// background or its timer is no longer running.
internal fun focusDeadline(now: Long, remaining: Long): Long =
    now + remaining.coerceIn(0, 180 * 60_000L)

// Bound and validate the relative work windows from Flutter before installing
// them as an app-opening rule. Separate windows leave real gaps for breaks.
internal fun encodeFocusWindows(now: Long, remaining: Long, windows: List<List<Long>>): String {
    require(windows.size in 1..4)
    var previous = -1L
    return windows.joinToString(",") { pair ->
        require(pair.size == 2)
        val (start, end) = pair
        require(start > previous && start >= 0 && end > start && end <= remaining)
        previous = end
        "${now + start}:${now + end}"
    }
}

internal fun SharedPreferences.timedBlockEnd(now: Long): Long {
    val until = getLong("until", 0)
    val windows = getString("focusWindows", null) ?: return until
    if (until <= now) return 0
    for (entry in windows.split(',')) {
        val start = entry.substringBefore(':').toLongOrNull() ?: continue
        val end = entry.substringAfter(':').toLongOrNull() ?: continue
        if (now >= start && now < end) return minOf(end, until)
    }
    return 0
}
