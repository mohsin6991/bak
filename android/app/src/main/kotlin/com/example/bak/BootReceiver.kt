package com.example.bak

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

// After a reboot the accessibility service re-arms itself from saved prefs via
// onServiceConnected. This receiver additionally re-schedules the daily
// watchdog/budget check so reliability nudges resume without the user having to
// reopen BAK. WorkManager also persists periodic work across reboot; this is a
// belt-and-suspenders guarantee.
class BootReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action == Intent.ACTION_BOOT_COMPLETED) scheduleBrainWatch(context)
    }
}
