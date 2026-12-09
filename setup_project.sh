#!/usr/bin/env bash
set -euo pipefail

python3 - << 'EOF_PATCH'
import pathlib, re

def patch_file(path_str, replacements):
    p = pathlib.Path(path_str)
    txt = p.read_text(encoding="utf-8")
    for idx, (old, new) in enumerate(replacements):
        if old not in txt:
            raise RuntimeError(f"Patch failed on {path_str} step {idx}: anchor not found:\n{old}")
        txt = txt.replace(old, new, 1)
    p.write_text(txt, encoding="utf-8")

def ensure_import(path_str, imp_line):
    p = pathlib.Path(path_str)
    txt = p.read_text(encoding="utf-8")
    if imp_line not in txt:
        txt = txt.replace("import android.content.Context;", "import android.content.Context;\n" + imp_line, 1)
        p.write_text(txt, encoding="utf-8")

# 1. app/build.gradle: bump versionCode 13 -> 14, versionName 8.5 -> 9.0
patch_file("app/build.gradle", [
    ("versionCode 13", "versionCode 14"),
    ("versionName '8.5'", "versionName '9.0'")
])

# 2. Prefs.java: add v9.0 keys + isDeviceLocked()
ensure_import("app/src/main/java/com/chargealarm/app/Prefs.java", "import android.app.KeyguardManager;")
patch_file("app/src/main/java/com/chargealarm/app/Prefs.java", [
    (
        'public static final String CUSTOM_ALERT_MODE = "custom_alert_mode";',
        'public static final String CUSTOM_ALERT_MODE = "custom_alert_mode";\n'
        '    public static final String ANTITHEFT_GRACE_SECONDS = "antitheft_grace_seconds";\n'
        '    public static final String GUARD_ONLY_WHEN_LOCKED = "guard_only_when_locked";\n'
        '    public static final String MOTION_SENSITIVITY = "motion_sensitivity";\n'
        '    public static final String MOTION_DELAY_SECONDS = "motion_delay_seconds";\n'
        '    public static final String DEVELOPER_OPTIONS_ENABLED = "developer_options_enabled";'
    ),
    (
        'if (!p.contains(CUSTOM_ALERT_MODE)) e.putInt(CUSTOM_ALERT_MODE, 0);',
        'if (!p.contains(CUSTOM_ALERT_MODE)) e.putInt(CUSTOM_ALERT_MODE, 0);\n'
        '        if (!p.contains(ANTITHEFT_GRACE_SECONDS)) e.putInt(ANTITHEFT_GRACE_SECONDS, 10);\n'
        '        if (!p.contains(GUARD_ONLY_WHEN_LOCKED)) e.putBoolean(GUARD_ONLY_WHEN_LOCKED, true);\n'
        '        if (!p.contains(MOTION_SENSITIVITY)) e.putInt(MOTION_SENSITIVITY, 1);\n'
        '        if (!p.contains(MOTION_DELAY_SECONDS)) e.putInt(MOTION_DELAY_SECONDS, 5);\n'
        '        if (!p.contains(DEVELOPER_OPTIONS_ENABLED)) e.putBoolean(DEVELOPER_OPTIONS_ENABLED, false);'
    ),
    (
        'public static boolean isDark(Context c) {',
        'public static boolean isDeviceLocked(Context c) {\n'
        '        try {\n'
        '            KeyguardManager km = (KeyguardManager) c.getSystemService(Context.KEYGUARD_SERVICE);\n'
        '            return km != null && km.isKeyguardLocked();\n'
        '        } catch (Exception e) { return false; }\n'
        '    }\n\n'
        '    public static boolean isDark(Context c) {'
    )
])

# 3. PowerReceiver.java: respect GUARD_ONLY_WHEN_LOCKED before firing ACTION_THEFT
pr_p = pathlib.Path("app/src/main/java/com/chargealarm/app/PowerReceiver.java")
pr_txt = pr_p.read_text(encoding="utf-8")
pr_txt, n_pr = re.subn(
    r'if\s*\(\s*Prefs\.get\(context\)\.getBoolean\(Prefs\.ANTITHEFT_ENABLED,\s*false\)\s*\)',
    'if (Prefs.get(context).getBoolean(Prefs.ANTITHEFT_ENABLED, false)\n'
    '                    && (!Prefs.get(context).getBoolean(Prefs.GUARD_ONLY_WHEN_LOCKED, true) || Prefs.isDeviceLocked(context)))',
    pr_txt,
    count=1
)
assert n_pr == 1, "PowerReceiver ANTITHEFT_ENABLED check not found"
pr_p.write_text(pr_txt, encoding="utf-8")

# 4. BatteryMonitorService.java:
#   - Anti-theft customizable Grace Period countdown (cancels automatically if owner unlocks phone or replugs charger)
#   - Lock-only guard check for both Motion & Anti-Theft
#   - Tuned Motion Sensor sensitivity (Low/Medium/High) + sustained-hit filter + configurable delay
#   - Strict Zero-RAM cleanup on cancel/stop/destroy
ensure_import("app/src/main/java/com/chargealarm/app/BatteryMonitorService.java", "import android.os.Handler;")
ensure_import("app/src/main/java/com/chargealarm/app/BatteryMonitorService.java", "import android.os.Looper;")

bms_p = pathlib.Path("app/src/main/java/com/chargealarm/app/BatteryMonitorService.java")
bms_txt = bms_p.read_text(encoding="utf-8")

patch_file("app/src/main/java/com/chargealarm/app/BatteryMonitorService.java", [
    (
        "private PowerManager.WakeLock motionWakeLock;",
        "private PowerManager.WakeLock motionWakeLock;\n"
        "    private PowerManager.WakeLock graceWakeLock;\n"
        "    private final Handler graceHandler = new Handler(Looper.getMainLooper());\n"
        "    private boolean graceActive = false;\n"
        "    private int graceRemaining = 0;\n"
        "    private int motionHitCount = 0;\n"
        "    private long motionWindowStart = 0L;"
    ),
    (
        '        if (ACTION_THEFT.equals(action)) {\n'
        '            BatteryInfo b = BatteryInfo.read(this);\n'
        '            startForeground(N_MONITOR, monitorNotification(b));\n'
        '            IntruderSelfieManager.captureSilently(this, "चार्जर हटाया गया (एंटी-थेफ्ट)", "Charger unplugged (Anti-Theft)");\n'
        '            fireAlarm(b.percent, "theft");\n'
        '            return START_NOT_STICKY;\n'
        '        }',
        '        if (ACTION_THEFT.equals(action)) {\n'
        '            BatteryInfo b = BatteryInfo.read(this);\n'
        '            startTheftGraceOrFire(b);\n'
        '            return START_NOT_STICKY;\n'
        '        }'
    ),
    (
        '            if (prefs.getBoolean(Prefs.ANTITHEFT_ENABLED, false)) {\n'
        '                if (!theftFired) {\n'
        '                    theftFired = true;\n'
        '                    IntruderSelfieManager.captureSilently(this, "चार्जर हटाया गया (एंटी-थेफ्ट)", "Charger unplugged (Anti-Theft)");\n'
        '                    fireAlarm(b.percent, "theft");\n'
        '                }\n'
        '                return;\n'
        '            }',
        '            if (prefs.getBoolean(Prefs.ANTITHEFT_ENABLED, false)) {\n'
        '                boolean onlyLocked = prefs.getBoolean(Prefs.GUARD_ONLY_WHEN_LOCKED, true);\n'
        '                if (!onlyLocked || Prefs.isDeviceLocked(this)) {\n'
        '                    startTheftGraceOrFire(b);\n'
        '                    return;\n'
        '                }\n'
        '            }'
    ),
    (
        '    private void releaseMotionWakeLock() {',
        '    private void cancelGraceCountdown() {\n'
        '        graceActive = false;\n'
        '        graceHandler.removeCallbacksAndMessages(null);\n'
        '        try {\n'
        '            if (graceWakeLock != null && graceWakeLock.isHeld()) graceWakeLock.release();\n'
        '        } catch (Exception ignored) {}\n'
        '    }\n\n'
        '    private void startTheftGraceOrFire(BatteryInfo b) {\n'
        '        if (theftFired || graceActive) return;\n'
        '        boolean onlyLocked = prefs.getBoolean(Prefs.GUARD_ONLY_WHEN_LOCKED, true);\n'
        '        if (onlyLocked && !Prefs.isDeviceLocked(this)) {\n'
        '            stopMonitoring();\n'
        '            return;\n'
        '        }\n'
        '        int graceSec = Math.max(0, prefs.getInt(Prefs.ANTITHEFT_GRACE_SECONDS, 10));\n'
        '        startForeground(N_MONITOR, monitorNotification(b));\n'
        '        if (graceSec <= 0) {\n'
        '            theftFired = true;\n'
        '            IntruderSelfieManager.captureSilently(this, "चार्जर हटाया गया (एंटी-थेफ्ट)", "Charger unplugged (Anti-Theft)");\n'
        '            fireAlarm(b.percent, "theft");\n'
        '            return;\n'
        '        }\n'
        '        graceActive = true;\n'
        '        graceRemaining = graceSec;\n'
        '        try {\n'
        '            PowerManager pm = (PowerManager) getSystemService(Context.POWER_SERVICE);\n'
        '            if (pm != null) {\n'
        '                graceWakeLock = pm.newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, "ChargeAlarm:TheftGraceWL");\n'
        '                graceWakeLock.setReferenceCounted(false);\n'
        '                graceWakeLock.acquire((graceSec + 8) * 1000L);\n'
        '            }\n'
        '        } catch (Exception ignored) {}\n'
        '        Runnable tick = new Runnable() {\n'
        '            @Override public void run() {\n'
        '                if (!graceActive) return;\n'
        '                BatteryInfo cur = BatteryInfo.read(BatteryMonitorService.this);\n'
        '                if (cur.charging) {\n'
        '                    cancelGraceCountdown();\n'
        '                    startForeground(N_MONITOR, monitorNotification(cur));\n'
        '                    return;\n'
        '                }\n'
        '                if (!Prefs.isDeviceLocked(BatteryMonitorService.this)) {\n'
        '                    cancelGraceCountdown();\n'
        '                    stopMonitoring();\n'
        '                    return;\n'
        '                }\n'
        '                if (graceRemaining <= 0) {\n'
        '                    cancelGraceCountdown();\n'
        '                    theftFired = true;\n'
        '                    IntruderSelfieManager.captureSilently(BatteryMonitorService.this,\n'
        '                            "चार्जर हटाया गया (एंटी-थेफ्ट)", "Charger unplugged (Anti-Theft)");\n'
        '                    fireAlarm(cur.percent, "theft");\n'
        '                    return;\n'
        '                }\n'
        '                boolean hi = Prefs.isHindi(BatteryMonitorService.this);\n'
        '                String title = hi ? ("एंटी-थेफ्ट अलर्ट (" + graceRemaining + " सेकंड)")\n'
        '                        : ("Anti-Theft Grace (" + graceRemaining + "s)");\n'
        '                String body = hi ? "अलार्म रोकने के लिए फोन अनलॉक करें या चार्जर वापस लगाएं।"\n'
        '                        : "Unlock phone or reconnect charger to cancel alarm.";\n'
        '                Notification n = new NotificationCompat.Builder(BatteryMonitorService.this, CH_MONITOR)\n'
        '                        .setSmallIcon(R.drawable.ic_notification)\n'
        '                        .setContentTitle(title).setContentText(body)\n'
        '                        .setOngoing(true).setOnlyAlertOnce(true).build();\n'
        '                startForeground(N_MONITOR, n);\n'
        '                graceRemaining--;\n'
        '                graceHandler.postDelayed(this, 1000L);\n'
        '            }\n'
        '        };\n'
        '        graceHandler.post(tick);\n'
        '    }\n\n'
        '    private void releaseMotionWakeLock() {'
    ),
    (
        "monitoringActive = false;\n        releaseMotionWakeLock();",
        "monitoringActive = false;\n        cancelGraceCountdown();\n        releaseMotionWakeLock();"
    ),
    (
        "public void onDestroy() {\n        releaseMotionWakeLock();",
        "public void onDestroy() {\n        cancelGraceCountdown();\n        releaseMotionWakeLock();"
    )
])

# Replace onSensorChanged with tuned sensitivity + sustained-movement filter + configurable delay + lock-only guard
bms_txt = bms_p.read_text(encoding="utf-8")
new_sensor_method = """    @Override
    public void onSensorChanged(SensorEvent event) {
        if (motionFired || !prefs.getBoolean(Prefs.MOTION_ALARM_ENABLED, false)) return;
        if (prefs.getBoolean(Prefs.GUARD_ONLY_WHEN_LOCKED, true) && !Prefs.isDeviceLocked(this)) {
            motionHitCount = 0;
            return;
        }
        int delaySec = Math.max(2, prefs.getInt(Prefs.MOTION_DELAY_SECONDS, 5));
        long now = System.currentTimeMillis();
        if (now - sessionStart < delaySec * 1000L) return;

        float x = event.values[0], y = event.values[1], z = event.values[2];
        double mag = Math.sqrt(x * x + y * y + z * z);
        double delta = Math.abs(mag - SensorManager.GRAVITY_EARTH);

        int sens = prefs.getInt(Prefs.MOTION_SENSITIVITY, 1);
        double threshold = (sens == 0) ? 4.6 : (sens == 2 ? 2.7 : 3.6);
        int neededHits = (sens == 0) ? 4 : (sens == 2 ? 2 : 3);

        if (delta > threshold) {
            if (motionHitCount == 0 || now - motionWindowStart > 750L) {
                motionWindowStart = now;
                motionHitCount = 1;
            } else {
                motionHitCount++;
            }
            if (motionHitCount >= neededHits) {
                motionFired = true;
                motionHitCount = 0;
                IntruderSelfieManager.captureSilently(this, "मोशन सेंसर ट्रिगर (फोन उठाया गया)", "Motion sensor triggered");
                fireAlarm(BatteryInfo.read(this).percent, "motion");
            }
        }
    }"""

bms_txt, n_sens = re.subn(
    r'    @Override\s+public void onSensorChanged\(SensorEvent event\)\s*\{.*?\n    \}',
    lambda m: new_sensor_method,
    bms_txt,
    count=1,
    flags=re.DOTALL
)
assert n_sens == 1, "onSensorChanged method not found in BatteryMonitorService.java"
bms_p.write_text(bms_txt, encoding="utf-8")

# 5. AlarmActivity.java: Lock-screen TTS fix (USAGE_ALARM + STREAM_ALARM + WakeLock + repeat for theft/motion + setShowWhenLocked)
ensure_import("app/src/main/java/com/chargealarm/app/AlarmActivity.java", "import android.media.AudioAttributes;")
ensure_import("app/src/main/java/com/chargealarm/app/AlarmActivity.java", "import android.media.AudioManager;")
ensure_import("app/src/main/java/com/chargealarm/app/AlarmActivity.java", "import android.os.PowerManager;")

aa_p = pathlib.Path("app/src/main/java/com/chargealarm/app/AlarmActivity.java")
aa_txt = aa_p.read_text(encoding="utf-8")

patch_file("app/src/main/java/com/chargealarm/app/AlarmActivity.java", [
    (
        "private TextToSpeech tts;",
        "private TextToSpeech tts;\n    private PowerManager.WakeLock alarmWakeLock;"
    ),
    (
        "super.onCreate(savedInstanceState);",
        "super.onCreate(savedInstanceState);\n"
        "        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O_MR1) {\n"
        "            setShowWhenLocked(true);\n"
        "            setTurnScreenOn(true);\n"
        "        }\n"
        "        try {\n"
        "            PowerManager pm = (PowerManager) getSystemService(Context.POWER_SERVICE);\n"
        "            if (pm != null) {\n"
        "                alarmWakeLock = pm.newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, \"ChargeAlarm:AlarmActiveWL\");\n"
        "                alarmWakeLock.setReferenceCounted(false);\n"
        "                alarmWakeLock.acquire(120_000L);\n"
        "            }\n"
        "        } catch (Exception ignored) {}"
    ),
    (
        '    private void startVoiceAnnouncement() {\n'
        '        if ("milestone".equals(type) && Prefs.get(this).getInt(Prefs.CUSTOM_ALERT_MODE, 0) == 1) return;\n'
        '        if (!Prefs.get(this).getBoolean(Prefs.VOICE_ANNOUNCE_ENABLED, true)) return;\n'
        '        tts = new TextToSpeech(this, status -> {\n'
        '            if (status == TextToSpeech.SUCCESS && tts != null) {\n'
        '                VoiceAnnouncer.applySettings(this, tts);\n'
        '                tts.speak(VoiceAnnouncer.alarmSpokenText(this, type, value),\n'
        '                        TextToSpeech.QUEUE_FLUSH, null, "charge_alarm_tts");\n'
        '            }\n'
        '        });\n'
        '    }',
        '    private void startVoiceAnnouncement() {\n'
        '        if ("milestone".equals(type) && Prefs.get(this).getInt(Prefs.CUSTOM_ALERT_MODE, 0) == 1) return;\n'
        '        if (!Prefs.get(this).getBoolean(Prefs.VOICE_ANNOUNCE_ENABLED, true)) return;\n'
        '        final boolean isSecurity = "theft".equals(type) || "motion".equals(type);\n'
        '        tts = new TextToSpeech(getApplicationContext(), status -> {\n'
        '            if (status == TextToSpeech.SUCCESS && tts != null) {\n'
        '                VoiceAnnouncer.applySettings(this, tts);\n'
        '                try {\n'
        '                    tts.setAudioAttributes(new AudioAttributes.Builder()\n'
        '                            .setUsage(AudioAttributes.USAGE_ALARM)\n'
        '                            .setContentType(AudioAttributes.CONTENT_TYPE_SPEECH)\n'
        '                            .build());\n'
        '                } catch (Exception ignored) {}\n'
        '                final String msg = VoiceAnnouncer.alarmSpokenText(this, type, value);\n'
        '                final Bundle params = new Bundle();\n'
        '                params.putInt(TextToSpeech.Engine.KEY_PARAM_STREAM, AudioManager.STREAM_ALARM);\n'
        '                params.putFloat(TextToSpeech.Engine.KEY_PARAM_VOLUME, 1.0f);\n'
        '                tts.speak(msg, TextToSpeech.QUEUE_FLUSH, params, "charge_alarm_tts");\n'
        '                if (isSecurity) {\n'
        '                    Runnable repeatTts = new Runnable() {\n'
        '                        @Override public void run() {\n'
        '                            if (tts != null && !isFinishing() && !isDestroyed()) {\n'
        '                                tts.speak(msg, TextToSpeech.QUEUE_FLUSH, params, "charge_alarm_tts_rep");\n'
        '                                handler.postDelayed(this, 7000L);\n'
        '                            }\n'
        '                        }\n'
        '                    };\n'
        '                    handler.postDelayed(repeatTts, 7000L);\n'
        '                }\n'
        '            }\n'
        '        });\n'
        '    }'
    ),
    (
        "private void stopAll() {",
        "private void stopAll() {\n"
        "        try { if (alarmWakeLock != null && alarmWakeLock.isHeld()) alarmWakeLock.release(); } catch (Exception ignored) {}"
    )
])

# 6. MainActivity.java:
#   - Hide technical badges (0 RAM, Zero-RAM Material You v8.5, Zero-RAM Idle, ramStatusText) unless Developer Options ON
#   - Add Developer Options toggle card at bottom of Settings Tab
#   - Add Security controls: Active Only When Locked, Anti-Theft Grace Period (0-60s), Motion Sensitivity (Low/Med/High), Motion Delay (0-30s)
#   - Polish awkward Hindi labels across MainActivity.java & VoiceAnnouncer.java
ma_p = pathlib.Path("app/src/main/java/com/chargealarm/app/MainActivity.java")
ma_txt = ma_p.read_text(encoding="utf-8")

patch_file("app/src/main/java/com/chargealarm/app/MainActivity.java", [
    (
        "private TextView customAlertModeLabel;",
        "private TextView customAlertModeLabel, motionSensLabel;"
    ),
    (
        '        appSub.setText(tr("ज़ीरो-रैम • Material You v8.5", "Zero-RAM • Material You v8.5"));',
        '        boolean devMode = prefs.getBoolean(Prefs.DEVELOPER_OPTIONS_ENABLED, false);\n'
        '        appSub.setText(devMode\n'
        '                ? tr("ज़ीरो-रैम • Material You v9.0", "Zero-RAM • Material You v9.0")\n'
        '                : tr("स्मार्ट बैटरी सुरक्षा", "Smart Battery Protection"));'
    ),
    (
        '        ramStatusText.setBackground(rbg);\n'
        '        autoCard.addView(ramStatusText);',
        '        ramStatusText.setBackground(rbg);\n'
        '        ramStatusText.setVisibility(prefs.getBoolean(Prefs.DEVELOPER_OPTIONS_ENABLED, false) ? View.VISIBLE : View.GONE);\n'
        '        autoCard.addView(ramStatusText);'
    ),
    (
        '        addSwitchRow(safeCard,\n'
        '                tr("फोन का मुख्य लॉक इस्तेमाल करें", "Use Phone Lock (Fingerprint / Face / PIN)"),',
        '        addSwitchRow(safeCard,\n'
        '                tr("केवल फोन लॉक होने पर सक्रिय", "Active Only When Phone Locked"),\n'
        '                tr("अनलॉक रहने पर मोशन और एंटी-थेफ्ट अलार्म नहीं बजेंगे",\n'
        '                   "Motion & Anti-Theft alarms only trigger while device is locked"),\n'
        '                Prefs.GUARD_ONLY_WHEN_LOCKED, null);\n'
        '        addSliderRow(safeCard,\n'
        '                tr("एंटी-थेफ्ट ग्रेस पीरियड", "Anti-Theft Grace Period"),\n'
        '                Prefs.ANTITHEFT_GRACE_SECONDS, 0, 60, 5, "s");\n'
        '        motionSensLabel = new TextView(this);\n'
        '        motionSensLabel.setTextSize(12.5f);\n'
        '        motionSensLabel.setTextColor(accentPrimary);\n'
        '        motionSensLabel.setPadding(0, dp(8), 0, dp(4));\n'
        '        updateMotionSensLabel();\n'
        '        safeCard.addView(motionSensLabel);\n'
        '        MaterialButton motionSensBtn = makePillOutlinedButton(tr("मोशन सेंसिटिविटी चुनें (कम / मध्यम / अधिक)", "Motion Sensitivity (Low / Medium / High)"));\n'
        '        motionSensBtn.setOnClickListener(v -> showMotionSensDialog());\n'
        '        safeCard.addView(motionSensBtn);\n'
        '        addSliderRow(safeCard,\n'
        '                tr("मोशन अलार्म डिले", "Motion Alarm Delay"),\n'
        '                Prefs.MOTION_DELAY_SECONDS, 0, 30, 5, "s");\n'
        '        addSwitchRow(safeCard,\n'
        '                tr("फोन का मुख्य लॉक इस्तेमाल करें", "Use Phone Lock (Fingerprint / Face / PIN)"),'
    ),
    (
        '        addCardHeader(idleCard,\n'
        '                tr("🔋 आइडल डिस्चार्ज रेट (ज़ीरो-रैम)", "🔋 Idle Discharge Rate (Zero-RAM)"),\n'
        '                tr("बिना बैकग्राउंड सर्विस के अनप्लग → प्लग-इन अंतर से बैटरी खपत की सटीक गणना",\n'
        '                   "Calculated strictly from unplug → plug-in timestamps with 0 background RAM"));',
        '        boolean showDevHist = prefs.getBoolean(Prefs.DEVELOPER_OPTIONS_ENABLED, false);\n'
        '        addCardHeader(idleCard,\n'
        '                showDevHist ? tr("🔋 आइडल डिस्चार्ज रेट (ज़ीरो-रैम)", "🔋 Idle Discharge Rate (Zero-RAM)")\n'
        '                        : tr("🔋 आइडल डिस्चार्ज रेट", "🔋 Idle Discharge Rate"),\n'
        '                showDevHist ? tr("बिना बैकग्राउंड सर्विस के अनप्लग → प्लग-इन अंतर से गणना",\n'
        '                        "Calculated strictly from unplug → plug-in timestamps with 0 background RAM")\n'
        '                        : tr("अनप्लग रहने के दौरान बैटरी खपत की औसत दर",\n'
        '                        "Average battery drain rate while unplugged"));'
    ),
    (
        '    private void updateCustomAlertModeLabel() {',
        '    private void updateMotionSensLabel() {\n'
        '        if (motionSensLabel == null) return;\n'
        '        int s = prefs.getInt(Prefs.MOTION_SENSITIVITY, 1);\n'
        '        String txt = s == 0\n'
        '                ? tr("कम (केवल फोन उठाने पर)", "Low (Only when lifted)")\n'
        '                : (s == 2 ? tr("अधिक (संवेदनशील)", "High (Sensitive)")\n'
        '                : tr("मध्यम (संतुलित)", "Medium (Balanced)"));\n'
        '        motionSensLabel.setText(tr("मोशन सेंसिटिविटी: ", "Motion Sensitivity: ") + txt);\n'
        '    }\n\n'
        '    private void showMotionSensDialog() {\n'
        '        String[] opts = new String[]{\n'
        '                tr("कम (केवल फोन उठाने पर — वाइब्रेशन इग्नोर)", "Low (Only when lifted — ignores vibration)"),\n'
        '                tr("मध्यम (संतुलित — अनुशंसित)", "Medium (Balanced — Recommended)"),\n'
        '                tr("अधिक (हल्की हलचल पर भी)", "High (Triggers on lighter movement)")\n'
        '        };\n'
        '        int cur = prefs.getInt(Prefs.MOTION_SENSITIVITY, 1);\n'
        '        new AlertDialog.Builder(this)\n'
        '                .setTitle(tr("मोशन सेंसर सेंसिटिविटी", "Motion Sensor Sensitivity"))\n'
        '                .setSingleChoiceItems(opts, cur, (d, which) -> {\n'
        '                    prefs.edit().putInt(Prefs.MOTION_SENSITIVITY, which).apply();\n'
        '                    updateMotionSensLabel();\n'
        '                    d.dismiss();\n'
        '                })\n'
        '                .setNegativeButton(tr("रद्द करें", "Cancel"), null)\n'
        '                .show();\n'
        '    }\n\n'
        '    private void updateCustomAlertModeLabel() {'
    )
])

# Add Developer Options card at end of buildSettingsTab() + hide 0 RAM / Zero-RAM Idle in refreshStats() + polish Hindi labels
ma_txt = ma_p.read_text(encoding="utf-8")

# Add Developer Options card right before return sv; in buildSettingsTab()
notif_btn_anchor = "openNotificationSettings());"
pos_nb = ma_txt.find(notif_btn_anchor)
assert pos_nb != -1, "openNotificationSettings anchor not found"
ret_sv_pos = ma_txt.find("return sv;", pos_nb)
assert ret_sv_pos != -1, "return sv after buildSettingsTab not found"
dev_card_code = """        LinearLayout devCard = addCard(col, dp(18), dp(16), dp(14));
        addCardHeader(devCard,
                tr("डेवलपर ऑप्शन", "Developer Options"),
                tr("तकनीकी बैज, RAM स्टेटस और वर्जन जानकारी दिखाएं",
                   "Show technical badges, RAM status & version details"));
        addSwitchRow(devCard,
                tr("डेवलपर ऑप्शन चालू करें", "Enable Developer Options"),
                tr("डिफ़ॉल्ट रूप से छिपा रहता है ताकि इंटरफ़ेस साफ दिखे",
                   "Hidden by default for a clean user interface"),
                Prefs.DEVELOPER_OPTIONS_ENABLED, this::recreate);

        """
ma_txt = ma_txt[:ret_sv_pos] + dev_card_code + ma_txt[ret_sv_pos:]

# Hide "Zero-RAM Idle" on Home Gauge & "0 RAM" on top statusPill when Developer Options is OFF
ma_txt = re.sub(
    r'tr\("[^"]*",\s*"Zero-RAM Idle"\)',
    '(prefs.getBoolean(Prefs.DEVELOPER_OPTIONS_ENABLED, false) ? tr("ज़ीरो-रैम आइडल", "Zero-RAM Idle") : tr("चार्जर नहीं लगा", "Not Charging"))',
    ma_txt
)
ma_txt = re.sub(
    r'statusPill\.setText\(active\s*\?\s*"⚡ ACTIVE"\s*:\s*"0 RAM"\);',
    'boolean devModePill = prefs.getBoolean(Prefs.DEVELOPER_OPTIONS_ENABLED, false);\n'
    '        statusPill.setText(devModePill\n'
    '                ? (active ? "⚡ ACTIVE" : "0 RAM")\n'
    '                : (active ? tr("चार्जिंग", "Charging") : tr("स्टैंडबाय", "Standby")));',
    ma_txt
)
ma_txt = re.sub(
    r'tr\("[^"]*",\s*"Zero-RAM & Auto Controls"\)',
    '(prefs.getBoolean(Prefs.DEVELOPER_OPTIONS_ENABLED, false) ? tr("ज़ीरो-रैम और ऑटो कंट्रोल", "Zero-RAM & Auto Controls") : tr("ऑटो चार्जिंग कंट्रोल", "Auto Charging Controls"))',
    ma_txt
)

# Professional Hindi polish across MainActivity.java & VoiceAnnouncer.java
hindi_polish = [
    ("सम्मानजनक वॉइस अनाउंसमेंट", "वॉइस अनाउंसमेंट"),
    ("सम्मानजनक वॉयस अनाउंसमेंट", "वॉइस अनाउंसमेंट"),
    ("आदरपूर्ण हिंदी अलर्ट", "विनम्र वॉइस अलर्ट"),
    ("सम्मानजनक हिंदी अलर्ट", "विनम्र वॉइस अलर्ट"),
    ("आदरपूर्ण वॉइस अलर्ट", "विनम्र वॉइस अलर्ट"),
    ("आदरपूर्ण वॉयस अलर्ट", "विनम्र वॉइस अलर्ट"),
    ("आदरपूर्ण", "विनम्र"),
    ("सम्मानजनक", "विनम्र"),
]
for old_h, new_h in hindi_polish:
    ma_txt = ma_txt.replace(old_h, new_h)
ma_p.write_text(ma_txt, encoding="utf-8")

va_p = pathlib.Path("app/src/main/java/com/chargealarm/app/VoiceAnnouncer.java")
va_txt = va_p.read_text(encoding="utf-8")
for old_h, new_h in hindi_polish:
    va_txt = va_txt.replace(old_h, new_h)
va_p.write_text(va_txt, encoding="utf-8")

print("All v9.0 updates applied cleanly!")
EOF_PATCH
