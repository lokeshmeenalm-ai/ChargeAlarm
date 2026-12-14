#!/usr/bin/env bash
set -euo pipefail

echo "=== Applying ChargeAlarm v23.2 (Silent Notification Only During Any SIM or Social Media/VoIP Call) ==="

python3 - << 'PYEOF'
# 1. DeviceCompat.java — Universal zero-permission SIM + Social Media/VoIP Call Detection
dc_path = "app/src/main/java/com/chargealarm/app/DeviceCompat.java"
with open(dc_path, "r", encoding="utf-8") as f:
    dc = f.read()

if "isInActiveCall" not in dc:
    anchor = "    public static int sensorSamplingDelay(Context ctx) {"
    call_helper = """    public static boolean isInActiveCall(Context ctx) {
        if (ctx == null) return false;
        try {
            android.media.AudioManager am = (android.media.AudioManager) ctx.getApplicationContext()
                    .getSystemService(Context.AUDIO_SERVICE);
            if (am != null) {
                int mode = am.getMode();
                if (mode == android.media.AudioManager.MODE_IN_CALL
                        || mode == android.media.AudioManager.MODE_IN_COMMUNICATION
                        || mode == android.media.AudioManager.MODE_RINGTONE
                        || mode == 4
                        || mode == 5
                        || mode == 6) {
                    return true;
                }
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                    java.util.List<android.media.AudioPlaybackConfiguration> configs = am.getActivePlaybackConfigurations();
                    if (configs != null) {
                        for (android.media.AudioPlaybackConfiguration cfg : configs) {
                            if (cfg == null) continue;
                            android.media.AudioAttributes attrs = cfg.getAudioAttributes();
                            if (attrs == null) continue;
                            int usage = attrs.getUsage();
                            if (usage == android.media.AudioAttributes.USAGE_VOICE_COMMUNICATION
                                    || usage == android.media.AudioAttributes.USAGE_VOICE_COMMUNICATION_SIGNALLING
                                    || usage == android.media.AudioAttributes.USAGE_NOTIFICATION_RINGTONE) {
                                return true;
                            }
                        }
                    }
                }
            }
        } catch (Throwable ignored) {}
        return false;
    }

    public static int sensorSamplingDelay(Context ctx) {"""
    assert anchor in dc, "sensorSamplingDelay anchor not found in DeviceCompat.java"
    dc = dc.replace(anchor, call_helper, 1)
    with open(dc_path, "w", encoding="utf-8") as f:
        f.write(dc)
print("OK: DeviceCompat.java updated")

# 2. Prefs.java — Add SILENT_DURING_CALL (default true) & shouldSilenceForCall()
prefs_path = "app/src/main/java/com/chargealarm/app/Prefs.java"
with open(prefs_path, "r", encoding="utf-8") as f:
    prefs = f.read()

if "SILENT_DURING_CALL" not in prefs:
    p_anchor = '    public static final String OVERRIDE_SILENT_MODE = "override_silent_mode";'
    assert p_anchor in prefs, "OVERRIDE_SILENT_MODE anchor not found"
    prefs = prefs.replace(
        p_anchor,
        p_anchor + '\n    public static final String SILENT_DURING_CALL = "silent_during_call";',
        1
    )

def_anchor = '        if (!p.contains(OVERRIDE_SILENT_MODE)) e.putBoolean(OVERRIDE_SILENT_MODE, true);'
if "p.contains(SILENT_DURING_CALL)" not in prefs and def_anchor in prefs:
    prefs = prefs.replace(
        def_anchor,
        def_anchor + '\n        if (!p.contains(SILENT_DURING_CALL)) e.putBoolean(SILENT_DURING_CALL, true);',
        1
    )

if "shouldSilenceForCall" not in prefs:
    m_anchor = "    public static boolean isQuietNow(Context c) {"
    assert m_anchor in prefs, "isQuietNow anchor not found"
    helper = """    public static boolean shouldSilenceForCall(Context c) {
        if (c == null) return false;
        return get(c).getBoolean(SILENT_DURING_CALL, true) && DeviceCompat.isInActiveCall(c);
    }

    public static boolean isQuietNow(Context c) {"""
    prefs = prefs.replace(m_anchor, helper, 1)

with open(prefs_path, "w", encoding="utf-8") as f:
    f.write(prefs)
print("OK: Prefs.java updated")

# 3. BatteryMonitorService.java — Silent-only notification channel + call silence guard
bms_path = "app/src/main/java/com/chargealarm/app/BatteryMonitorService.java"
with open(bms_path, "r", encoding="utf-8") as f:
    bms = f.read()

if "CH_CALL_SILENT" not in bms:
    ch_anchor = '    private static final String CH_ALARM = "charging_alarm";'
    assert ch_anchor in bms, "CH_ALARM anchor not found"
    bms = bms.replace(
        ch_anchor,
        ch_anchor + '\n    private static final String CH_CALL_SILENT = "charging_alarm_call_silent";',
        1
    )

    ch_reg_anchor = '            m.createNotificationChannel(alarm);'
    assert ch_reg_anchor in bms, "createNotificationChannel(alarm) anchor not found"
    ch_reg_add = """            m.createNotificationChannel(alarm);
            NotificationChannel callSilent = new NotificationChannel(
                    CH_CALL_SILENT, "Call Silent Alerts", NotificationManager.IMPORTANCE_DEFAULT);
            callSilent.setSound(null, null);
            callSilent.enableVibration(false);
            m.createNotificationChannel(callSilent);"""
    bms = bms.replace(ch_reg_anchor, ch_reg_add, 1)

    fire_anchor = '    private void fireAlarm(int value, String type) {'
    assert fire_anchor in bms, "fireAlarm anchor not found"
    call_guard = """    private void fireAlarm(int value, String type) {
        if (!"test".equals(type) && Prefs.shouldSilenceForCall(this)) {
            if ("motion".equals(type) || "theft".equals(type) || "temp".equals(type) || "slow".equals(type)) {
                try { if (history != null) history.addSecurityAlert(type, BatteryInfo.read(this).percent); } catch (Exception ignored) {}
            }
            stopServiceAlarmPlayback();
            String title = titleFor(this, type, value);
            boolean hi = Prefs.isHindi(this);
            Intent openMain = new Intent(this, MainActivity.class);
            openMain.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK | Intent.FLAG_ACTIVITY_CLEAR_TOP);
            PendingIntent pi = PendingIntent.getActivity(this, type.hashCode(), openMain,
                    PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE);
            Notification n = new NotificationCompat.Builder(this, CH_CALL_SILENT)
                    .setSmallIcon(R.drawable.ic_notification)
                    .setContentTitle(title)
                    .setContentText(hi ? "कॉल के दौरान अलार्म साइलेंट रखा गया" : "Alarm silenced during active call")
                    .setPriority(NotificationCompat.PRIORITY_DEFAULT)
                    .setSilent(true)
                    .setContentIntent(pi)
                    .setAutoCancel(true)
                    .build();
            NotificationManager nm = (NotificationManager) getSystemService(Context.NOTIFICATION_SERVICE);
            if (nm != null) nm.notify(N_ALARM, n);
            return;
        }"""
    bms = bms.replace(fire_anchor, call_guard, 1)

    play_anchor = '    private void startServiceAlarmPlayback(String type, int value, boolean quiet) {\n        stopServiceAlarmPlayback();'
    assert play_anchor in bms, "startServiceAlarmPlayback anchor not found"
    bms = bms.replace(
        play_anchor,
        play_anchor + '\n        if (!"test".equals(type) && Prefs.shouldSilenceForCall(this)) return;',
        1
    )

with open(bms_path, "w", encoding="utf-8") as f:
    f.write(bms)
print("OK: BatteryMonitorService.java updated")

# 4. AlarmActivity.java — Defense-in-depth sound guard during calls
aa_path = "app/src/main/java/com/chargealarm/app/AlarmActivity.java"
with open(aa_path, "r", encoding="utf-8") as f:
    aa = f.read()

if "shouldSilenceForCall" not in aa:
    aa_anchor = "    private boolean canPlaySoundNow() {"
    assert aa_anchor in aa, "canPlaySoundNow anchor not found"
    aa = aa.replace(
        aa_anchor,
        aa_anchor + '\n        if (!"test".equals(type) && Prefs.shouldSilenceForCall(this)) return false;',
        1
    )
    with open(aa_path, "w", encoding="utf-8") as f:
        f.write(aa)
print("OK: AlarmActivity.java updated")

# 5. VoiceAnnouncer.java — Keep voice announcements silent during any call
va_path = "app/src/main/java/com/chargealarm/app/VoiceAnnouncer.java"
with open(va_path, "r", encoding="utf-8") as f:
    va = f.read()

if "shouldSilenceForCall" not in va:
    va_anchor = "        if (context == null || text == null || text.isEmpty()) return;"
    assert va_anchor in va, "VoiceAnnouncer speakOnce anchor not found"
    va = va.replace(
        va_anchor,
        va_anchor + "\n        if (Prefs.shouldSilenceForCall(context)) return;",
        1
    )
    with open(va_path, "w", encoding="utf-8") as f:
        f.write(va)
print("OK: VoiceAnnouncer.java updated")

# 6. MainActivity.java — Add 'कॉल के दौरान साइलेंट मोड' switch in Alarms -> Smart Alarm Logic (default ON)
ma_path = "app/src/main/java/com/chargealarm/app/MainActivity.java"
with open(ma_path, "r", encoding="utf-8") as f:
    ma = f.read()

if "Prefs.SILENT_DURING_CALL" not in ma:
    ma_anchor = '        addSwitchRow(smartCard, tr("धीरे-धीरे तेज़ होने वाला अलार्म", "Gradual Rising Alarm"),'
    assert ma_anchor in ma, "smartCard switch anchor not found"
    call_switch = """        addSwitchRow(smartCard,
                tr("कॉल के दौरान साइलेंट मोड (केवल नोटिफिकेशन)", "Silent During Calls (Notification Only)"),
                tr("SIM या सोशल मीडिया कॉल (WhatsApp/Instagram आदि) के दौरान अलार्म व वॉइस बंद रखकर केवल साइलेंट नोटिफिकेशन दिखाए",
                   "Keeps alarms & voice silent during any SIM or social media call, showing only a silent notification"),
                Prefs.SILENT_DURING_CALL, null);
"""
    ma = ma.replace(ma_anchor, call_switch + ma_anchor, 1)
    with open(ma_path, "w", encoding="utf-8") as f:
        f.write(ma)
print("OK: MainActivity.java updated")

# 7. Bump version to v23.2 (versionCode 31)
bg_path = "app/build.gradle"
with open(bg_path, "r", encoding="utf-8") as f:
    bg = f.read()
bg = bg.replace("versionCode 30", "versionCode 31").replace("versionName '23.1'", "versionName '23.2'")
with open(bg_path, "w", encoding="utf-8") as f:
    f.write(bg)

app_path = "app/src/main/java/com/chargealarm/app/ChargeAlarmApp.java"
with open(app_path, "r", encoding="utf-8") as f:
    app_src = f.read()
app_src = app_src.replace('pw.println("ChargeAlarm v23.1 Crash Report");', 'pw.println("ChargeAlarm v23.2 Crash Report");')
with open(app_path, "w", encoding="utf-8") as f:
    f.write(app_src)

print("OK: Bumped to v23.2 (versionCode 31)")
PYEOF
