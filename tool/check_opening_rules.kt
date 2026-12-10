package com.example.bak
import android.content.SharedPreferences
import java.lang.reflect.Proxy

fun prefs(vararg entries: Pair<String, Any>): SharedPreferences {
    val data = mapOf(*entries)
    return Proxy.newProxyInstance(
        SharedPreferences::class.java.classLoader, arrayOf(SharedPreferences::class.java)
    ) { _, method, args ->
        when (method.name) {
            "getLong", "getInt", "getBoolean", "getString", "getStringSet" -> data[args[0]] ?: args[1]
            "hashCode" -> System.identityHashCode(data)
            "equals" -> false
            else -> error(method.name)
        }
    } as SharedPreferences
}

fun main() {
    val video = "app.video"
    val game = "app.game"
    val limit = prefs("limit" to 30, "targets" to setOf(video, game))
    val bedtime = prefs("sched" to true, "targets" to setOf(video))
    val pausedLimit = prefs("limit" to 30, "targets" to setOf(video, game), "allow" to 2000L)
    val appBreakLimit = prefs("limit" to 30, "targets" to setOf(video, game), "appAllow/$video" to 2000L)
    val appBreakBedtime = prefs("sched" to true, "targets" to setOf(video), "appAllow/$video" to 2000L)
    fun blocked(app: String, stores: List<SharedPreferences>, used: Int?, night: Boolean, now: Long = 1000) =
        blockingRules(matchingRules(stores, app, now), now,
            { night && it.getBoolean("sched", false) }, { used }, { false }).size
    check(blocked(video, listOf(limit, bedtime), 30, true) == 2)
    check(blocked(video, listOf(limit, bedtime), 29, false) == 0)
    check(blocked(video, listOf(limit, bedtime), 40, false) == 1)
    check(blocked(video, listOf(limit, bedtime), null, true) == 1)
    check(blocked(video, listOf(pausedLimit, bedtime), 30, true) == 1)
    check(blocked(game, listOf(limit, bedtime), 12, true) == 0)
    check(blocked(video, listOf(appBreakLimit, appBreakBedtime), 80, true) == 0)
    check(blocked(game, listOf(appBreakLimit, appBreakBedtime), 80, true) == 1)
    check(blocked(video, listOf(appBreakLimit, appBreakBedtime), 80, true, 2000) == 2)
    val expired = prefs("until" to 900L, "targets" to setOf(video))
    check(matchingRules(listOf(expired), video, 1000).isEmpty())
    check(ruleBreakEnd(1000, 10, 3000) == 3000L)
    check(focusDeadline(1000, 120_000L) == 121_000L)
    check(focusDeadline(1000, Long.MAX_VALUE) == 10_801_000L)
    val focus = prefs("until" to focusDeadline(1000, 120_000), "targets" to setOf(video))
    check(blocked(video, listOf(focus, limit, bedtime), 30, true) == 3)
    check(blocked(video, listOf(focus, limit, bedtime), 30, true, 121_000) == 2)
    check(inRuleWindow(60, 6, 1 shl 5, 22 * 60, 7 * 60))
    val workWindows = encodeFocusWindows(1000, 150_000, listOf(
        listOf(0L, 60_000L), listOf(90_000L, 150_000L)
    ))
    val pomodoro = prefs("until" to 151_000L, "focusWindows" to workWindows, "targets" to setOf(video))
    check(pomodoro.timedBlockEnd(1000) == 61_000L)
    check(pomodoro.timedBlockEnd(61_000) == 0L)
    check(pomodoro.timedBlockEnd(90_999) == 0L)
    check(pomodoro.timedBlockEnd(91_000) == 151_000L)
    check(blocked(video, listOf(pomodoro, bedtime), 0, true, 70_000) == 1)
    check(blocked(video, listOf(pomodoro, bedtime), 0, true, 95_000) == 2)
    check(blocked(video, listOf(pomodoro, bedtime), 0, false, 151_000) == 0)
    check(runCatching {
        encodeFocusWindows(0, 1000, listOf(listOf(0L, 900L), listOf(850L, 1000L)))
    }.isFailure)
    println("24 concurrent-rule and break checks passed")
}
