# BAK functional parity checklist

Reference: Smolworks' Brainrot for iPhone ([App Store](https://apps.apple.com/app/id6744338972), [official product site](https://thebrainrotapp.com/), [developer FAQ](https://thebrainrotapp.com/faq.html)). Preserve the behavior goals, not the original app's code, artwork, or copy. Public materials do not show every paid, onboarding, or release-specific screen.

| Feature in reference | BAK status / remaining work |
| --- | --- |
| Brain reacts to distracting screen time | BAK already has a decaying/healing mascot and distracting-app usage summary. Verify device classifications and permission-denied states. |
| Pick apps and shield them | Android has a user-enabled return-to-Home intervention, not a hard shield. iPhone has no native shield yet. Implement and verify Apple's authorized system picker and shielding path. |
| Block websites | Not implemented. Verify domain shielding on iPhone and supported Android options separately. |
| Pause before reopening; let through for a short time | This branch adds an intentional prompt and selectable timed breaks inside BAK's Android rule. The on-launch interruption experience, per-app overrides and expiry behavior still need product and hardware validation. |
| Instant and scheduled blocks | Experimental on Android. The reference advertises categories and daily allowances as well. Verify overnight days, multiple schedules, time budgets, revocation and OEM reliability. No iPhone schedule enforcement. |
| Focus timer and Pomodoro | BAK has a persistent, manual focus timer. Automated focus/break cycles and their settings still need implementation. |
| Mindful breaks | Timed access is not a full guided break flow; map and verify the reference flow separately. |
| Activity insights and weekly report | BAK has session history, a weekly recap, a streak and a trend. Pickups, category breakdowns, comparable weekly stats and report notifications need review. |
| Streak-driven themes and recurring challenges | BAK has streak milestones; theme unlocks and challenges remain. Build original themes/challenges and optional alternate app icons. |
| Additional interruption styles | The published release history mentions a screen-time receipt; verify exact flows in the installed version. BAK has no such interruption yet. |
| Settings and device syncing | BAK has local data and a daily usage budget. The reference advertises rules/settings sync across iOS devices and a troubleshooting refresh. These are not in BAK. |
| Subscription and trial | Not implemented. Match entitlements only after the owner's pricing and product decisions; no purchase or paywall imposed by this branch. |

Use a real iPhone walkthrough to catch anything absent from the listing. For iOS native testing, use a signed device build with the appropriate Apple capabilities. Android enforcement and data behavior require Android device checks; do not claim equivalence from widget tests.

## iPhone reference walkthrough: screen captures
The owner's captures show a mascot and summary dashboard (time, pickups, focus,
top apps); active blockers, an add flow, Daily Limit and Bedtime presets and
saved app lists; a Focus setup panel with duration, target apps and an optional
strict mode; Stats metric switching, date navigation, daily curves and weekly
comparisons; plus settings for excluded apps, block screens, challenges,
notifications, rewards and a typing-animation preference. The captures do not
show the actual blocked-app interruption or what the strict-mode toggle does.

This branch adds the Stats metric switch, day selection, seven-day bars and
averages. Focus comes from saved timer history; the Android usage option is
explicitly limited to recorded distracting-app totals, not device-wide screen
time. Missing usage records stay distinct from genuine zeroes. Hourly curves,
pickups, device-wide totals and native iPhone reports are not implemented.

## Blocked-opening reference follow-up
The final two captures show a system shield that names the unavailable app,
followed by a separate access-choice screen with 5, 10 or 30 minutes and an
option to decline. BAK now mirrors those decision steps in its **in-app**
break entry using its own artwork and wording. Declining or backing out
does not change the rule. The current Android service still returns the user
to Home after a matching event; it does not open this screen from another app.
Native iOS shielding and launching the flow from a system intervention are
still unimplemented.

## Android: automatic pause after a matching redirect

In **Block**, enable the Accessibility service, save a rule for a
nonessential app, then turn on **Open BAK when a rule kicks in**. This option is
off until the user enables it. When a selected app triggers the rule, the service
requests Home, then asks Android to open BAK's pause screen. No screen content is
read and no overlay is used. If Android denies the activity start, the Home
redirect is still the fallback. Choosing an exception from the automatically
opened screen applies only to the app that caused that event; exiting does not
change the rule. The user reopens the original app themselves.

Flutter tests cover the cold-start bridge and ticket-backed duration. Verify the
actual start from a selected app, no start for an unselected/allowed app,
disabling the option, returning from a break and not granting a stale prompt on
both cold and warm physical Android devices. This is not iPhone shielding.

## Android: Block overview and setup

The **Block** tab shows the current rule, access/permission warnings and break
controls. Choose **Block now** for 15 minutes, **Daily Limit** for a per-app
daily budget, **Bedtime** (defaults to 10 p.m.–7 a.m.), or **Custom rule** for
combined conditions. The user confirms replacement within the same rule type only. Presets do not save until the user
reviews the app selection and confirms. For an overnight schedule, selected
days refer to the evening on which the window begins.


## Android: concurrent Daily Limit and Bedtime

Daily Limit and Bedtime retain their own apps, settings, and manual breaks.
A general rule (Block now or Custom) can coexist with both. Opening a target
redirects to Home if any unpaused rule for that app applies. Taking a manual
break on one card does not pause the other rules. A break from the automatic
pause screen gives temporary access to the triggering app only, including
when both presets cover it. Each rule's timer still ends at its original time.
Existing single-condition daily limits and schedules move to the matching
preset on upgrade; combinations stay under Custom.

To run the Android rule logic check on a JVM (no phone required), from the
repository root with Kotlin, Java and an Android SDK platform installed:

```sh
sdk_jar="$ANDROID_HOME/platforms/android-36/android.jar"
kotlinc android/app/src/main/kotlin/com/example/bak/OpeningRules.kt \
  tool/check_opening_rules.kt -cp "$sdk_jar" -include-runtime -d /tmp/bak-rules.jar
java -cp "/tmp/bak-rules.jar:$sdk_jar" com.example.bak.Check_opening_rulesKt
```

## Android: choose apps for a focus session

On **Focus**, choose a duration and optionally select apps. BAK adds a separate
block only while the timer runs; pause or end the timer without changing saved
Daily Limit or Bedtime rules. An Android deadline ends the block even if the
Flutter timer is in the background. Without Accessibility, the timer still
works and BAK tells you that app blocking is off. Android's existing optional
automatic pause screen can still grant a temporary exception for one app.
Focus breaks/Pomodoro cycles, stricter focus mode and iPhone shielding are
separate work.

## Pomodoro

Choose **Focus → Pomodoro** for two to four focus rounds with automatic breaks.
You can change the focus length and break length, pause the whole cycle, or end
it early. Session history counts focus time only. The single timer is unchanged.

On Android, selected apps are covered only during the focus windows, including
when BAK is in the background. Daily Limit and Bedtime stay active independently.
Android still evaluates rules on app/window opening; it does not forcibly close
an app already open at the instant a break ends. Background phase notifications
and iPhone shielding are not included.

## Saved app lists

On Android, **Block → Saved app lists** lets you create, edit, or delete named
groups of apps. Pick a list in Focus/Pomodoro or any Block rule editor to copy
its currently available apps into that setup. Using a list replaces only the
draft selection, not the saved rule until you save it. Existing sessions and
rules keep their own app selections. Lists stay on this device.
