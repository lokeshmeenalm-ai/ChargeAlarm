Charge Alarm 2.0 — complete app

Features:
- Charger लगते ही auto monitoring + selected % पर alarm
- Full charge (100%) alarm, overcharge reminder
- Low battery alarm (threshold)
- Temperature / overheat warning
- Anti-theft: charger निकलने पर alarm
- Snooze, auto-stop timer, rising volume, flashlight blink, vibration
- Live stats: temp, voltage, current, health, estimated time to target
- Charging history, reboot restart, battery optimization & notification shortcut
- Android 6+ (minSdk 23)

Build:
  gradle assembleDebug
APK:
  app/build/outputs/apk/debug/app-debug.apk

Note: Android 10+ में background से app auto full-open नहीं हो सकता (Google policy),
इसलिए उन devices पर full-screen alarm notification आता है। सही से चलने के लिए
app में "Battery optimization बंद करें" button दबाएँ।
