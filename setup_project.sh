#!/usr/bin/env bash
set -euo pipefail

# 1. Create DeviceCompat.java (Hardware & RAM auto-adaptation for 2GB RAM, Android Go, old & new Android)
cat > app/src/main/java/com/chargealarm/app/DeviceCompat.java << 'EOF_DEV'
package com.chargealarm.app;

import android.app.ActivityManager;
import android.content.Context;
import android.os.Build;

public final class DeviceCompat {

    private static Boolean cachedLowSpec = null;

    private DeviceCompat() {}

    public static boolean isLowSpecDevice(Context ctx) {
        if (cachedLowSpec != null) return cachedLowSpec;
        boolean low = false;
        try {
            ActivityManager am = (ActivityManager) ctx.getApplicationContext()
                    .getSystemService(Context.ACTIVITY_SERVICE);
            if (am != null) {
                if (am.isLowRamDevice()) low = true;
                ActivityManager.MemoryInfo mi = new ActivityManager.MemoryInfo();
                am.getMemoryInfo(mi);
                if (mi.totalMem > 0 && mi.totalMem <= 2684354560L) {
                    low = true;
                }
            }
            if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) {
                low = true;
            }
        } catch (Exception ignored) {}
        cachedLowSpec = low;
        return low;
    }

    public static int tabAnimDurationMs(Context ctx) {
        return isLowSpecDevice(ctx) ? 0 : 180;
    }

    public static long statsRefreshIntervalMs(Context ctx) {
        return isLowSpecDevice(ctx) ? 4000L : 2000L;
    }

    public static int maxSelfieBitmapDim(Context ctx, int normalDim) {
        return isLowSpecDevice(ctx) ? Math.min(normalDim, 420) : normalDim;
    }
}
EOF_DEV

# 2. Create VoiceGuideManager.java (Interactive Guided Tutorial Mode in Hindi & English)
cat > app/src/main/java/com/chargealarm/app/VoiceGuideManager.java << 'EOF_GUIDE'
package com.chargealarm.app;

import android.content.Context;
import android.os.Bundle;
import android.speech.tts.TextToSpeech;

public final class VoiceGuideManager {

    private static TextToSpeech guideTts;

    private VoiceGuideManager() {}

    public static boolean isEnabled(Context ctx) {
        return Prefs.get(ctx).getBoolean(Prefs.GUIDED_MODE_ENABLED, false);
    }

    public static void speak(Context ctx, String textHi, String textEn) {
        if (ctx == null || !isEnabled(ctx)) return;
        speakNow(ctx, Prefs.isHindi(ctx) ? textHi : textEn);
    }

    public static void speakFullTutorial(Context ctx) {
        if (ctx == null) return;
        String hi = "नमस्ते! चार्ज अलार्म गाइड में आपका स्वागत है। "
                + "यह ऐप ज़ीरो-रैम नियम पर चलता है, यानी बिना चार्जर के बैकग्राउंड में कोई सर्विस नहीं चलती। "
                + "मॉनिटर टैब पर आपको बैटरी प्रतिशत, तापमान, वोल्टेज, टारगेट व फुल चार्ज का समय और एक्टिव स्टेटस डैशबोर्ड दिखता है। "
                + "अलार्म टैब में आप टारगेट अलार्म, 100 प्रतिशत फुल चार्ज, कस्टम प्रतिशत अलर्ट और साउंड या वॉइस प्रकार चुन सकते हैं। "
                + "सुरक्षा टैब में मोशन सेंसर सेंसिटिविटी, एंटी-थेफ्ट ग्रेस पीरियड, लॉक-ओनली गार्ड, फोन के फिंगरप्रिंट लॉक से अनलॉक और इंट्रूडर सेल्फी मिलती है, जो सीधे गैलरी में सेव होती है। "
                + "हिस्ट्री टैब में साप्ताहिक चार्ट, 30 दिनों का मासिक विश्लेषण और आइडल डिस्चार्ज रेट दिखता है। "
                + "सेटिंग्स टैब में आप अपना नाम और संबोधन सेव कर सकते हैं, ताकि हर अलर्ट आपके नाम से बोले।";
        String en = "Welcome to the ChargeAlarm Voice Guide. "
                + "This app follows a strict Zero-RAM rule, meaning no background service runs while unplugged. "
                + "The Monitor tab shows live battery stats, dual ETA, and the Active Status Dashboard. "
                + "The Alarms tab lets you configure target, full 100 percent, and custom percentage alerts with sound or voice mode. "
                + "The Safety tab includes Motion Sensitivity, Anti-Theft Grace Period, Lock-Only Guard, Phone Lock unlock, and Intruder Selfie saved locally to Gallery. "
                + "The History tab shows your weekly chart, 30-day monthly analysis, and idle discharge rate. "
                + "In Settings, you can save your User Profile name and salutation for personalized voice alerts.";
        speakNow(ctx, Prefs.isHindi(ctx) ? hi : en);
    }

    public static void speakTabGuide(Context ctx, int tabId) {
        if (!isEnabled(ctx)) return;
        if (tabId == R.id.nav_monitor) {
            speak(ctx,
                    "मॉनिटर टैब। यहाँ लाइव चार्जिंग स्पीड, टारगेट और 100 प्रतिशत का समय, और एक्टिव स्टेटस डैशबोर्ड दिखता है।",
                    "Monitor tab. View live charging speed, dual ETA, and your Active Status Dashboard.");
        } else if (tabId == R.id.nav_alarms) {
            speak(ctx,
                    "अलार्म टैब। यहाँ आप टारगेट प्रतिशत, 100 प्रतिशत फुल चार्ज, क्वाइट आवर्स और कस्टम प्रतिशत अलर्ट सेट कर सकते हैं।",
                    "Alarms tab. Configure target percent, 100 percent full alarm, quiet hours, and custom level alerts.");
        } else if (tabId == R.id.nav_safety) {
            speak(ctx,
                    "सुरक्षा टैब। यहाँ मोशन सेंसर सेंसिटिविटी, एंटी-थेफ्ट ग्रेस पीरियड, केवल लॉक रहने पर अलार्म, और इंट्रूडर सेल्फी की सेटिंग्स हैं।",
                    "Safety tab. Manage motion sensitivity, anti-theft grace period, lock-only guard, and intruder selfie.");
        } else if (tabId == R.id.nav_history) {
            speak(ctx,
                    "हिस्ट्री टैब। यहाँ साप्ताहिक बैटरी हेल्थ चार्ट, आइडल डिस्चार्ज रेट और 30 दिनों का मासिक विश्लेषण दिखता है।",
                    "History tab. View your weekly battery health chart, idle discharge rate, and 30-day monthly analysis.");
        } else if (tabId == R.id.nav_settings) {
            speak(ctx,
                    "सेटिंग्स टैब। यहाँ आप अपना नाम, संबोधन, गाइड मोड, थीम, और वॉइस सेटिंग्स बदल सकते हैं।",
                    "Settings tab. Customize your User Profile, Guided Mode, theme, and voice settings.");
        }
    }

    public static synchronized void speakNow(Context ctx, String text) {
        if (ctx == null || text == null || text.trim().isEmpty()) return;
        final Context appCtx = ctx.getApplicationContext();
        stop();
        try {
            guideTts = new TextToSpeech(appCtx, status -> {
                if (status == TextToSpeech.SUCCESS && guideTts != null) {
                    VoiceAnnouncer.applySettings(appCtx, guideTts);
                    Bundle params = new Bundle();
                    params.putFloat(TextToSpeech.Engine.KEY_PARAM_VOLUME, 1.0f);
                    guideTts.speak(text, TextToSpeech.QUEUE_FLUSH, params, "charge_alarm_guide");
                }
            });
        } catch (Exception ignored) {}
    }

    public static synchronized void stop() {
        try {
            if (guideTts != null) {
                guideTts.stop();
                guideTts.shutdown();
                guideTts = null;
            }
        } catch (Exception ignored) {
            guideTts = null;
        }
    }
}
EOF_GUIDE

# 3. Patch existing files for v10.0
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

patch_file("app/build.gradle", [
    ("versionCode 14", "versionCode 15"),
    ("versionName '9.0'", "versionName '10.0'")
])

patch_file("app/src/main/java/com/chargealarm/app/Prefs.java", [
    (
        'public static final String DEVELOPER_OPTIONS_ENABLED = "developer_options_enabled";',
        'public static final String DEVELOPER_OPTIONS_ENABLED = "developer_options_enabled";\n'
        '    public static final String USER_NAME = "user_name";\n'
        '    public static final String USER_SALUTATION_MODE = "user_salutation_mode";\n'
        '    public static final String GUIDED_MODE_ENABLED = "guided_mode_enabled";'
    ),
    (
        'if (!p.contains(DEVELOPER_OPTIONS_ENABLED)) e.putBoolean(DEVELOPER_OPTIONS_ENABLED, false);',
        'if (!p.contains(DEVELOPER_OPTIONS_ENABLED)) e.putBoolean(DEVELOPER_OPTIONS_ENABLED, false);\n'
        '        if (!p.contains(USER_NAME)) e.putString(USER_NAME, "");\n'
        '        if (!p.contains(USER_SALUTATION_MODE)) e.putInt(USER_SALUTATION_MODE, 0);\n'
        '        if (!p.contains(GUIDED_MODE_ENABLED)) e.putBoolean(GUIDED_MODE_ENABLED, false);'
    ),
    (
        'public static boolean isHindi(Context c) {',
        'public static String formatUserGreeting(Context c) {\n'
        '        try {\n'
        '            SharedPreferences p = get(c);\n'
        '            String raw = p.getString(USER_NAME, "");\n'
        '            String name = raw == null ? "" : raw.trim();\n'
        '            int mode = p.getInt(USER_SALUTATION_MODE, 0);\n'
        '            boolean hi = isHindi(c);\n'
        '            if (name.isEmpty()) {\n'
        '                if (mode == 1) return hi ? "सर" : "Sir";\n'
        '                if (mode == 2) return hi ? "मैडम" : "Ma\'am";\n'
        '                return "";\n'
        '            }\n'
        '            if (mode == 1) return hi ? (name + " सर") : ("Sir " + name);\n'
        '            if (mode == 2) return hi ? (name + " मैडम") : ("Ma\'am " + name);\n'
        '            if (mode == 3) return name;\n'
        '            return hi ? (name + " जी") : name;\n'
        '        } catch (Exception e) { return ""; }\n'
        '    }\n\n'
        '    public static boolean isHindi(Context c) {'
    )
])

va_p = pathlib.Path("app/src/main/java/com/chargealarm/app/VoiceAnnouncer.java")
patch_file("app/src/main/java/com/chargealarm/app/VoiceAnnouncer.java", [
    (
        'public static String connectedText(Context c, int etaTarget, int targetPct, int etaFull) {',
        'private static String withGreeting(Context c, String msg) {\n'
        '        if (c == null || msg == null) return msg;\n'
        '        String g = Prefs.formatUserGreeting(c);\n'
        '        if (g.isEmpty()) return msg;\n'
        '        return g + ", " + msg;\n'
        '    }\n\n'
        '    public static String connectedText(Context c, int etaTarget, int targetPct, int etaFull) {'
    ),
    (
        'public static String disconnectedText(Context c) {\n        return ',
        'public static String disconnectedText(Context c) {\n        return withGreeting(c, '
    ),
    (
        'public static String cooldownText(Context c) {\n        return ',
        'public static String cooldownText(Context c) {\n        return withGreeting(c, '
    ),
    (
        'public static String repeatReminderText(Context c, int pct) {\n        return ',
        'public static String repeatReminderText(Context c, int pct) {\n        return withGreeting(c, '
    ),
    (
        'public static String lowBatteryText(Context c, int pct) {\n        return ',
        'public static String lowBatteryText(Context c, int pct) {\n        return withGreeting(c, '
    ),
    (
        'public static String standbyDrainText(Context c, int dropPct) {\n        return ',
        'public static String standbyDrainText(Context c, int dropPct) {\n        return withGreeting(c, '
    )
])

va_txt = va_p.read_text(encoding="utf-8")
for m_name in ["disconnectedText", "cooldownText", "repeatReminderText", "lowBatteryText", "standbyDrainText"]:
    va_txt, n = re.subn(
        rf'(public static String {m_name}\([^)]*\)\s*\{{\s*return withGreeting\(c, [^;]+);',
        r'\1);',
        va_txt,
        count=1
    )
    assert n == 1, f"Failed closing withGreeting in {m_name}"

if "public static String alarmSpokenText(Context c, String type, int value)" in va_txt:
    va_txt = va_txt.replace(
        "public static String alarmSpokenText(Context c, String type, int value) {",
        "public static String alarmSpokenText(Context c, String type, int value) {\n"
        "        return withGreeting(c, alarmSpokenBody(c, type, value));\n"
        "    }\n\n"
        "    private static String alarmSpokenBody(Context c, String type, int value) {",
        1
    )
va_p.write_text(va_txt, encoding="utf-8")

ensure_import("app/src/main/java/com/chargealarm/app/BatteryMonitorService.java", "import android.media.AudioAttributes;")
ensure_import("app/src/main/java/com/chargealarm/app/BatteryMonitorService.java", "import android.media.AudioFocusRequest;")
ensure_import("app/src/main/java/com/chargealarm/app/BatteryMonitorService.java", "import android.media.AudioManager;")
ensure_import("app/src/main/java/com/chargealarm/app/BatteryMonitorService.java", "import android.media.MediaPlayer;")
ensure_import("app/src/main/java/com/chargealarm/app/BatteryMonitorService.java", "import android.media.RingtoneManager;")
ensure_import("app/src/main/java/com/chargealarm/app/BatteryMonitorService.java", "import android.net.Uri;")
ensure_import("app/src/main/java/com/chargealarm/app/BatteryMonitorService.java", "import android.os.Bundle;")
ensure_import("app/src/main/java/com/chargealarm/app/BatteryMonitorService.java", "import android.os.VibrationEffect;")
ensure_import("app/src/main/java/com/chargealarm/app/BatteryMonitorService.java", "import android.os.Vibrator;")
ensure_import("app/src/main/java/com/chargealarm/app/BatteryMonitorService.java", "import android.speech.tts.TextToSpeech;")
bms_p = pathlib.Path("app/src/main/java/com/chargealarm/app/BatteryMonitorService.java")
bms_txt = bms_p.read_text(encoding="utf-8")
bms_txt, n_th = re.subn(
    r'(public\s+static\s+final\s+String\s+ACTION_THEFT\s*=\s*"[^"]+";)',
    r'\1\n    public static final String ACTION_STOP_ALARM = "com.chargealarm.app.STOP_ALARM";',
    bms_txt,
    count=1
)
assert n_th == 1, "ACTION_THEFT not found"
bms_p.write_text(bms_txt, encoding="utf-8")

patch_file("app/src/main/java/com/chargealarm/app/BatteryMonitorService.java", [
    (
        'private int motionHitCount = 0;',
        'private int motionHitCount = 0;\n'
        '    private MediaPlayer svcPlayer;\n'
        '    private Vibrator svcVibrator;\n'
        '    private TextToSpeech svcTts;\n'
        '    private PowerManager.WakeLock svcAlarmWakeLock;\n'
        '    private AudioManager svcAudioManager;\n'
        '    private AudioFocusRequest svcFocusRequest;\n'
        '    private final Handler svcAlarmHandler = new Handler(Looper.getMainLooper());'
    ),
    (
        'if (ACTION_STOP.equals(action)) {',
        'if (ACTION_STOP_ALARM.equals(action)) {\n'
        '            stopServiceAlarmPlayback();\n'
        '            if (!BatteryInfo.read(this).charging) {\n'
        '                stopMonitoring();\n'
        '            }\n'
        '            return START_NOT_STICKY;\n'
        '        }\n'
        '        if (ACTION_STOP.equals(action)) {'
    ),
    (
        'cancelGraceCountdown();\n        releaseMotionWakeLock();',
        'cancelGraceCountdown();\n        stopServiceAlarmPlayback();\n        releaseMotionWakeLock();'
    ),
    (
        '        cancelGraceCountdown();\n        releaseMotionWakeLock();\n        saveHistoryOnce();',
        '        cancelGraceCountdown();\n        stopServiceAlarmPlayback();\n        releaseMotionWakeLock();\n        saveHistoryOnce();'
    ),
    (
        '        Intent alarmIntent = new Intent(this, AlarmActivity.class);\n'
        '        alarmIntent.putExtra("percent", value);\n'
        '        alarmIntent.putExtra("type", type);\n'
        '        alarmIntent.putExtra("quiet", quiet);\n'
        '        alarmIntent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK | Intent.FLAG_ACTIVITY_CLEAR_TOP);',
        '        startServiceAlarmPlayback(type, value, quiet);\n'
        '        Intent alarmIntent = new Intent(this, AlarmActivity.class);\n'
        '        alarmIntent.putExtra("percent", value);\n'
        '        alarmIntent.putExtra("type", type);\n'
        '        alarmIntent.putExtra("quiet", quiet);\n'
        '        alarmIntent.putExtra("handled_by_service", true);\n'
        '        alarmIntent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK | Intent.FLAG_ACTIVITY_CLEAR_TOP);'
    ),
    (
        '    private String titleFor(Context c, String type, int value) {',
        '    private void startServiceAlarmPlayback(String type, int value, boolean quiet) {\n'
        '        stopServiceAlarmPlayback();\n'
        '        if (quiet) return;\n'
        '        try {\n'
        '            PowerManager pm = (PowerManager) getSystemService(Context.POWER_SERVICE);\n'
        '            if (pm != null) {\n'
        '                svcAlarmWakeLock = pm.newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, "ChargeAlarm:SvcAlarmWL");\n'
        '                svcAlarmWakeLock.setReferenceCounted(false);\n'
        '                svcAlarmWakeLock.acquire(130_000L);\n'
        '            }\n'
        '        } catch (Exception ignored) {}\n'
        '        try {\n'
        '            svcAudioManager = (AudioManager) getSystemService(Context.AUDIO_SERVICE);\n'
        '            if (svcAudioManager != null && Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {\n'
        '                AudioAttributes aa = new AudioAttributes.Builder()\n'
        '                        .setUsage(AudioAttributes.USAGE_ALARM)\n'
        '                        .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)\n'
        '                        .build();\n'
        '                svcFocusRequest = new AudioFocusRequest.Builder(AudioManager.AUDIOFOCUS_GAIN_TRANSIENT)\n'
        '                        .setAudioAttributes(aa).build();\n'
        '                svcAudioManager.requestAudioFocus(svcFocusRequest);\n'
        '            }\n'
        '        } catch (Exception ignored) {}\n'
        '        try {\n'
        '            String customUri = prefs.getString(Prefs.ALARM_RINGTONE_URI, "");\n'
        '            Uri uri = !customUri.isEmpty() ? Uri.parse(customUri) : RingtoneManager.getDefaultUri(RingtoneManager.TYPE_ALARM);\n'
        '            if (uri == null) uri = RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION);\n'
        '            if (uri != null) {\n'
        '                svcPlayer = new MediaPlayer();\n'
        '                svcPlayer.setDataSource(this, uri);\n'
        '                svcPlayer.setAudioAttributes(new AudioAttributes.Builder()\n'
        '                        .setUsage(AudioAttributes.USAGE_ALARM)\n'
        '                        .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)\n'
        '                        .build());\n'
        '                svcPlayer.setLooping(true);\n'
        '                svcPlayer.prepare();\n'
        '                boolean rising = prefs.getBoolean(Prefs.RISING_VOLUME, true);\n'
        '                if (rising) {\n'
        '                    svcPlayer.setVolume(0.25f, 0.25f);\n'
        '                    svcAlarmHandler.postDelayed(() -> { try { if (svcPlayer != null) svcPlayer.setVolume(0.6f, 0.6f); } catch (Exception ignored) {} }, 2500L);\n'
        '                    svcAlarmHandler.postDelayed(() -> { try { if (svcPlayer != null) svcPlayer.setVolume(1.0f, 1.0f); } catch (Exception ignored) {} }, 5500L);\n'
        '                } else {\n'
        '                    svcPlayer.setVolume(1.0f, 1.0f);\n'
        '                }\n'
        '                svcPlayer.start();\n'
        '            }\n'
        '        } catch (Exception ignored) {}\n'
        '        try {\n'
        '            if (prefs.getBoolean(Prefs.VIBRATE_ENABLED, true)) {\n'
        '                svcVibrator = (Vibrator) getSystemService(Context.VIBRATOR_SERVICE);\n'
        '                long[] pat = Prefs.getVibrationPattern(this);\n'
        '                if (svcVibrator != null && svcVibrator.hasVibrator()) {\n'
        '                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {\n'
        '                        svcVibrator.vibrate(VibrationEffect.createWaveform(pat, 0));\n'
        '                    } else {\n'
        '                        svcVibrator.vibrate(pat, 0);\n'
        '                    }\n'
        '                }\n'
        '            }\n'
        '        } catch (Exception ignored) {}\n'
        '        try {\n'
        '            boolean skipVoice = "milestone".equals(type) && prefs.getInt(Prefs.CUSTOM_ALERT_MODE, 0) == 1;\n'
        '            if (!skipVoice && prefs.getBoolean(Prefs.VOICE_ANNOUNCE_ENABLED, true)) {\n'
        '                final boolean isSecurity = "theft".equals(type) || "motion".equals(type);\n'
        '                svcTts = new TextToSpeech(getApplicationContext(), status -> {\n'
        '                    if (status == TextToSpeech.SUCCESS && svcTts != null) {\n'
        '                        VoiceAnnouncer.applySettings(this, svcTts);\n'
        '                        try {\n'
        '                            svcTts.setAudioAttributes(new AudioAttributes.Builder()\n'
        '                                    .setUsage(AudioAttributes.USAGE_ALARM)\n'
        '                                    .setContentType(AudioAttributes.CONTENT_TYPE_SPEECH)\n'
        '                                    .build());\n'
        '                        } catch (Exception ignored) {}\n'
        '                        final String msg = VoiceAnnouncer.alarmSpokenText(this, type, value);\n'
        '                        final Bundle params = new Bundle();\n'
        '                        params.putInt(TextToSpeech.Engine.KEY_PARAM_STREAM, AudioManager.STREAM_ALARM);\n'
        '                        params.putFloat(TextToSpeech.Engine.KEY_PARAM_VOLUME, 1.0f);\n'
        '                        svcTts.speak(msg, TextToSpeech.QUEUE_FLUSH, params, "svc_alarm_tts");\n'
        '                        if (isSecurity) {\n'
        '                            Runnable rep = new Runnable() {\n'
        '                                @Override public void run() {\n'
        '                                    if (svcTts != null) {\n'
        '                                        svcTts.speak(msg, TextToSpeech.QUEUE_FLUSH, params, "svc_alarm_tts_rep");\n'
        '                                        svcAlarmHandler.postDelayed(this, 7000L);\n'
        '                                    }\n'
        '                                }\n'
        '                            };\n'
        '                            svcAlarmHandler.postDelayed(rep, 7000L);\n'
        '                        }\n'
        '                    }\n'
        '                });\n'
        '            }\n'
        '        } catch (Exception ignored) {}\n'
        '        int autoStopSec = Math.max(15, prefs.getInt(Prefs.AUTO_STOP_SECONDS, 120));\n'
        '        svcAlarmHandler.postDelayed(this::stopServiceAlarmPlayback, autoStopSec * 1000L);\n'
        '    }\n\n'
        '    private void stopServiceAlarmPlayback() {\n'
        '        svcAlarmHandler.removeCallbacksAndMessages(null);\n'
        '        try { if (svcPlayer != null) { if (svcPlayer.isPlaying()) svcPlayer.stop(); svcPlayer.release(); svcPlayer = null; } } catch (Exception ignored) { svcPlayer = null; }\n'
        '        try { if (svcVibrator != null) { svcVibrator.cancel(); svcVibrator = null; } } catch (Exception ignored) { svcVibrator = null; }\n'
        '        try { if (svcTts != null) { svcTts.stop(); svcTts.shutdown(); svcTts = null; } } catch (Exception ignored) { svcTts = null; }\n'
        '        try { if (svcAudioManager != null && svcFocusRequest != null && Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) { svcAudioManager.abandonAudioFocusRequest(svcFocusRequest); } } catch (Exception ignored) {}\n'
        '        try { if (svcAlarmWakeLock != null && svcAlarmWakeLock.isHeld()) svcAlarmWakeLock.release(); } catch (Exception ignored) {}\n'
        '    }\n\n'
        '    private String titleFor(Context c, String type, int value) {'
    )
])

patch_file("app/src/main/java/com/chargealarm/app/AlarmActivity.java", [
    (
        'startVoiceAnnouncement();',
        'boolean handledBySvc = getIntent() != null && getIntent().getBooleanExtra("handled_by_service", false);\n'
        '        if (!handledBySvc) startVoiceAnnouncement();'
    ),
    (
        'startAlarmMedia();',
        'if (!handledBySvc) startAlarmMedia();'
    ),
    (
        'private void stopAll() {\n'
        '        try { if (alarmWakeLock != null && alarmWakeLock.isHeld()) alarmWakeLock.release(); } catch (Exception ignored) {}',
        'private void stopAll() {\n'
        '        try {\n'
        '            Intent stopSvc = new Intent(this, BatteryMonitorService.class);\n'
        '            stopSvc.setAction(BatteryMonitorService.ACTION_STOP_ALARM);\n'
        '            startService(stopSvc);\n'
        '        } catch (Exception ignored) {}\n'
        '        try { if (alarmWakeLock != null && alarmWakeLock.isHeld()) alarmWakeLock.release(); } catch (Exception ignored) {}'
    )
])

ma_p = pathlib.Path("app/src/main/java/com/chargealarm/app/MainActivity.java")
patch_file("app/src/main/java/com/chargealarm/app/MainActivity.java", [
    (
        "private TextView customAlertModeLabel, motionSensLabel;",
        "private TextView customAlertModeLabel, motionSensLabel;\n"
        "    private TextView activeDashSafety, activeDashAlarms, activeDashVoice;\n"
        "    private TextView profileSummaryLabel;"
    ),
    (
        "            next.setAlpha(0f);\n            next.animate().alpha(1f).setDuration(180).start();",
        "            int animMs = DeviceCompat.tabAnimDurationMs(this);\n"
        "            if (animMs > 0) {\n"
        "                next.setAlpha(0f);\n"
        "                next.animate().alpha(1f).setDuration(animMs).start();\n"
        "            } else {\n"
        "                next.setAlpha(1f);\n"
        "            }\n"
        "            VoiceGuideManager.speakTabGuide(this, id);"
    ),
    (
        "        LinearLayout etaRow = new LinearLayout(this);",
        "        LinearLayout dashCard = addCard(col, dp(14), dp(10), dp(8));\n"
        "        TextView dashTitle = new TextView(this);\n"
        "        dashTitle.setText(tr(\"एक्टिव स्टेटस डैशबोर्ड\", \"Active Status Dashboard\"));\n"
        "        dashTitle.setTextSize(13f);\n"
        "        dashTitle.setTypeface(Typeface.DEFAULT_BOLD);\n"
        "        dashTitle.setTextColor(accentPrimary);\n"
        "        dashCard.addView(dashTitle);\n"
        "        activeDashSafety = new TextView(this);\n"
        "        activeDashSafety.setTextSize(11.5f); activeDashSafety.setTextColor(textPrimary);\n"
        "        activeDashSafety.setPadding(0, dp(4), 0, dp(1));\n"
        "        dashCard.addView(activeDashSafety);\n"
        "        activeDashAlarms = new TextView(this);\n"
        "        activeDashAlarms.setTextSize(11.5f); activeDashAlarms.setTextColor(textPrimary);\n"
        "        activeDashAlarms.setPadding(0, dp(1), 0, dp(1));\n"
        "        dashCard.addView(activeDashAlarms);\n"
        "        activeDashVoice = new TextView(this);\n"
        "        activeDashVoice.setTextSize(11.5f); activeDashVoice.setTextColor(textSub);\n"
        "        activeDashVoice.setPadding(0, dp(1), 0, 0);\n"
        "        dashCard.addView(activeDashVoice);\n\n"
        "        LinearLayout etaRow = new LinearLayout(this);"
    ),
    (
        "        battOptBtn = makePillOutlinedButton(",
        "        if (Build.VERSION.SDK_INT >= 34) {\n"
        "            MaterialButton fsiBtn = makePillOutlinedButton(tr(\"लॉक स्क्रीन अलार्म अनुमति (Android 14+)\", \"Lock-Screen Alarm Permission (Android 14+)\"));\n"
        "            fsiBtn.setOnClickListener(v -> openFullScreenIntentSettings());\n"
        "            autoCard.addView(fsiBtn);\n"
        "        }\n\n"
        "        battOptBtn = makePillOutlinedButton("
    ),
    (
        "        try { if (voiceQueryTts != null) { voiceQueryTts.stop(); voiceQueryTts.shutdown(); } } catch (Exception ignored) {}",
        "        try { if (voiceQueryTts != null) { voiceQueryTts.stop(); voiceQueryTts.shutdown(); } } catch (Exception ignored) {}\n"
        "        VoiceGuideManager.stop();"
    ),
    (
        "handler.postDelayed(this, 2000);",
        "handler.postDelayed(this, DeviceCompat.statsRefreshIntervalMs(MainActivity.this));"
    ),
    (
        "Material You v9.0",
        "Material You v10.0"
    )
])

ma_txt = ma_p.read_text(encoding="utf-8")
settings_anchor = "        // 1. Material You Appearance & Language Card"
assert settings_anchor in ma_txt, "buildSettingsTab anchor not found"
profile_and_guide_cards = """        // 0. User Profile & Personalized Greeting Card
        LinearLayout profileCard = addCard(col, dp(18), dp(16), dp(14));
        addCardHeader(profileCard,
                tr("यूज़र प्रोफ़ाइल (नाम व संबोधन)", "User Profile (Name & Salutation)"),
                tr("ऐप अलार्म और अनाउंसमेंट में आपका नाम लेकर पुकारेगा",
                   "App will address you by name during voice alerts"));
        profileSummaryLabel = new TextView(this);
        profileSummaryLabel.setTextSize(13f);
        profileSummaryLabel.setTextColor(accentPrimary);
        profileSummaryLabel.setPadding(0, dp(2), 0, dp(8));
        updateProfileSummaryLabel();
        profileCard.addView(profileSummaryLabel);

        LinearLayout profBtns = new LinearLayout(this);
        profBtns.setOrientation(LinearLayout.HORIZONTAL);
        MaterialButton editNameBtn = makePillOutlinedButton(tr("नाम दर्ज करें / बदलें", "Set / Edit Name"));
        editNameBtn.setOnClickListener(v -> showUserNameDialog());
        LinearLayout.LayoutParams pnLp = new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f);
        pnLp.rightMargin = dp(6);
        profBtns.addView(editNameBtn, pnLp);

        MaterialButton salBtn = makePillOutlinedButton(tr("संबोधन चुनें", "Salutation"));
        salBtn.setOnClickListener(v -> showSalutationDialog());
        LinearLayout.LayoutParams psLp = new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f);
        psLp.leftMargin = dp(6);
        profBtns.addView(salBtn, psLp);
        profileCard.addView(profBtns);

        // 0b. Interactive Guided Tutorial Mode Card
        LinearLayout guideCard = addCard(col, dp(18), dp(16), dp(14));
        addCardHeader(guideCard,
                tr("गाइड मोड (वॉइस ट्यूटोरियल)", "Guided Tutorial Mode (Voice Guide)"),
                tr("चालू करने पर ऐप हर फीचर और नए अपडेट को बोलकर समझाएगा",
                   "Speaks clear explanations for every feature and new update"));
        addSwitchRow(guideCard,
                tr("गाइड मोड चालू करें", "Enable Voice Guide Mode"),
                tr("टैब बदलने पर बोलकर जानकारी देगा (केवल ऐप खुले रहने पर)",
                   "Announces tab & feature guides while app is open"),
                Prefs.GUIDED_MODE_ENABLED, () -> {
                    if (VoiceGuideManager.isEnabled(this)) {
                        VoiceGuideManager.speakFullTutorial(this);
                    } else {
                        VoiceGuideManager.stop();
                    }
                    refreshStats();
                });
        MaterialButton playGuideBtn = makePillOutlinedButton(tr("🔊 पूरा ऐप ट्यूटोरियल सुनें", "🔊 Play Full App Guide"));
        playGuideBtn.setOnClickListener(v -> VoiceGuideManager.speakFullTutorial(this));
        guideCard.addView(playGuideBtn);

"""
ma_txt = ma_txt.replace(settings_anchor, profile_and_guide_cards + settings_anchor, 1)

refresh_anchor = "        gaugeView.update(b.percent, target, b.charging, sub);"
assert refresh_anchor in ma_txt, "refreshStats gaugeView anchor not found"
ma_txt = ma_txt.replace(
    refresh_anchor,
    refresh_anchor + "\n        updateActiveDashboard();",
    1
)

helper_anchor = "    private void updateMotionSensLabel() {"
assert helper_anchor in ma_txt, "helper_anchor not found"
new_helpers = """    private void openFullScreenIntentSettings() {
        try {
            if (Build.VERSION.SDK_INT >= 34) {
                Intent i = new Intent(Settings.ACTION_MANAGE_APP_USE_FULL_SCREEN_INTENT);
                i.setData(Uri.parse("package:" + getPackageName()));
                startActivity(i);
                return;
            }
        } catch (Exception ignored) {}
        openNotificationSettings();
    }

    private void updateProfileSummaryLabel() {
        if (profileSummaryLabel == null) return;
        String g = Prefs.formatUserGreeting(this);
        String ex = g.isEmpty()
                ? tr("संबोधन सेट नहीं है (उदाहरण: लोकेश जी)", "No name set (Example: Lokesh)")
                : tr("उदाहरण: \\"" + g + ", चार्जर हटा दिया गया है!\\"", "Preview: \\"" + g + ", charger disconnected!\\"");
        profileSummaryLabel.setText(ex);
    }

    private void showUserNameDialog() {
        EditText input = new EditText(this);
        input.setHint(tr("अपना नाम लिखें (जैसे: लोकेश)", "Enter your name"));
        input.setText(prefs.getString(Prefs.USER_NAME, ""));
        input.setPadding(dp(18), dp(14), dp(18), dp(14));
        new AlertDialog.Builder(this)
                .setTitle(tr("यूज़र का नाम", "Your Name"))
                .setView(input)
                .setPositiveButton(tr("सेव करें", "Save"), (d, w) -> {
                    prefs.edit().putString(Prefs.USER_NAME, input.getText().toString().trim()).apply();
                    updateProfileSummaryLabel();
                    refreshStats();
                })
                .setNegativeButton(tr("रद्द करें", "Cancel"), null)
                .show();
    }

    private void showSalutationDialog() {
        String raw = prefs.getString(Prefs.USER_NAME, "").trim();
        String n = raw.isEmpty() ? tr("लोकेश", "User") : raw;
        String[] opts = new String[]{
                n + tr(" जी", " (Direct)"),
                tr("सर (" + n + " सर)", "Sir"),
                tr("मैडम (" + n + " मैडम)", "Ma'am"),
                tr("केवल नाम (" + n + ")", "Name Only (" + n + ")")
        };
        int cur = prefs.getInt(Prefs.USER_SALUTATION_MODE, 0);
        new AlertDialog.Builder(this)
                .setTitle(tr("संबोधन चुनें", "Choose Salutation"))
                .setSingleChoiceItems(opts, cur, (d, which) -> {
                    prefs.edit().putInt(Prefs.USER_SALUTATION_MODE, which).apply();
                    updateProfileSummaryLabel();
                    refreshStats();
                    d.dismiss();
                })
                .setNegativeButton(tr("रद्द करें", "Cancel"), null)
                .show();
    }

    private void updateActiveDashboard() {
        if (activeDashSafety == null) return;
        try {
            StringBuilder s = new StringBuilder();
            if (prefs.getBoolean(Prefs.MOTION_ALARM_ENABLED, false)) s.append(tr("मोशन ✓  ", "Motion ✓  "));
            if (prefs.getBoolean(Prefs.ANTITHEFT_ENABLED, false)) s.append(tr("एंटी-थेफ्ट ✓  ", "Anti-Theft ✓  "));
            if (prefs.getBoolean(Prefs.GUARD_ONLY_WHEN_LOCKED, true)) s.append(tr("लॉक-ओनली ✓  ", "Lock-Only ✓  "));
            if (prefs.getBoolean(Prefs.INTRUDER_SELFIE_ENABLED, false)) s.append(tr("सेल्फी ✓", "Selfie ✓"));
            activeDashSafety.setText(tr("सुरक्षा: ", "Safety: ")
                    + (s.length() > 0 ? s.toString().trim() : tr("कोई सुरक्षा चालू नहीं", "None active")));

            StringBuilder a = new StringBuilder();
            if (prefs.getBoolean(Prefs.MONITOR_ENABLED, true)) {
                a.append(tr("टारगेट ", "Target ")).append(Prefs.effectiveTargetPercent(this)).append("% ✓  ");
            }
            if (prefs.getBoolean(Prefs.FULL_CHARGE_ALARM, true)) a.append(tr("फुल 100% ✓  ", "Full 100% ✓  "));
            if (prefs.getBoolean(Prefs.CUSTOM_ALERTS_ENABLED, true)) a.append(tr("कस्टम % ✓  ", "Custom % ✓  "));
            if (prefs.getBoolean(Prefs.TEMP_WARNING_ENABLED, true)) a.append(tr("ओवरहीट ✓", "Overheat ✓"));
            activeDashAlarms.setText(tr("अलार्म: ", "Alarms: ")
                    + (a.length() > 0 ? a.toString().trim() : tr("बंद", "Off")));

            boolean vOn = prefs.getBoolean(Prefs.VOICE_ANNOUNCE_ENABLED, true);
            String g = Prefs.formatUserGreeting(this);
            String vTxt = vOn
                    ? (tr("वॉइस अलर्ट चालू", "Voice On")
                        + (g.isEmpty() ? "" : " (" + g + ")")
                        + (prefs.getBoolean(Prefs.PLUG_VOICE_ENABLED, true) ? tr(" • प्लग अलर्ट ✓", " • Plug ✓") : "")
                        + (VoiceGuideManager.isEnabled(this) ? tr(" • गाइड ✓", " • Guide ✓") : ""))
                    : tr("वॉइस अलर्ट बंद", "Voice Off");
            activeDashVoice.setText(tr("वॉइस: ", "Voice: ") + vTxt);
        } catch (Throwable ignored) {}
    }

"""
ma_txt = ma_txt.replace(helper_anchor, new_helpers + helper_anchor, 1)
ma_p.write_text(ma_txt, encoding="utf-8")

print("All v10.0 updates applied cleanly!")
EOF_PATCH
