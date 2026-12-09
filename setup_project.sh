#!/usr/bin/env bash
set -e

PKG_DIR="com/chargealarm/app"

mkdir -p "app/src/main/java/$PKG_DIR"
mkdir -p "app/src/main/res/values"
mkdir -p "app/src/main/res/drawable"
mkdir -p "app/src/main/res/menu"
mkdir -p "app/src/main/res/mipmap-anydpi"
mkdir -p "app/src/main/res/mipmap-anydpi-v26"

cat > "app/build.gradle" <<'EOF'
plugins {
    id 'com.android.application'
}
android {
    namespace 'com.chargealarm.app'
    compileSdk 35
    defaultConfig {
        applicationId 'com.chargealarm.app'
        minSdk 23
        targetSdk 35
        versionCode 7
        versionName '7.0'
    }
    compileOptions {
        sourceCompatibility JavaVersion.VERSION_17
        targetCompatibility JavaVersion.VERSION_17
    }
}
dependencies {
    implementation platform('org.jetbrains.kotlin:kotlin-bom:1.8.22')
    implementation 'androidx.core:core:1.15.0'
    implementation 'androidx.appcompat:appcompat:1.7.0'
    implementation 'com.google.android.material:material:1.12.0'
}
EOF

cat > "app/src/main/res/values/styles.xml" <<'EOF'
<resources>
    <style name="Theme.ChargeAlarm.Dark" parent="Theme.Material3.Dark.NoActionBar">
        <item name="colorPrimary">#7DD3FC</item>
        <item name="colorOnPrimary">#003547</item>
        <item name="colorPrimaryContainer">#004D66</item>
        <item name="colorOnPrimaryContainer">#C4E7FF</item>
        <item name="colorSecondary">#6EE7B7</item>
        <item name="colorOnSecondary">#003826</item>
        <item name="android:colorBackground">#0B1120</item>
    </style>

    <style name="Theme.ChargeAlarm.Light" parent="Theme.Material3.Light.NoActionBar">
        <item name="colorPrimary">#0284C7</item>
        <item name="colorOnPrimary">#FFFFFF</item>
        <item name="colorPrimaryContainer">#E0F2FE</item>
        <item name="colorOnPrimaryContainer">#075985</item>
        <item name="colorSecondary">#059669</item>
        <item name="colorOnSecondary">#FFFFFF</item>
        <item name="android:colorBackground">#F8FAFC</item>
    </style>

    <style name="AppTheme" parent="Theme.ChargeAlarm.Dark" />
</resources>
EOF

cat > "app/src/main/java/$PKG_DIR/Prefs.java" <<'EOF'
package com.chargealarm.app;

import android.content.Context;
import android.content.SharedPreferences;

import java.util.ArrayList;
import java.util.Calendar;
import java.util.Collections;
import java.util.List;

public class Prefs {
    public static final String NAME = "settings";

    public static final String TARGET_PERCENT = "target_percent";
    public static final String MONITOR_ENABLED = "monitor_enabled";
    public static final String VIBRATE_ENABLED = "vibrate_enabled";
    public static final String VIBRATION_PATTERN = "vibration_pattern";
    public static final String FULL_CHARGE_ALARM = "full_charge_alarm";
    public static final String OVERCHARGE_REMINDER = "overcharge_reminder";
    public static final String REPEAT_REMINDER_ENABLED = "repeat_reminder_enabled";
    public static final String REPEAT_INTERVAL_MIN = "repeat_interval_min";
    public static final String OVERRIDE_SILENT_MODE = "override_silent_mode";
    public static final String COOLDOWN_ALERT_ENABLED = "cooldown_alert_enabled";
    public static final String SLOW_CHARGER_ALERT = "slow_charger_alert";
    public static final String CUSTOM_ALERTS_ENABLED = "custom_alerts_enabled";
    public static final String CUSTOM_ALERTS = "custom_alerts";
    public static final String LOW_BATTERY_ENABLED = "low_battery_enabled";
    public static final String LOW_BATTERY_PERCENT = "low_battery_percent";
    public static final String LOW_BATTERY_ALERTED = "low_battery_alerted";
    public static final String STANDBY_DRAIN_ENABLED = "standby_drain_enabled";
    public static final String LAST_STANDBY_PCT = "last_standby_pct";
    public static final String LAST_STANDBY_TIME = "last_standby_time";
    public static final String AUTO_BG_CLEAN_ENABLED = "auto_bg_clean_enabled";
    public static final String FAST_CHARGE_DETECTOR_ENABLED = "fast_charge_detector_enabled";
    public static final String SCHEDULER_ENABLED = "scheduler_enabled";
    public static final String SCHED_START_HOUR = "sched_start_hour";
    public static final String SCHED_END_HOUR = "sched_end_hour";
    public static final String SCHED_TARGET_PERCENT = "sched_target_percent";
    public static final String TEMP_WARNING_ENABLED = "temp_warning_enabled";
    public static final String TEMP_WARNING_LEVEL = "temp_warning_level";
    public static final String ANTITHEFT_ENABLED = "antitheft_enabled";
    public static final String MOTION_ALARM_ENABLED = "motion_alarm_enabled";
    public static final String SMART_NIGHT_LIMIT = "smart_night_limit";
    public static final String ANTITHEFT_PIN = "antitheft_pin";
    public static final String RISING_VOLUME = "rising_volume";
    public static final String FLASHLIGHT_ENABLED = "flashlight_enabled";
    public static final String AUTO_STOP_SECONDS = "auto_stop_seconds";
    public static final String SNOOZE_MINUTES = "snooze_minutes";
    public static final String QUIET_HOURS_ENABLED = "quiet_hours_enabled";
    public static final String QUIET_START_HOUR = "quiet_start_hour";
    public static final String QUIET_END_HOUR = "quiet_end_hour";
    public static final String VOICE_ANNOUNCE_ENABLED = "voice_announce_enabled";
    public static final String PLUG_VOICE_ENABLED = "plug_voice_enabled";
    public static final String TTS_VOICE_NAME = "tts_voice_name";
    public static final String TTS_SPEED_PCT = "tts_speed_pct";
    public static final String TTS_PITCH_PCT = "tts_pitch_pct";
    public static final String FORCE_SPEAKER_ENABLED = "force_speaker_enabled";
    public static final String ALARM_RINGTONE_URI = "alarm_ringtone_uri";
    public static final String AUTO_OPEN_ON_PLUG = "auto_open_on_plug";
    public static final String AUTO_CLOSE_ON_UNPLUG = "auto_close_on_unplug";
    public static final String APP_LANG = "app_lang";
    public static final String DARK_MODE = "dark_mode";
    public static final String DYNAMIC_COLOR_ENABLED = "dynamic_color_enabled";
    public static final String SERVICE_RUNNING = "service_running";

    public static final String ACTION_CLOSE_APP = "com.chargealarm.app.ACTION_CLOSE_APP";

    public static SharedPreferences get(Context c) {
        return c.getSharedPreferences(NAME, Context.MODE_PRIVATE);
    }

    public static void ensureDefaults(Context c) {
        SharedPreferences p = get(c);
        SharedPreferences.Editor e = p.edit();
        if (!p.contains(TARGET_PERCENT)) e.putInt(TARGET_PERCENT, 80);
        if (!p.contains(MONITOR_ENABLED)) e.putBoolean(MONITOR_ENABLED, true);
        if (!p.contains(VIBRATE_ENABLED)) e.putBoolean(VIBRATE_ENABLED, true);
        if (!p.contains(VIBRATION_PATTERN)) e.putInt(VIBRATION_PATTERN, 0);
        if (!p.contains(FULL_CHARGE_ALARM)) e.putBoolean(FULL_CHARGE_ALARM, true);
        if (!p.contains(OVERCHARGE_REMINDER)) e.putBoolean(OVERCHARGE_REMINDER, true);
        if (!p.contains(REPEAT_REMINDER_ENABLED)) e.putBoolean(REPEAT_REMINDER_ENABLED, true);
        if (!p.contains(REPEAT_INTERVAL_MIN)) e.putInt(REPEAT_INTERVAL_MIN, 3);
        if (!p.contains(OVERRIDE_SILENT_MODE)) e.putBoolean(OVERRIDE_SILENT_MODE, true);
        if (!p.contains(COOLDOWN_ALERT_ENABLED)) e.putBoolean(COOLDOWN_ALERT_ENABLED, true);
        if (!p.contains(SLOW_CHARGER_ALERT)) e.putBoolean(SLOW_CHARGER_ALERT, true);
        if (!p.contains(CUSTOM_ALERTS_ENABLED)) e.putBoolean(CUSTOM_ALERTS_ENABLED, true);
        if (!p.contains(CUSTOM_ALERTS)) e.putString(CUSTOM_ALERTS, "50,90");
        if (!p.contains(LOW_BATTERY_ENABLED)) e.putBoolean(LOW_BATTERY_ENABLED, true);
        if (!p.contains(LOW_BATTERY_PERCENT)) e.putInt(LOW_BATTERY_PERCENT, 15);
        if (!p.contains(STANDBY_DRAIN_ENABLED)) e.putBoolean(STANDBY_DRAIN_ENABLED, true);
        if (!p.contains(AUTO_BG_CLEAN_ENABLED)) e.putBoolean(AUTO_BG_CLEAN_ENABLED, true);
        if (!p.contains(FAST_CHARGE_DETECTOR_ENABLED)) e.putBoolean(FAST_CHARGE_DETECTOR_ENABLED, true);
        if (!p.contains(SCHEDULER_ENABLED)) e.putBoolean(SCHEDULER_ENABLED, false);
        if (!p.contains(SCHED_START_HOUR)) e.putInt(SCHED_START_HOUR, 22);
        if (!p.contains(SCHED_END_HOUR)) e.putInt(SCHED_END_HOUR, 7);
        if (!p.contains(SCHED_TARGET_PERCENT)) e.putInt(SCHED_TARGET_PERCENT, 80);
        if (!p.contains(TEMP_WARNING_ENABLED)) e.putBoolean(TEMP_WARNING_ENABLED, true);
        if (!p.contains(TEMP_WARNING_LEVEL)) e.putInt(TEMP_WARNING_LEVEL, 45);
        if (!p.contains(ANTITHEFT_ENABLED)) e.putBoolean(ANTITHEFT_ENABLED, false);
        if (!p.contains(MOTION_ALARM_ENABLED)) e.putBoolean(MOTION_ALARM_ENABLED, false);
        if (!p.contains(SMART_NIGHT_LIMIT)) e.putBoolean(SMART_NIGHT_LIMIT, false);
        if (!p.contains(ANTITHEFT_PIN)) e.putString(ANTITHEFT_PIN, "1234");
        if (!p.contains(RISING_VOLUME)) e.putBoolean(RISING_VOLUME, true);
        if (!p.contains(FLASHLIGHT_ENABLED)) e.putBoolean(FLASHLIGHT_ENABLED, false);
        if (!p.contains(AUTO_STOP_SECONDS)) e.putInt(AUTO_STOP_SECONDS, 120);
        if (!p.contains(SNOOZE_MINUTES)) e.putInt(SNOOZE_MINUTES, 5);
        if (!p.contains(QUIET_HOURS_ENABLED)) e.putBoolean(QUIET_HOURS_ENABLED, false);
        if (!p.contains(QUIET_START_HOUR)) e.putInt(QUIET_START_HOUR, 23);
        if (!p.contains(QUIET_END_HOUR)) e.putInt(QUIET_END_HOUR, 7);
        if (!p.contains(VOICE_ANNOUNCE_ENABLED)) e.putBoolean(VOICE_ANNOUNCE_ENABLED, true);
        if (!p.contains(PLUG_VOICE_ENABLED)) e.putBoolean(PLUG_VOICE_ENABLED, true);
        if (!p.contains(TTS_VOICE_NAME)) e.putString(TTS_VOICE_NAME, "");
        if (!p.contains(TTS_SPEED_PCT)) e.putInt(TTS_SPEED_PCT, 100);
        if (!p.contains(TTS_PITCH_PCT)) e.putInt(TTS_PITCH_PCT, 100);
        if (!p.contains(FORCE_SPEAKER_ENABLED)) e.putBoolean(FORCE_SPEAKER_ENABLED, true);
        if (!p.contains(ALARM_RINGTONE_URI)) e.putString(ALARM_RINGTONE_URI, "");
        if (!p.contains(AUTO_OPEN_ON_PLUG)) e.putBoolean(AUTO_OPEN_ON_PLUG, true);
        if (!p.contains(AUTO_CLOSE_ON_UNPLUG)) e.putBoolean(AUTO_CLOSE_ON_UNPLUG, true);
        if (!p.contains(APP_LANG)) e.putString(APP_LANG, "hi");
        if (!p.contains(DARK_MODE)) e.putBoolean(DARK_MODE, true);
        if (!p.contains(DYNAMIC_COLOR_ENABLED)) e.putBoolean(DYNAMIC_COLOR_ENABLED, true);
        e.apply();
    }

    public static boolean isHindi(Context c) {
        return "hi".equals(get(c).getString(APP_LANG, "hi"));
    }

    public static boolean isDark(Context c) {
        return get(c).getBoolean(DARK_MODE, true);
    }

    public static boolean isQuietNow(Context c) {
        SharedPreferences p = get(c);
        if (!p.getBoolean(QUIET_HOURS_ENABLED, false)) return false;
        return isHourInRange(p.getInt(QUIET_START_HOUR, 23), p.getInt(QUIET_END_HOUR, 7));
    }

    public static boolean isInScheduleWindow(Context c) {
        SharedPreferences p = get(c);
        if (!p.getBoolean(SCHEDULER_ENABLED, false)) return false;
        return isHourInRange(p.getInt(SCHED_START_HOUR, 22), p.getInt(SCHED_END_HOUR, 7));
    }

    public static int effectiveTargetPercent(Context c) {
        SharedPreferences p = get(c);
        if (isInScheduleWindow(c)) return p.getInt(SCHED_TARGET_PERCENT, 80);
        return p.getInt(TARGET_PERCENT, 80);
    }

    public static boolean isNightNow() {
        return isHourInRange(22, 7);
    }

    private static boolean isHourInRange(int start, int end) {
        int hour = Calendar.getInstance().get(Calendar.HOUR_OF_DAY);
        if (start > end) return hour >= start || hour < end;
        if (start == end) return true;
        return hour >= start && hour < end;
    }

    public static List<Integer> getCustomAlertLevels(Context c) {
        List<Integer> list = new ArrayList<>();
        String raw = get(c).getString(CUSTOM_ALERTS, "");
        if (raw == null || raw.trim().isEmpty()) return list;
        for (String part : raw.split(",")) {
            try {
                int v = Integer.parseInt(part.trim());
                if (v >= 5 && v <= 99 && !list.contains(v)) list.add(v);
            } catch (Exception ignored) {}
        }
        Collections.sort(list);
        return list;
    }

    public static void setCustomAlertLevels(Context c, List<Integer> levels) {
        Collections.sort(levels);
        StringBuilder sb = new StringBuilder();
        for (int i = 0; i < levels.size(); i++) {
            if (i > 0) sb.append(",");
            sb.append(levels.get(i));
        }
        get(c).edit().putString(CUSTOM_ALERTS, sb.toString()).apply();
    }

    public static long[] getVibrationPattern(Context c) {
        int mode = get(c).getInt(VIBRATION_PATTERN, 0);
        switch (mode) {
            case 1: return new long[]{0, 200, 150, 200, 150, 200, 300, 600, 150, 600, 150, 600};
            case 2: return new long[]{0, 300, 600, 300, 600};
            case 3: return new long[]{0, 150, 100, 150, 100, 150, 100};
            default: return new long[]{0, 600, 300, 600, 300, 900};
        }
    }
}
EOF

cat > "app/src/main/java/$PKG_DIR/VoiceAnnouncer.java" <<'EOF'
package com.chargealarm.app;

import android.content.Context;
import android.content.SharedPreferences;
import android.media.AudioAttributes;
import android.os.Handler;
import android.os.Looper;
import android.speech.tts.TextToSpeech;
import android.speech.tts.UtteranceProgressListener;
import android.speech.tts.Voice;

import java.util.Locale;
import java.util.Set;

public class VoiceAnnouncer {

    public static void applySettings(Context ctx, TextToSpeech engine) {
        if (ctx == null || engine == null) return;
        SharedPreferences p = Prefs.get(ctx);
        boolean hi = Prefs.isHindi(ctx);

        Locale loc = hi ? new Locale("hi", "IN") : Locale.US;
        int res = engine.setLanguage(loc);
        if (res == TextToSpeech.LANG_MISSING_DATA || res == TextToSpeech.LANG_NOT_SUPPORTED) {
            engine.setLanguage(Locale.US);
        }

        // Apply saved custom voice if selected
        String savedVoice = p.getString(Prefs.TTS_VOICE_NAME, "");
        if (savedVoice != null && !savedVoice.isEmpty()) {
            try {
                Set<Voice> voices = engine.getVoices();
                if (voices != null) {
                    for (Voice v : voices) {
                        if (savedVoice.equals(v.getName())) {
                            engine.setVoice(v);
                            break;
                        }
                    }
                }
            } catch (Exception ignored) {}
        }

        float speed = Math.max(0.5f, Math.min(2.0f, p.getInt(Prefs.TTS_SPEED_PCT, 100) / 100f));
        float pitch = Math.max(0.5f, Math.min(2.0f, p.getInt(Prefs.TTS_PITCH_PCT, 100) / 100f));
        engine.setSpeechRate(speed);
        engine.setPitch(pitch);

        boolean forceSpeaker = p.getBoolean(Prefs.FORCE_SPEAKER_ENABLED, true);
        engine.setAudioAttributes(new AudioAttributes.Builder()
                .setUsage(forceSpeaker ? AudioAttributes.USAGE_ALARM : AudioAttributes.USAGE_MEDIA)
                .setContentType(AudioAttributes.CONTENT_TYPE_SPEECH)
                .build());
    }

    public static void speakOnce(Context context, String text) {
        if (context == null || text == null || text.isEmpty()) return;
        if (!Prefs.get(context).getBoolean(Prefs.VOICE_ANNOUNCE_ENABLED, true)) return;
        speakForce(context, text);
    }

    public static void speakForce(Context context, String text) {
        if (context == null || text == null || text.isEmpty()) return;
        final Context appCtx = context.getApplicationContext();
        final TextToSpeech[] holder = new TextToSpeech[1];
        final Handler h = new Handler(Looper.getMainLooper());

        holder[0] = new TextToSpeech(appCtx, status -> {
            TextToSpeech engine = holder[0];
            if (status == TextToSpeech.SUCCESS && engine != null) {
                applySettings(appCtx, engine);
                engine.setOnUtteranceProgressListener(new UtteranceProgressListener() {
                    @Override public void onStart(String utteranceId) {}
                    @Override public void onDone(String utteranceId) { safeShutdown(engine); }
                    @Override public void onError(String utteranceId) { safeShutdown(engine); }
                });
                engine.speak(text, TextToSpeech.QUEUE_FLUSH, null, "ca_once_" + System.currentTimeMillis());
                h.postDelayed(() -> safeShutdown(engine), 10000);
            } else {
                safeShutdown(engine);
            }
        });
    }

    private static void safeShutdown(TextToSpeech engine) {
        try {
            if (engine != null) {
                engine.stop();
                engine.shutdown();
            }
        } catch (Exception ignored) {}
    }

    public static String connectedText(Context c, int etaTarget, int targetPct, int etaFull) {
        if (Prefs.isHindi(c)) {
            String base = "नमस्ते, आपका चार्जर जुड़ गया है। अब बैटरी चार्ज हो रही है।";
            if (etaTarget > 0) base += " " + targetPct + " प्रतिशत तक लगभग " + etaTarget + " मिनट लगेंगे।";
            else if (etaFull > 0) base += " फुल चार्ज होने में लगभग " + etaFull + " मिनट लगेंगे।";
            return base;
        }
        String base = "Hello, your charger is connected. Charging has started.";
        if (etaFull > 0) base += " Estimated time to full charge is about " + etaFull + " minutes.";
        return base;
    }

    public static String disconnectedText(Context c) {
        return Prefs.isHindi(c)
                ? "चार्जर हटा दिया गया है, चार्जिंग बंद हो गई है।"
                : "Charger disconnected. Charging has stopped.";
    }

    public static String cooldownText(Context c) {
        return Prefs.isHindi(c)
                ? "अब आपका फोन सामान्य तापमान पर आ गया है, चार्जिंग सुरक्षित रूप से चल रही है।"
                : "Your phone has cooled down to a safe temperature. Charging is continuing safely.";
    }

    public static String repeatReminderText(Context c, int pct) {
        return Prefs.isHindi(c)
                ? ("कृपया ध्यान दें, बैटरी " + pct + " प्रतिशत तक चार्ज हो चुकी है। सुरक्षित रहने के लिए कृपया चार्जर हटा लें।")
                : ("Gentle reminder: battery is at " + pct + " percent. Please unplug your charger.");
    }

    public static String testVoiceSample(Context c) {
        return Prefs.isHindi(c)
                ? "नमस्ते! यह चार्ज अलार्म की चुनी हुई हिंदी आवाज़ है। आपकी बैटरी की सुरक्षा के लिए मैं तैयार हूँ।"
                : "Hello! This is your selected ChargeAlarm voice. Ready to protect your battery.";
    }

    public static String lowBatteryText(Context c, int pct) {
        return Prefs.isHindi(c)
                ? ("कृपया ध्यान दें, बैटरी कम होकर " + pct + " प्रतिशत रह गई है, कृपया फोन को चार्ज पर लगा लें।")
                : ("Attention please, battery has dropped to " + pct + " percent. Please connect your charger.");
    }

    public static String standbyDrainText(Context c, int dropPct) {
        return Prefs.isHindi(c)
                ? ("कृपया ध्यान दें, स्क्रीन बंद होने पर बैटरी अचानक " + dropPct + " प्रतिशत घट गई है। कृपया फोन की जाँच करें या चार्ज पर लगा लें।")
                : ("Attention please, abnormal standby drain of " + dropPct + " percent detected.");
    }

    public static String alarmSpokenText(Context c, String type, int value) {
        if (Prefs.isHindi(c)) {
            switch (type) {
                case "full": return "कृपया ध्यान दें, बैटरी पूरी हो गई है, सुरक्षित रहने के लिए चार्जर हटा लें।";
                case "over": return "कृपया ध्यान दें, बैटरी " + value + " प्रतिशत से ज़्यादा ओवरचार्ज हो रही है, कृपया चार्जर हटा लें।";
                case "temp": return "आपका ध्यान चाहते हैं, बैटरी गर्म हो रही है, कृपया जाँच लें।";
                case "theft": return "सावधान! आपका चार्जर हटा दिया गया है। कृपया तुरंत जाँच करें।";
                case "motion": return "सावधान! किसी ने आपका फोन हिलाया है। कृपया तुरंत जाँच करें।";
                case "night_limit": return "कृपया ध्यान दें, स्मार्ट नाइट चार्जिंग सीमा " + value + " प्रतिशत तक पहुँच गई है। कृपया चार्ज बंद कर दें।";
                case "milestone": return "बैटरी आपके कस्टम स्तर, " + value + " प्रतिशत तक पहुँच गई है।";
                case "low": return lowBatteryText(c, value);
                case "test": return testVoiceSample(c);
                default: return "बैटरी आपके निर्धारित स्तर, " + value + " प्रतिशत तक पहुँच गई है। कृपया चार्ज बंद कर दें।";
            }
        }
        switch (type) {
            case "full": return "Attention please, your battery is full. Please unplug the charger to stay safe.";
            case "temp": return "Attention please, your battery is getting warm. Please check your phone.";
            case "theft": return "Alert! Your charger has been unplugged.";
            case "motion": return "Alert! Someone moved your phone while charging.";
            case "low": return lowBatteryText(c, value);
            default: return "Battery reached your target level of " + value + " percent. Please turn off charging.";
        }
    }
}
EOF

cat > "app/src/main/java/$PKG_DIR/BatteryGaugeView.java" <<'EOF'
package com.chargealarm.app;

import android.animation.ValueAnimator;
import android.content.Context;
import android.graphics.Canvas;
import android.graphics.Paint;
import android.graphics.RectF;
import android.graphics.SweepGradient;
import android.graphics.Typeface;
import android.view.View;
import android.view.animation.DecelerateInterpolator;

public class BatteryGaugeView extends View {

    private float animatedPercent = 0f;
    private int targetPercent = 80;
    private boolean charging = false;
    private boolean darkTheme = true;
    private int primaryAccent = 0xFF0EA5E9;
    private String subtitle = "";

    private final Paint trackPaint = new Paint(Paint.ANTI_ALIAS_FLAG);
    private final Paint glowPaint = new Paint(Paint.ANTI_ALIAS_FLAG);
    private final Paint progressPaint = new Paint(Paint.ANTI_ALIAS_FLAG);
    private final Paint markerPaint = new Paint(Paint.ANTI_ALIAS_FLAG);
    private final Paint percentPaint = new Paint(Paint.ANTI_ALIAS_FLAG);
    private final Paint statusPaint = new Paint(Paint.ANTI_ALIAS_FLAG);
    private final Paint subPaint = new Paint(Paint.ANTI_ALIAS_FLAG);
    private final RectF arcRect = new RectF();
    private ValueAnimator animator;

    public BatteryGaugeView(Context context) {
        super(context);
        float d = getResources().getDisplayMetrics().density;

        trackPaint.setStyle(Paint.Style.STROKE);
        trackPaint.setStrokeWidth(15f * d);
        trackPaint.setStrokeCap(Paint.Cap.ROUND);

        glowPaint.setStyle(Paint.Style.STROKE);
        glowPaint.setStrokeWidth(24f * d);
        glowPaint.setStrokeCap(Paint.Cap.ROUND);

        progressPaint.setStyle(Paint.Style.STROKE);
        progressPaint.setStrokeWidth(15f * d);
        progressPaint.setStrokeCap(Paint.Cap.ROUND);

        markerPaint.setStyle(Paint.Style.FILL);

        percentPaint.setTextAlign(Paint.Align.CENTER);
        percentPaint.setTextSize(42f * d);
        percentPaint.setTypeface(Typeface.create(Typeface.SANS_SERIF, Typeface.BOLD));

        statusPaint.setTextAlign(Paint.Align.CENTER);
        statusPaint.setTextSize(12.5f * d);
        statusPaint.setTypeface(Typeface.create(Typeface.SANS_SERIF, Typeface.BOLD));

        subPaint.setTextAlign(Paint.Align.CENTER);
        subPaint.setTextSize(11.5f * d);

        setThemeColors(true, 0xFF0EA5E9, 0xFFF8FAFC, 0xFF94A3B8, 0xFF1E293B);
    }

    public void setThemeColors(boolean dark, int primary, int onSurface, int onSurfaceVariant, int trackColor) {
        this.darkTheme = dark;
        this.primaryAccent = primary;
        trackPaint.setColor(trackColor);
        markerPaint.setColor(onSurface);
        percentPaint.setColor(onSurface);
        subPaint.setColor(onSurfaceVariant);
        invalidate();
    }

    public void update(int percent, int target, boolean isCharging, String subText) {
        this.targetPercent = target;
        this.charging = isCharging;
        this.subtitle = subText != null ? subText : "";

        if (animator != null) animator.cancel();
        animator = ValueAnimator.ofFloat(animatedPercent, percent);
        animator.setDuration(420);
        animator.setInterpolator(new DecelerateInterpolator());
        animator.addUpdateListener(a -> {
            animatedPercent = (float) a.getAnimatedValue();
            invalidate();
        });
        animator.start();
    }

    @Override
    protected void onMeasure(int widthMeasureSpec, int heightMeasureSpec) {
        float d = getResources().getDisplayMetrics().density;
        int size = (int) (192 * d);
        int w = resolveSize(size, widthMeasureSpec);
        int h = resolveSize(size, heightMeasureSpec);
        int min = Math.min(w, h);
        setMeasuredDimension(min, min);
    }

    @Override
    protected void onDraw(Canvas canvas) {
        super.onDraw(canvas);
        float d = getResources().getDisplayMetrics().density;
        float pad = 18f * d;
        float cx = getWidth() / 2f;
        float cy = getHeight() / 2f;
        arcRect.set(pad, pad, getWidth() - pad, getHeight() - pad);

        int accent = accentColor((int) animatedPercent);
        glowPaint.setColor((accent & 0x00FFFFFF) | (darkTheme ? 0x28000000 : 0x1E000000));
        statusPaint.setColor(accent);

        float startAngle = 135f;
        float maxSweep = 270f;
        float sweep = maxSweep * (Math.max(0f, Math.min(100f, animatedPercent)) / 100f);

        canvas.drawArc(arcRect, startAngle, maxSweep, false, trackPaint);

        if (sweep > 0.5f) {
            progressPaint.setShader(new SweepGradient(cx, cy,
                    new int[]{primaryAccent, accent, 0xFF10B981, primaryAccent}, null));
            canvas.drawArc(arcRect, startAngle, sweep, false, glowPaint);
            canvas.drawArc(arcRect, startAngle, sweep, false, progressPaint);
        }

        float targetAngleDeg = startAngle + maxSweep * (targetPercent / 100f);
        double rad = Math.toRadians(targetAngleDeg);
        float radius = (getWidth() - 2f * pad) / 2f;
        float mx = cx + (float) (radius * Math.cos(rad));
        float my = cy + (float) (radius * Math.sin(rad));
        canvas.drawCircle(mx, my, 5f * d, markerPaint);

        canvas.drawText(Math.round(animatedPercent) + "%", cx, cy + 8f * d, percentPaint);
        canvas.drawText(charging ? "⚡ CHARGING" : "● ON BATTERY", cx, cy - 30f * d, statusPaint);
        canvas.drawText(subtitle, cx, cy + 32f * d, subPaint);
    }

    private int accentColor(int pct) {
        if (pct <= 20) return 0xFFEF4444;
        if (pct < 50) return 0xFFF59E0B;
        if (pct >= 80) return 0xFF10B981;
        return primaryAccent;
    }
}
EOF

cat > "app/src/main/java/$PKG_DIR/BatteryMonitorService.java" <<'EOF'
package com.chargealarm.app;

import android.app.Notification;
import android.app.NotificationChannel;
import android.app.NotificationManager;
import android.app.PendingIntent;
import android.app.Service;
import android.content.BroadcastReceiver;
import android.content.Context;
import android.content.Intent;
import android.content.IntentFilter;
import android.content.SharedPreferences;
import android.hardware.Sensor;
import android.hardware.SensorEvent;
import android.hardware.SensorEventListener;
import android.hardware.SensorManager;
import android.os.Build;
import android.os.IBinder;

import androidx.core.app.NotificationCompat;

import java.util.HashSet;
import java.util.Locale;
import java.util.Set;

public class BatteryMonitorService extends Service implements SensorEventListener {

    public static final String ACTION_START = "ACTION_START";
    public static final String ACTION_STOP = "ACTION_STOP";
    public static final String ACTION_THEFT = "ACTION_THEFT";

    private static final String CH_MONITOR = "charging_monitor";
    private static final String CH_ALARM = "charging_alarm";
    private static final int N_MONITOR = 2001;
    private static final int N_ALARM = 2002;
    private static final int N_SLOW = 2003;
    private static final int N_COOLDOWN = 2004;

    private boolean registered = false;
    private boolean sensorRegistered = false;
    private boolean targetFired, fullFired, overFired, tempFired, slowFired, motionFired, nightFired;
    private boolean sessionSaved = false;
    private long sessionStart;
    private long lastRepeatTime = 0;
    private int sessionStartPct;
    private int peakTempC;
    private String sessionPlug = "AC";
    private final Set<Integer> firedMilestones = new HashSet<>();

    private SharedPreferences prefs;
    private ChargeHistoryStore history;
    private SensorManager sensorManager;

    private final BroadcastReceiver batteryReceiver = new BroadcastReceiver() {
        @Override public void onReceive(Context c, Intent i) { handle(i); }
    };

    @Override
    public void onCreate() {
        super.onCreate();
        Prefs.ensureDefaults(this);
        prefs = Prefs.get(this);
        history = new ChargeHistoryStore(this);
        sensorManager = (SensorManager) getSystemService(Context.SENSOR_SERVICE);
        createChannels();
    }

    @Override
    public int onStartCommand(Intent intent, int flags, int startId) {
        String action = intent != null ? intent.getAction() : ACTION_START;
        if (ACTION_STOP.equals(action)) {
            stopMonitoring();
            return START_NOT_STICKY;
        }
        if (ACTION_THEFT.equals(action)) {
            BatteryInfo b = BatteryInfo.read(this);
            startForeground(N_MONITOR, monitorNotification(b));
            fireAlarm(b.percent, "theft");
            return START_NOT_STICKY;
        }
        BatteryInfo b = BatteryInfo.read(this);
        if (!b.charging) {
            stopMonitoring();
            return START_NOT_STICKY;
        }
        startMonitoring(b);
        return START_NOT_STICKY;
    }

    private void startMonitoring(BatteryInfo b) {
        boolean alreadyRunning = registered;
        targetFired = fullFired = overFired = tempFired = slowFired = motionFired = nightFired = false;
        firedMilestones.clear();
        sessionSaved = false;
        sessionStart = System.currentTimeMillis();
        lastRepeatTime = 0;
        sessionStartPct = b.percent;
        peakTempC = b.temperatureC;
        sessionPlug = b.plugText();
        prefs.edit().putBoolean(Prefs.SERVICE_RUNNING, true).apply();

        if (!registered) {
            registerReceiver(batteryReceiver, new IntentFilter(Intent.ACTION_BATTERY_CHANGED));
            registered = true;
        }
        syncMotionSensor();
        startForeground(N_MONITOR, monitorNotification(b));

        if (!alreadyRunning) {
            if (prefs.getBoolean(Prefs.AUTO_BG_CLEAN_ENABLED, true)) {
                BackgroundTaskOptimizer.clean(this);
            }
            if (prefs.getBoolean(Prefs.PLUG_VOICE_ENABLED, true) && !Prefs.isQuietNow(this)) {
                int target = Prefs.effectiveTargetPercent(this);
                VoiceAnnouncer.speakOnce(this, VoiceAnnouncer.connectedText(
                        this, b.estimatedMinutesToTarget(target), target, b.estimatedMinutesToTarget(100)));
            }
        }
    }

    private void syncMotionSensor() {
        if (sensorManager == null) return;
        boolean wantMotion = prefs.getBoolean(Prefs.MOTION_ALARM_ENABLED, false);
        if (wantMotion && !sensorRegistered) {
            Sensor accel = sensorManager.getDefaultSensor(Sensor.TYPE_ACCELEROMETER);
            if (accel != null) {
                sensorManager.registerListener(this, accel, SensorManager.SENSOR_DELAY_NORMAL);
                sensorRegistered = true;
            }
        } else if (!wantMotion && sensorRegistered) {
            sensorManager.unregisterListener(this);
            sensorRegistered = false;
        }
    }

    @Override
    public void onSensorChanged(SensorEvent event) {
        if (motionFired || !prefs.getBoolean(Prefs.MOTION_ALARM_ENABLED, false)) return;
        if (System.currentTimeMillis() - sessionStart < 5000) return;

        float x = event.values[0], y = event.values[1], z = event.values[2];
        double mag = Math.sqrt(x * x + y * y + z * z);
        double delta = Math.abs(mag - SensorManager.GRAVITY_EARTH);
        if (delta > 2.8) {
            motionFired = true;
            fireAlarm(BatteryInfo.read(this).percent, "motion");
        }
    }

    @Override public void onAccuracyChanged(Sensor sensor, int accuracy) {}

    private void saveHistoryOnce() {
        if (!sessionSaved && sessionStart > 0) {
            sessionSaved = true;
            BatteryInfo b = BatteryInfo.read(this);
            history.addSession(sessionStart, System.currentTimeMillis(),
                    sessionStartPct, b.percent, peakTempC, sessionPlug);
            int score = computeHealthScore(b, peakTempC);
            history.recordHealthSnapshot(score, peakTempC);
        }
    }

    public static int computeHealthScore(BatteryInfo b, int peakTemp) {
        int score = 96;
        if (!"Good".equals(b.healthText())) score -= 18;
        if (peakTemp >= 45) score -= 8;
        else if (peakTemp >= 41) score -= 4;
        return Math.max(60, Math.min(100, score));
    }

    private void stopMonitoring() {
        saveHistoryOnce();
        prefs.edit().putBoolean(Prefs.SERVICE_RUNNING, false).apply();
        if (registered) {
            try { unregisterReceiver(batteryReceiver); } catch (Exception ignored) {}
            registered = false;
        }
        if (sensorRegistered && sensorManager != null) {
            try { sensorManager.unregisterListener(this); } catch (Exception ignored) {}
            sensorRegistered = false;
        }
        stopForeground(STOP_FOREGROUND_REMOVE);
        stopSelf();
    }

    @Override
    public void onDestroy() {
        saveHistoryOnce();
        prefs.edit().putBoolean(Prefs.SERVICE_RUNNING, false).apply();
        if (registered) {
            try { unregisterReceiver(batteryReceiver); } catch (Exception ignored) {}
            registered = false;
        }
        if (sensorRegistered && sensorManager != null) {
            try { sensorManager.unregisterListener(this); } catch (Exception ignored) {}
            sensorRegistered = false;
        }
        super.onDestroy();
    }

    private void handle(Intent intent) {
        BatteryInfo b = BatteryInfo.from(this, intent);
        if (b.temperatureC > peakTempC) peakTempC = b.temperatureC;

        if (!b.charging) {
            if (!prefs.getBoolean(Prefs.ANTITHEFT_ENABLED, false)) {
                stopMonitoring();
            }
            return;
        }

        syncMotionSensor();
        startForeground(N_MONITOR, monitorNotification(b));

        boolean monitor = prefs.getBoolean(Prefs.MONITOR_ENABLED, true);
        int target = Prefs.effectiveTargetPercent(this);
        int tempLimit = prefs.getInt(Prefs.TEMP_WARNING_LEVEL, 45);

        if (prefs.getBoolean(Prefs.SMART_NIGHT_LIMIT, false) && Prefs.isNightNow()) {
            if (!nightFired && b.percent >= 80) {
                nightFired = true;
                lastRepeatTime = System.currentTimeMillis();
                fireAlarm(b.percent, "night_limit");
            }
        }

        if (monitor && !targetFired && b.percent >= target) {
            targetFired = true;
            lastRepeatTime = System.currentTimeMillis();
            fireAlarm(b.percent, "charge");
        }
        if (prefs.getBoolean(Prefs.FULL_CHARGE_ALARM, true) && !fullFired && b.percent >= 100) {
            fullFired = true;
            lastRepeatTime = System.currentTimeMillis();
            fireAlarm(100, "full");
        }
        if (prefs.getBoolean(Prefs.OVERCHARGE_REMINDER, true) && targetFired && !overFired
                && b.percent >= Math.min(100, target + 5)) {
            overFired = true;
            fireAlarm(b.percent, "over");
        }

        // Repeat Reminder if charger is still plugged in after target/full
        if (prefs.getBoolean(Prefs.REPEAT_REMINDER_ENABLED, true) && (targetFired || fullFired)) {
            long intervalMs = Math.max(1, prefs.getInt(Prefs.REPEAT_INTERVAL_MIN, 3)) * 60000L;
            long now = System.currentTimeMillis();
            if (lastRepeatTime > 0 && (now - lastRepeatTime) >= intervalMs) {
                lastRepeatTime = now;
                if (!Prefs.isQuietNow(this)) {
                    VoiceAnnouncer.speakOnce(this, VoiceAnnouncer.repeatReminderText(this, b.percent));
                }
            }
        }

        // Overheat & Cool-Down Alert
        if (prefs.getBoolean(Prefs.TEMP_WARNING_ENABLED, true) && !tempFired && b.temperatureC >= tempLimit) {
            tempFired = true;
            fireAlarm(b.temperatureC, "temp");
        } else if (tempFired && b.temperatureC <= (tempLimit - 4)) {
            tempFired = false;
            if (prefs.getBoolean(Prefs.COOLDOWN_ALERT_ENABLED, true)) {
                notifyCooldown(b.temperatureC);
                if (!Prefs.isQuietNow(this)) {
                    VoiceAnnouncer.speakOnce(this, VoiceAnnouncer.cooldownText(this));
                }
            }
        }

        if (prefs.getBoolean(Prefs.CUSTOM_ALERTS_ENABLED, true)) {
            for (int lvl : Prefs.getCustomAlertLevels(this)) {
                if (lvl != target && lvl > sessionStartPct && b.percent >= lvl && !firedMilestones.contains(lvl)) {
                    firedMilestones.add(lvl);
                    fireAlarm(lvl, "milestone");
                }
            }
        }

        if (prefs.getBoolean(Prefs.SLOW_CHARGER_ALERT, true) && !slowFired
                && (System.currentTimeMillis() - sessionStart) > 30000
                && b.percent < 90 && b.currentNowMa > 0 && b.currentNowMa < 450) {
            slowFired = true;
            notifySlowCharger(b.currentNowMa);
        }
    }

    private void notifyCooldown(int tempC) {
        boolean hi = Prefs.isHindi(this);
        Notification n = new NotificationCompat.Builder(this, CH_MONITOR)
                .setSmallIcon(R.drawable.ic_notification)
                .setContentTitle(hi ? ("तापमान सामान्य (" + tempC + "°C)") : ("Temperature Normal (" + tempC + "°C)"))
                .setContentText(VoiceAnnouncer.cooldownText(this))
                .setPriority(NotificationCompat.PRIORITY_DEFAULT)
                .setAutoCancel(true)
                .build();
        getSystemService(NotificationManager.class).notify(N_COOLDOWN, n);
    }

    private void notifySlowCharger(int ma) {
        boolean hi = Prefs.isHindi(this);
        Notification n = new NotificationCompat.Builder(this, CH_ALARM)
                .setSmallIcon(R.drawable.ic_notification)
                .setContentTitle(hi ? ("धीमी चार्जिंग मिली (" + ma + " mA)") : ("Slow Charging (" + ma + " mA)"))
                .setContentText(hi ? "आपका केबल या एडॉप्टर बहुत धीमा चार्ज कर रहा है।" : "Your cable or adapter is charging very slowly.")
                .setPriority(NotificationCompat.PRIORITY_DEFAULT)
                .setAutoCancel(true)
                .build();
        getSystemService(NotificationManager.class).notify(N_SLOW, n);
    }

    private void fireAlarm(int value, String type) {
        boolean isCritical = "theft".equals(type) || "motion".equals(type) || "temp".equals(type);
        boolean quiet = !isCritical && Prefs.isQuietNow(this);

        Intent alarmIntent = new Intent(this, AlarmActivity.class);
        alarmIntent.putExtra("percent", value);
        alarmIntent.putExtra("type", type);
        alarmIntent.putExtra("quiet", quiet);
        alarmIntent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK);

        PendingIntent pi = PendingIntent.getActivity(this, type.hashCode(), alarmIntent,
                PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE);

        String title = titleFor(this, type, value);
        boolean hi = Prefs.isHindi(this);
        Notification n = new NotificationCompat.Builder(this, CH_ALARM)
                .setSmallIcon(R.drawable.ic_notification)
                .setContentTitle(title)
                .setContentText(hi ? "बंद करने के लिए टैप करें" : "Tap to dismiss alarm")
                .setPriority(NotificationCompat.PRIORITY_MAX)
                .setCategory(NotificationCompat.CATEGORY_ALARM)
                .setFullScreenIntent(pi, true)
                .setContentIntent(pi)
                .setAutoCancel(true)
                .build();

        getSystemService(NotificationManager.class).notify(N_ALARM, n);

        if (PowerReceiver.canAutoLaunch(this)) {
            try { startActivity(alarmIntent); } catch (Exception ignored) {}
        }
    }

    static String titleFor(Context c, String type, int value) {
        boolean hi = Prefs.isHindi(c);
        switch (type) {
            case "full": return hi ? "बैटरी 100% फुल हो गई" : "Battery 100% Full";
            case "over": return hi ? (value + "% — ओवरचार्जिंग अलर्ट") : (value + "% — Overcharging");
            case "temp": return hi ? ("ओवरहीट अलर्ट: " + value + "°C") : ("Overheat Alert: " + value + "°C");
            case "theft": return hi ? "चार्जर हटा दिया गया!" : "Charger Unplugged!";
            case "motion": return hi ? "मोशन अलर्ट: फोन हिलाया गया!" : "Motion Alert: Phone Moved!";
            case "night_limit": return hi ? ("स्मार्ट नाइट लिमिट (" + value + "%)") : ("Smart Night Limit (" + value + "%)");
            case "milestone": return hi ? ("कस्टम अलर्ट: बैटरी " + value + "%") : ("Custom Alert: " + value + "% Reached");
            case "low": return hi ? ("लो बैटरी अलर्ट: " + value + "%") : ("Low Battery: " + value + "%");
            case "test": return hi ? ("टेस्ट अलार्म (" + value + "%)") : ("Test Alarm (" + value + "%)");
            default: return hi ? ("निर्धारित स्तर पूरा: " + value + "%") : (value + "% Target Reached");
        }
    }

    private Notification monitorNotification(BatteryInfo b) {
        PendingIntent pi = PendingIntent.getActivity(this, 1,
                new Intent(this, MainActivity.class),
                PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE);

        int target = Prefs.effectiveTargetPercent(this);
        boolean hi = Prefs.isHindi(this);
        String schedTag = Prefs.isInScheduleWindow(this) ? " • 📅" : "";
        String text = String.format(Locale.US, "%d%% • %.1f°C • %s • Target %d%%%s",
                b.percent, b.temperatureExactC, b.speedLabel(), target, schedTag);
        int eta = b.estimatedMinutesToTarget(target);
        if (eta > 0) text += " • ~" + eta + "m";

        return new NotificationCompat.Builder(this, CH_MONITOR)
                .setSmallIcon(R.drawable.ic_notification)
                .setContentTitle(hi ? "⚡ चार्ज अलार्म चालू (हटाते ही बंद)" : "⚡ ChargeAlarm Active (Zero-RAM)")
                .setContentText(text)
                .setOngoing(true)
                .setPriority(NotificationCompat.PRIORITY_LOW)
                .setContentIntent(pi)
                .build();
    }

    private void createChannels() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            NotificationManager m = getSystemService(NotificationManager.class);
            m.createNotificationChannel(new NotificationChannel(
                    CH_MONITOR, "Charging Monitor", NotificationManager.IMPORTANCE_LOW));
            NotificationChannel alarm = new NotificationChannel(
                    CH_ALARM, "Charge Alarm", NotificationManager.IMPORTANCE_HIGH);
            alarm.enableVibration(true);
            alarm.setLockscreenVisibility(Notification.VISIBILITY_PUBLIC);
            m.createNotificationChannel(alarm);
        }
    }

    @Override public IBinder onBind(Intent intent) { return null; }
}
EOF

cat > "app/src/main/java/$PKG_DIR/AlarmActivity.java" <<'EOF'
package com.chargealarm.app;

import android.animation.ObjectAnimator;
import android.animation.ValueAnimator;
import android.app.AlarmManager;
import android.app.PendingIntent;
import android.content.Context;
import android.content.Intent;
import android.content.res.ColorStateList;
import android.graphics.Typeface;
import android.graphics.drawable.GradientDrawable;
import android.hardware.camera2.CameraManager;
import android.media.AudioAttributes;
import android.media.AudioManager;
import android.media.MediaPlayer;
import android.media.RingtoneManager;
import android.net.Uri;
import android.os.Build;
import android.os.Bundle;
import android.os.Handler;
import android.os.Looper;
import android.os.VibrationEffect;
import android.os.Vibrator;
import android.os.VibratorManager;
import android.speech.tts.TextToSpeech;
import android.text.InputType;
import android.view.Gravity;
import android.view.WindowManager;
import android.widget.EditText;
import android.widget.FrameLayout;
import android.widget.LinearLayout;
import android.widget.TextView;
import android.widget.Toast;

import androidx.appcompat.app.AppCompatActivity;
import androidx.core.graphics.Insets;
import androidx.core.view.ViewCompat;
import androidx.core.view.WindowInsetsCompat;

import com.google.android.material.button.MaterialButton;

public class AlarmActivity extends AppCompatActivity {

    private MediaPlayer player;
    private Vibrator vibrator;
    private CameraManager cameraManager;
    private TextToSpeech tts;
    private String cameraId;
    private boolean torchOn;
    private float volume = 0.15f;

    private final Handler handler = new Handler(Looper.getMainLooper());
    private Runnable volumeUp, torchBlink, autoStop;

    private int value;
    private String type;
    private boolean quietMode;

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        Prefs.ensureDefaults(this);
        showOverLockScreen();

        value = getIntent().getIntExtra("percent", 100);
        type = getIntent().getStringExtra("type");
        quietMode = getIntent().getBooleanExtra("quiet", false);
        if (type == null) type = "charge";

        boolean shouldPlayAudio = !quietMode && canPlaySoundNow();
        if (shouldPlayAudio) {
            startAlarmSound();
            startVoiceAnnouncement();
        }
        startVibration();
        startFlashlight();
        scheduleAutoStop();
        buildUi();
    }

    private boolean canPlaySoundNow() {
        boolean isCritical = "theft".equals(type) || "motion".equals(type) || "temp".equals(type);
        if (isCritical || Prefs.get(this).getBoolean(Prefs.OVERRIDE_SILENT_MODE, true)) return true;
        AudioManager am = (AudioManager) getSystemService(Context.AUDIO_SERVICE);
        return am == null || am.getRingerMode() == AudioManager.RINGER_MODE_NORMAL;
    }

    private void showOverLockScreen() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O_MR1) {
            setShowWhenLocked(true);
            setTurnScreenOn(true);
        } else {
            getWindow().addFlags(
                    WindowManager.LayoutParams.FLAG_SHOW_WHEN_LOCKED
                            | WindowManager.LayoutParams.FLAG_TURN_SCREEN_ON
                            | WindowManager.LayoutParams.FLAG_DISMISS_KEYGUARD);
        }
        getWindow().addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON);
    }

    private int dp(int v) {
        return Math.round(v * getResources().getDisplayMetrics().density);
    }

    private void buildUi() {
        boolean hi = Prefs.isHindi(this);
        boolean pinLocked = "theft".equals(type) || "motion".equals(type);
        boolean danger = pinLocked || "temp".equals(type) || "low".equals(type);
        int topColor = danger ? 0xFF3B0A14 : 0xFF0A192F;
        int bottomColor = 0xFF070B14;
        int accent = danger ? 0xFFEF4444 : 0xFF10B981;

        GradientDrawable bg = new GradientDrawable(
                GradientDrawable.Orientation.TOP_BOTTOM, new int[]{topColor, bottomColor});

        LinearLayout root = new LinearLayout(this);
        root.setOrientation(LinearLayout.VERTICAL);
        root.setGravity(Gravity.CENTER);
        root.setPadding(dp(28), dp(40), dp(28), dp(40));
        root.setBackground(bg);

        ViewCompat.setOnApplyWindowInsetsListener(root, (v, insets) -> {
            Insets sb = insets.getInsets(WindowInsetsCompat.Type.systemBars());
            v.setPadding(dp(28), dp(36) + sb.top, dp(28), dp(36) + sb.bottom);
            return insets;
        });

        FrameLayout ringWrap = new FrameLayout(this);
        LinearLayout.LayoutParams rlp = new LinearLayout.LayoutParams(dp(180), dp(180));
        rlp.bottomMargin = dp(28);
        ringWrap.setLayoutParams(rlp);

        TextView pulseRing = new TextView(this);
        GradientDrawable pulseBg = new GradientDrawable();
        pulseBg.setShape(GradientDrawable.OVAL);
        pulseBg.setColor((accent & 0x00FFFFFF) | 0x33000000);
        pulseRing.setBackground(pulseBg);
        ringWrap.addView(pulseRing, new FrameLayout.LayoutParams(dp(180), dp(180), Gravity.CENTER));

        ObjectAnimator sx = ObjectAnimator.ofFloat(pulseRing, "scaleX", 0.9f, 1.15f);
        sx.setDuration(900);
        sx.setRepeatCount(ValueAnimator.INFINITE);
        sx.setRepeatMode(ValueAnimator.REVERSE);
        sx.start();
        ObjectAnimator sy = ObjectAnimator.ofFloat(pulseRing, "scaleY", 0.9f, 1.15f);
        sy.setDuration(900);
        sy.setRepeatCount(ValueAnimator.INFINITE);
        sy.setRepeatMode(ValueAnimator.REVERSE);
        sy.start();

        TextView badge = new TextView(this);
        GradientDrawable innerBg = new GradientDrawable();
        innerBg.setShape(GradientDrawable.OVAL);
        innerBg.setColor(0xFF131C31);
        innerBg.setStroke(dp(3), accent);
        badge.setBackground(innerBg);
        badge.setText("temp".equals(type) ? (value + "°C") : ("motion".equals(type) ? "⚠" : (value + "%")));
        badge.setTextSize(38);
        badge.setTextColor(0xFFF8FAFC);
        badge.setTypeface(Typeface.DEFAULT_BOLD);
        badge.setGravity(Gravity.CENTER);
        ringWrap.addView(badge, new FrameLayout.LayoutParams(dp(146), dp(146), Gravity.CENTER));
        root.addView(ringWrap);

        TextView title = new TextView(this);
        title.setText(BatteryMonitorService.titleFor(this, type, value));
        title.setTextSize(25);
        title.setTypeface(Typeface.DEFAULT_BOLD);
        title.setTextColor(0xFFF8FAFC);
        title.setGravity(Gravity.CENTER);
        root.addView(title);

        TextView msg = new TextView(this);
        msg.setText(VoiceAnnouncer.alarmSpokenText(this, type, value));
        msg.setTextSize(15);
        msg.setTextColor(0xFFCBD5E1);
        msg.setGravity(Gravity.CENTER);
        msg.setPadding(0, dp(10), 0, dp(32));
        root.addView(msg);

        if (pinLocked) {
            EditText pinInput = new EditText(this);
            pinInput.setHint(hi ? "सुरक्षा PIN दर्ज करें" : "Enter Security PIN");
            pinInput.setHintTextColor(0xFF94A3B8);
            pinInput.setTextColor(0xFFF8FAFC);
            pinInput.setGravity(Gravity.CENTER);
            pinInput.setInputType(InputType.TYPE_CLASS_NUMBER | InputType.TYPE_NUMBER_VARIATION_PASSWORD);
            GradientDrawable inputBg = new GradientDrawable();
            inputBg.setColor(0xFF1E293B);
            inputBg.setCornerRadius(dp(20));
            inputBg.setStroke(dp(1), 0xFF334155);
            pinInput.setBackground(inputBg);
            pinInput.setPadding(dp(16), dp(14), dp(16), dp(14));
            LinearLayout.LayoutParams plp = new LinearLayout.LayoutParams(
                    LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT);
            plp.bottomMargin = dp(16);
            root.addView(pinInput, plp);

            MaterialButton unlock = new MaterialButton(this);
            unlock.setText(hi ? "अनलॉक करें और अलार्म बंद करें" : "Unlock & Stop Alarm");
            unlock.setTextSize(16);
            unlock.setCornerRadius(dp(28));
            unlock.setBackgroundTintList(ColorStateList.valueOf(accent));
            unlock.setTextColor(0xFFFFFFFF);
            unlock.setPadding(0, dp(14), 0, dp(14));
            unlock.setOnClickListener(v -> {
                String expected = Prefs.get(this).getString(Prefs.ANTITHEFT_PIN, "1234");
                if (expected.equals(pinInput.getText().toString().trim())) {
                    stopAll();
                    if (!BatteryInfo.read(this).charging) {
                        stopService(new Intent(this, BatteryMonitorService.class));
                    }
                    finish();
                } else {
                    Toast.makeText(this, hi ? "गलत PIN! फिर से प्रयास करें" : "Wrong PIN! Try again", Toast.LENGTH_SHORT).show();
                }
            });
            root.addView(unlock, new LinearLayout.LayoutParams(
                    LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT));
        } else {
            MaterialButton stop = new MaterialButton(this);
            stop.setText(hi ? "अलार्म बंद करें" : "Dismiss Alarm");
            stop.setTextSize(17);
            stop.setCornerRadius(dp(28));
            stop.setBackgroundTintList(ColorStateList.valueOf(accent));
            stop.setTextColor(0xFF061523);
            stop.setPadding(0, dp(15), 0, dp(15));
            stop.setOnClickListener(v -> { stopAll(); finish(); });
            root.addView(stop, new LinearLayout.LayoutParams(
                    LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT));

            int snoozeMin = Prefs.get(this).getInt(Prefs.SNOOZE_MINUTES, 5);
            MaterialButton snooze = new MaterialButton(this, null, com.google.android.material.R.attr.materialButtonOutlinedStyle);
            snooze.setText((hi ? "स्नूज़ (" : "Snooze (") + snoozeMin + (hi ? " मिनट)" : " min)"));
            snooze.setTextSize(15);
            snooze.setCornerRadius(dp(28));
            snooze.setTextColor(0xFFE2E8F0);
            snooze.setStrokeColor(ColorStateList.valueOf(0xFF334155));
            snooze.setPadding(0, dp(13), 0, dp(13));
            snooze.setOnClickListener(v -> { scheduleSnooze(snoozeMin); stopAll(); finish(); });
            LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(
                    LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT);
            lp.topMargin = dp(14);
            root.addView(snooze, lp);
        }

        setContentView(root);
    }

    private void startVoiceAnnouncement() {
        if (!Prefs.get(this).getBoolean(Prefs.VOICE_ANNOUNCE_ENABLED, true)) return;
        tts = new TextToSpeech(this, status -> {
            if (status == TextToSpeech.SUCCESS && tts != null) {
                VoiceAnnouncer.applySettings(this, tts);
                tts.speak(VoiceAnnouncer.alarmSpokenText(this, type, value),
                        TextToSpeech.QUEUE_FLUSH, null, "charge_alarm_tts");
            }
        });
    }

    private void startAlarmSound() {
        try {
            boolean forceSpeaker = Prefs.get(this).getBoolean(Prefs.FORCE_SPEAKER_ENABLED, true);
            AudioManager am = (AudioManager) getSystemService(Context.AUDIO_SERVICE);
            if (am != null && Prefs.get(this).getBoolean(Prefs.OVERRIDE_SILENT_MODE, true)) {
                am.setStreamVolume(AudioManager.STREAM_ALARM,
                        am.getStreamMaxVolume(AudioManager.STREAM_ALARM), 0);
            }

            String customUri = Prefs.get(this).getString(Prefs.ALARM_RINGTONE_URI, "");
            Uri uri = (customUri != null && !customUri.isEmpty())
                    ? Uri.parse(customUri)
                    : RingtoneManager.getDefaultUri(RingtoneManager.TYPE_ALARM);
            if (uri == null) uri = RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION);

            player = new MediaPlayer();
            player.setDataSource(this, uri);
            player.setAudioAttributes(new AudioAttributes.Builder()
                    .setUsage(forceSpeaker ? AudioAttributes.USAGE_ALARM : AudioAttributes.USAGE_MEDIA)
                    .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION).build());
            player.setLooping(true);

            boolean rising = Prefs.get(this).getBoolean(Prefs.RISING_VOLUME, true);
            if (rising) {
                player.setVolume(volume, volume);
                volumeUp = new Runnable() {
                    @Override public void run() {
                        volume = Math.min(1f, volume + 0.1f);
                        if (player != null) player.setVolume(volume, volume);
                        if (volume < 1f) handler.postDelayed(this, 2000);
                    }
                };
                handler.postDelayed(volumeUp, 2000);
            }
            player.prepare();
            player.start();
        } catch (Exception e) { e.printStackTrace(); }
    }

    private void startVibration() {
        if (!Prefs.get(this).getBoolean(Prefs.VIBRATE_ENABLED, true)) return;
        long[] pattern = Prefs.getVibrationPattern(this);
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            VibratorManager vm = (VibratorManager) getSystemService(VIBRATOR_MANAGER_SERVICE);
            vibrator = vm.getDefaultVibrator();
        } else {
            vibrator = (Vibrator) getSystemService(VIBRATOR_SERVICE);
        }
        if (vibrator == null) return;
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O)
            vibrator.vibrate(VibrationEffect.createWaveform(pattern, 0));
        else vibrator.vibrate(pattern, 0);
    }

    private void startFlashlight() {
        if (!Prefs.get(this).getBoolean(Prefs.FLASHLIGHT_ENABLED, false)) return;
        try {
            cameraManager = (CameraManager) getSystemService(Context.CAMERA_SERVICE);
            cameraId = cameraManager.getCameraIdList()[0];
            torchBlink = new Runnable() {
                @Override public void run() {
                    try {
                        torchOn = !torchOn;
                        cameraManager.setTorchMode(cameraId, torchOn);
                    } catch (Exception ignored) {}
                    handler.postDelayed(this, 500);
                }
            };
            handler.post(torchBlink);
        } catch (Exception ignored) {}
    }

    private void scheduleAutoStop() {
        int seconds = Prefs.get(this).getInt(Prefs.AUTO_STOP_SECONDS, 120);
        if (seconds <= 0) return;
        autoStop = () -> { stopAll(); finish(); };
        handler.postDelayed(autoStop, seconds * 1000L);
    }

    private void scheduleSnooze(int minutes) {
        AlarmManager am = (AlarmManager) getSystemService(Context.ALARM_SERVICE);
        Intent i = new Intent(this, SnoozeReceiver.class);
        i.putExtra("percent", value);
        i.putExtra("type", type);
        PendingIntent pi = PendingIntent.getBroadcast(this, 7, i,
                PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE);
        long at = System.currentTimeMillis() + minutes * 60000L;
        try { am.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, pi); }
        catch (Exception e) { am.set(AlarmManager.RTC_WAKEUP, at, pi); }
    }

    private void stopAll() {
        handler.removeCallbacksAndMessages(null);
        try { if (player != null) { player.stop(); player.release(); player = null; } } catch (Exception ignored) {}
        try { if (vibrator != null) vibrator.cancel(); } catch (Exception ignored) {}
        try { if (cameraManager != null && cameraId != null) cameraManager.setTorchMode(cameraId, false); } catch (Exception ignored) {}
        try { if (tts != null) { tts.stop(); tts.shutdown(); tts = null; } } catch (Exception ignored) {}
    }

    @Override protected void onDestroy() { stopAll(); super.onDestroy(); }
}
EOF

cat > "app/src/main/java/$PKG_DIR/MainActivity.java" <<'EOF'
package com.chargealarm.app;

import android.Manifest;
import android.content.BroadcastReceiver;
import android.content.Context;
import android.content.Intent;
import android.content.IntentFilter;
import android.content.SharedPreferences;
import android.content.pm.PackageManager;
import android.content.res.ColorStateList;
import android.graphics.Typeface;
import android.graphics.drawable.GradientDrawable;
import android.media.Ringtone;
import android.media.RingtoneManager;
import android.net.Uri;
import android.os.Build;
import android.os.Bundle;
import android.os.Handler;
import android.os.Looper;
import android.os.PowerManager;
import android.provider.Settings;
import android.speech.tts.TextToSpeech;
import android.speech.tts.Voice;
import android.text.InputType;
import android.view.Gravity;
import android.view.View;
import android.widget.EditText;
import android.widget.FrameLayout;
import android.widget.LinearLayout;
import android.widget.ScrollView;
import android.widget.TextView;
import android.widget.Toast;

import androidx.activity.result.ActivityResultLauncher;
import androidx.activity.result.contract.ActivityResultContracts;
import androidx.appcompat.app.AlertDialog;
import androidx.appcompat.app.AppCompatActivity;
import androidx.core.app.ActivityCompat;
import androidx.core.content.ContextCompat;
import androidx.core.graphics.Insets;
import androidx.core.view.ViewCompat;
import androidx.core.view.WindowInsetsCompat;
import androidx.core.view.WindowInsetsControllerCompat;

import com.google.android.material.bottomnavigation.BottomNavigationView;
import com.google.android.material.button.MaterialButton;
import com.google.android.material.card.MaterialCardView;
import com.google.android.material.chip.Chip;
import com.google.android.material.chip.ChipGroup;
import com.google.android.material.color.DynamicColors;
import com.google.android.material.color.MaterialColors;
import com.google.android.material.materialswitch.MaterialSwitch;
import com.google.android.material.navigation.NavigationBarView;
import com.google.android.material.slider.Slider;

import java.util.ArrayList;
import java.util.List;
import java.util.Locale;
import java.util.Set;

public class MainActivity extends AppCompatActivity {

    private int bgMain, bgNav, bgCard, bgTile, strokeClr, textPrimary, textSub, accentPrimary, primaryContainer, onPrimaryContainer;
    private static final int ACCENT_GREEN = 0xFF10B981;
    private static final int ACCENT_AMBER = 0xFFF59E0B;
    private static final int ACCENT_RED = 0xFFEF4444;

    private boolean isDark, isHi;
    private SharedPreferences prefs;
    private BatteryGaugeView gaugeView;
    private HealthChartView healthChartView;
    private TextView statusPill, ramStatusText, capacityText, speedBanner, adviceText, schedSummaryText;
    private TextView etaTargetLbl, etaTargetVal, etaFullLbl, etaFullVal;
    private TextView tempVal, tempSub, powerVal, powerSub, voltVal, voltSub, healthVal, healthSub;
    private TextView targetLabel, ringtoneLabel, vibPatternLabel, voiceLabel;
    private TextView kpiSessions, kpiGain, kpiAvgTime;
    private Slider targetSlider;
    private ChipGroup customAlertsGroup;
    private MaterialButton overlayBtn, battOptBtn;
    private LinearLayout historyContainer;

    private View tabMonitor, tabAlarms, tabSafety, tabHistory, tabSettings;
    private TextToSpeech voiceQueryTts;

    private final Handler handler = new Handler(Looper.getMainLooper());
    private Runnable statsTicker;
    private boolean closeReceiverRegistered = false;

    private final BroadcastReceiver closeAppReceiver = new BroadcastReceiver() {
        @Override
        public void onReceive(Context context, Intent intent) {
            if (Prefs.ACTION_CLOSE_APP.equals(intent.getAction())) {
                finishAndRemoveTask();
            }
        }
    };

    private final ActivityResultLauncher<Intent> ringtoneLauncher =
            registerForActivityResult(new ActivityResultContracts.StartActivityForResult(), res -> {
                if (res.getResultCode() == RESULT_OK && res.getData() != null) {
                    Uri uri = res.getData().getParcelableExtra(RingtoneManager.EXTRA_RINGTONE_PICKED_URI);
                    String val = uri != null ? uri.toString() : "";
                    prefs.edit().putString(Prefs.ALARM_RINGTONE_URI, val).apply();
                    updateRingtoneLabel();
                }
            });

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        Prefs.ensureDefaults(this);
        prefs = Prefs.get(this);
        isDark = Prefs.isDark(this);
        isHi = Prefs.isHindi(this);

        // Material 3 (Material You) Theme + Android 12+ Dynamic Color from Wallpaper
        setTheme(isDark ? R.style.Theme_ChargeAlarm_Dark : R.style.Theme_ChargeAlarm_Light);
        if (prefs.getBoolean(Prefs.DYNAMIC_COLOR_ENABLED, true)) {
            DynamicColors.applyToActivityIfAvailable(this);
        }
        super.onCreate(savedInstanceState);

        resolveMaterial3Colors();
        askNotificationPermission();
        syncServiceWithChargerState();
        BatteryCheckReceiver.syncSchedule(this);

        BatteryInfo b = BatteryInfo.read(this);
        new ChargeHistoryStore(this).recordHealthSnapshot(
                BatteryMonitorService.computeHealthScore(b, b.temperatureC), b.temperatureC);

        buildUi();

        ContextCompat.registerReceiver(this, closeAppReceiver,
                new IntentFilter(Prefs.ACTION_CLOSE_APP), ContextCompat.RECEIVER_NOT_EXPORTED);
        closeReceiverRegistered = true;
    }

    private void resolveMaterial3Colors() {
        accentPrimary = MaterialColors.getColor(this, com.google.android.material.R.attr.colorPrimary,
                isDark ? 0xFF7DD3FC : 0xFF0284C7);
        primaryContainer = MaterialColors.getColor(this, com.google.android.material.R.attr.colorPrimaryContainer,
                isDark ? 0xFF004D66 : 0xFFE0F2FE);
        onPrimaryContainer = MaterialColors.getColor(this, com.google.android.material.R.attr.colorOnPrimaryContainer,
                isDark ? 0xFFC4E7FF : 0xFF075985);
        bgMain = MaterialColors.getColor(this, android.R.attr.colorBackground,
                isDark ? 0xFF0B1120 : 0xFFF8FAFC);
        bgCard = MaterialColors.getColor(this, com.google.android.material.R.attr.colorSurfaceContainer,
                isDark ? 0xFF131C31 : 0xFFFFFFFF);
        bgTile = MaterialColors.getColor(this, com.google.android.material.R.attr.colorSurfaceContainerHigh,
                isDark ? 0xFF1A2540 : 0xFFF1F5F9);
        bgNav = MaterialColors.getColor(this, com.google.android.material.R.attr.colorSurfaceContainer,
                isDark ? 0xFF0F172A : 0xFFFFFFFF);
        strokeClr = MaterialColors.getColor(this, com.google.android.material.R.attr.colorOutlineVariant,
                isDark ? 0xFF23324D : 0xFFCBD5E1);
        textPrimary = MaterialColors.getColor(this, com.google.android.material.R.attr.colorOnSurface,
                isDark ? 0xFFF8FAFC : 0xFF0F172A);
        textSub = MaterialColors.getColor(this, com.google.android.material.R.attr.colorOnSurfaceVariant,
                isDark ? 0xFF94A3B8 : 0xFF475569);

        getWindow().setStatusBarColor(bgMain);
        getWindow().setNavigationBarColor(bgNav);
        WindowInsetsControllerCompat ctrl = new WindowInsetsControllerCompat(getWindow(), getWindow().getDecorView());
        ctrl.setAppearanceLightStatusBars(!isDark);
        ctrl.setAppearanceLightNavigationBars(!isDark);
    }

    private String tr(String hi, String en) {
        return isHi ? hi : en;
    }

    @Override
    protected void onDestroy() {
        if (closeReceiverRegistered) {
            try { unregisterReceiver(closeAppReceiver); } catch (Exception ignored) {}
            closeReceiverRegistered = false;
        }
        try { if (voiceQueryTts != null) { voiceQueryTts.stop(); voiceQueryTts.shutdown(); } } catch (Exception ignored) {}
        super.onDestroy();
    }

    private int dp(int v) {
        return Math.round(v * getResources().getDisplayMetrics().density);
    }

    private void buildUi() {
        LinearLayout shell = new LinearLayout(this);
        shell.setOrientation(LinearLayout.VERTICAL);
        shell.setBackgroundColor(bgMain);

        // 1. Material 3 Top Header Bar
        LinearLayout topBar = new LinearLayout(this);
        topBar.setOrientation(LinearLayout.HORIZONTAL);
        topBar.setGravity(Gravity.CENTER_VERTICAL);
        topBar.setPadding(dp(20), dp(14), dp(20), dp(8));

        LinearLayout titleCol = new LinearLayout(this);
        titleCol.setOrientation(LinearLayout.VERTICAL);
        titleCol.setLayoutParams(new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f));

        TextView appTitle = new TextView(this);
        appTitle.setText(tr("चार्ज अलार्म", "ChargeAlarm"));
        appTitle.setTextSize(22);
        appTitle.setTypeface(Typeface.DEFAULT_BOLD);
        appTitle.setTextColor(textPrimary);
        titleCol.addView(appTitle);

        TextView appSub = new TextView(this);
        appSub.setText(tr("ज़ीरो-रैम • Material You v7.0", "Zero-RAM • Material You v7.0"));
        appSub.setTextSize(11.5f);
        appSub.setTextColor(textSub);
        titleCol.addView(appSub);
        topBar.addView(titleCol);

        statusPill = new TextView(this);
        statusPill.setTextSize(11);
        statusPill.setTypeface(Typeface.DEFAULT_BOLD);
        statusPill.setPadding(dp(11), dp(5), dp(11), dp(5));
        topBar.addView(statusPill);

        MaterialButton testTopBtn = new MaterialButton(this);
        testTopBtn.setText(tr("टेस्ट", "Test"));
        testTopBtn.setTextSize(12);
        testTopBtn.setBackgroundTintList(ColorStateList.valueOf(primaryContainer));
        testTopBtn.setTextColor(onPrimaryContainer);
        testTopBtn.setCornerRadius(dp(20));
        testTopBtn.setMinWidth(0);
        testTopBtn.setMinimumWidth(0);
        testTopBtn.setPadding(dp(14), dp(4), dp(14), dp(4));
        LinearLayout.LayoutParams tlp = new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.WRAP_CONTENT, dp(36));
        tlp.leftMargin = dp(8);
        testTopBtn.setOnClickListener(v -> {
            Intent a = new Intent(this, AlarmActivity.class);
            a.putExtra("percent", BatteryInfo.read(this).percent);
            a.putExtra("type", "test");
            startActivity(a);
        });
        topBar.addView(testTopBtn, tlp);
        shell.addView(topBar);

        // 2. Tab Content Container
        FrameLayout content = new FrameLayout(this);
        content.setLayoutParams(new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, 0, 1f));

        tabMonitor = buildMonitorTab();
        tabAlarms = buildAlarmsTab();
        tabSafety = buildSafetyTab();
        tabHistory = buildHistoryTab();
        tabSettings = buildSettingsTab();

        tabAlarms.setVisibility(View.GONE);
        tabSafety.setVisibility(View.GONE);
        tabHistory.setVisibility(View.GONE);
        tabSettings.setVisibility(View.GONE);

        content.addView(tabMonitor);
        content.addView(tabAlarms);
        content.addView(tabSafety);
        content.addView(tabHistory);
        content.addView(tabSettings);
        shell.addView(content);

        // 3. Modern Material 3 Bottom Navigation Bar
        View divider = new View(this);
        divider.setBackgroundColor(strokeClr);
        shell.addView(divider, new LinearLayout.LayoutParams(LinearLayout.LayoutParams.MATCH_PARENT, dp(1)));

        BottomNavigationView nav = new BottomNavigationView(this);
        nav.setBackgroundColor(bgNav);
        nav.inflateMenu(R.menu.bottom_nav_menu);
        nav.getMenu().findItem(R.id.nav_monitor).setTitle(tr("मॉनिटर", "Monitor"));
        nav.getMenu().findItem(R.id.nav_alarms).setTitle(tr("अलार्म", "Alarms"));
        nav.getMenu().findItem(R.id.nav_safety).setTitle(tr("सुरक्षा", "Safety"));
        nav.getMenu().findItem(R.id.nav_history).setTitle(tr("हिस्ट्री", "History"));
        nav.getMenu().findItem(R.id.nav_settings).setTitle(tr("सेटिंग्स", "Settings"));

        nav.setLabelVisibilityMode(NavigationBarView.LABEL_VISIBILITY_LABELED);
        int[][] states = new int[][]{new int[]{android.R.attr.state_checked}, new int[]{}};
        int[] colors = new int[]{onPrimaryContainer, textSub};
        ColorStateList navColors = new ColorStateList(states, colors);
        nav.setItemIconTintList(navColors);
        nav.setItemTextColor(navColors);
        nav.setItemActiveIndicatorColor(ColorStateList.valueOf(primaryContainer));

        nav.setOnItemSelectedListener(item -> {
            int id = item.getItemId();
            View next = tabMonitor;
            if (id == R.id.nav_alarms) next = tabAlarms;
            else if (id == R.id.nav_safety) next = tabSafety;
            else if (id == R.id.nav_history) next = tabHistory;
            else if (id == R.id.nav_settings) next = tabSettings;

            tabMonitor.setVisibility(next == tabMonitor ? View.VISIBLE : View.GONE);
            tabAlarms.setVisibility(next == tabAlarms ? View.VISIBLE : View.GONE);
            tabSafety.setVisibility(next == tabSafety ? View.VISIBLE : View.GONE);
            tabHistory.setVisibility(next == tabHistory ? View.VISIBLE : View.GONE);
            tabSettings.setVisibility(next == tabSettings ? View.VISIBLE : View.GONE);

            // Smooth Material 3 micro-animation on tab switch
            next.setAlpha(0f);
            next.animate().alpha(1f).setDuration(180).start();

            if (id == R.id.nav_history) renderHistory();
            if (id == R.id.nav_safety) { updatePermissionButtons(); updateScheduleSummary(); }
            if (id == R.id.nav_settings) { updateRingtoneLabel(); updateVibLabel(); updateVoiceLabel(); }
            return true;
        });
        shell.addView(nav, new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT));

        ViewCompat.setOnApplyWindowInsetsListener(shell, (v, insets) -> {
            Insets sb = insets.getInsets(WindowInsetsCompat.Type.systemBars());
            topBar.setPadding(dp(20), dp(12) + sb.top, dp(20), dp(8));
            nav.setPadding(0, 0, 0, sb.bottom);
            return insets;
        });

        setContentView(shell);
    }

    // TAB 1: Zero-Scroll Material 3 Dashboard + Fast Charge Banner + Dual ETA (Target & 100%)
    private View buildMonitorTab() {
        LinearLayout col = new LinearLayout(this);
        col.setOrientation(LinearLayout.VERTICAL);
        col.setPadding(dp(16), dp(2), dp(16), dp(10));
        col.setGravity(Gravity.CENTER_HORIZONTAL);

        speedBanner = new TextView(this);
        speedBanner.setTextSize(12);
        speedBanner.setTypeface(Typeface.DEFAULT_BOLD);
        speedBanner.setGravity(Gravity.CENTER);
        speedBanner.setPadding(dp(12), dp(6), dp(12), dp(6));
        LinearLayout.LayoutParams sblp = new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT);
        sblp.bottomMargin = dp(4);
        col.addView(speedBanner, sblp);

        LinearLayout gaugeWrap = new LinearLayout(this);
        gaugeWrap.setGravity(Gravity.CENTER);
        gaugeWrap.setLayoutParams(new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, 0, 1f));
        gaugeView = new BatteryGaugeView(this);
        gaugeView.setThemeColors(isDark, accentPrimary, textPrimary, textSub, bgTile);
        gaugeWrap.addView(gaugeView);
        col.addView(gaugeWrap);

        // Dual ETA Row (Target % ETA + 100% Full Charge ETA)
        LinearLayout etaRow = new LinearLayout(this);
        etaRow.setOrientation(LinearLayout.HORIZONTAL);
        LinearLayout.LayoutParams elp = new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT);
        elp.bottomMargin = dp(8);
        etaRow.setLayoutParams(elp);

        etaTargetLbl = new TextView(this); etaTargetVal = new TextView(this);
        etaFullLbl = new TextView(this); etaFullVal = new TextView(this);
        etaRow.addView(makeEtaPill(etaTargetLbl, etaTargetVal, dp(4), 0));
        etaRow.addView(makeEtaPill(etaFullLbl, etaFullVal, 0, dp(4)));
        col.addView(etaRow);

        LinearLayout row1 = new LinearLayout(this);
        row1.setOrientation(LinearLayout.HORIZONTAL);
        LinearLayout.LayoutParams r1lp = new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT);
        r1lp.bottomMargin = dp(8);
        row1.setLayoutParams(r1lp);

        tempVal = new TextView(this); tempSub = new TextView(this);
        powerVal = new TextView(this); powerSub = new TextView(this);
        row1.addView(makeTile(tr("तापमान", "TEMP"), tempVal, tempSub, dp(4), 0));
        row1.addView(makeTile(tr("पावर", "POWER"), powerVal, powerSub, 0, dp(4)));
        col.addView(row1);

        LinearLayout row2 = new LinearLayout(this);
        row2.setOrientation(LinearLayout.HORIZONTAL);
        LinearLayout.LayoutParams r2lp = new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT);
        r2lp.bottomMargin = dp(8);
        row2.setLayoutParams(r2lp);

        voltVal = new TextView(this); voltSub = new TextView(this);
        healthVal = new TextView(this); healthSub = new TextView(this);
        row2.addView(makeTile(tr("वोल्टेज", "VOLTAGE"), voltVal, voltSub, dp(4), 0));
        row2.addView(makeTile(tr("हेल्थ", "HEALTH"), healthVal, healthSub, 0, dp(4)));
        col.addView(row2);

        LinearLayout targetCard = addCard(col, dp(16), dp(10), 0);
        LinearLayout topTarget = new LinearLayout(this);
        topTarget.setOrientation(LinearLayout.HORIZONTAL);
        topTarget.setGravity(Gravity.CENTER_VERTICAL);

        int curTarget = clamp(prefs.getInt(Prefs.TARGET_PERCENT, 80), 10, 100);
        targetLabel = new TextView(this);
        targetLabel.setText(tr("टारगेट: ", "Target: ") + curTarget + "%");
        targetLabel.setTextSize(14.5f);
        targetLabel.setTypeface(Typeface.DEFAULT_BOLD);
        targetLabel.setTextColor(accentPrimary);
        topTarget.addView(targetLabel, new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f));

        ChipGroup presets = new ChipGroup(this);
        presets.setChipSpacingHorizontal(dp(4));
        int[] presetVals = {80, 85, 90, 100};
        for (int pv : presetVals) {
            Chip chip = new Chip(this);
            chip.setText(pv + "%");
            chip.setTextSize(11.5f);
            chip.setChipMinHeight(dp(26));
            chip.setEnsureMinTouchTargetSize(false);
            chip.setChipBackgroundColor(ColorStateList.valueOf(bgTile));
            chip.setChipStrokeColor(ColorStateList.valueOf(strokeClr));
            chip.setChipStrokeWidth(dp(1));
            chip.setTextColor(textPrimary);
            chip.setOnClickListener(v -> {
                prefs.edit().putInt(Prefs.TARGET_PERCENT, pv).apply();
                targetSlider.setValue(pv);
                targetLabel.setText(tr("टारगेट: ", "Target: ") + pv + "%");
                refreshStats();
            });
            presets.addView(chip);
        }
        topTarget.addView(presets);
        targetCard.addView(topTarget);

        targetSlider = createSlider(10, 100, 1, curTarget, val -> {
            prefs.edit().putInt(Prefs.TARGET_PERCENT, val).apply();
            targetLabel.setText(tr("टारगेट: ", "Target: ") + val + "%");
            refreshStats();
        });
        targetCard.addView(targetSlider);

        return col;
    }

    private View makeEtaPill(TextView lbl, TextView val, int rm, int lm) {
        LinearLayout box = new LinearLayout(this);
        box.setOrientation(LinearLayout.VERTICAL);
        box.setGravity(Gravity.CENTER);
        box.setPadding(dp(10), dp(7), dp(10), dp(7));
        GradientDrawable bg = new GradientDrawable();
        bg.setColor(primaryContainer);
        bg.setCornerRadius(dp(18));
        box.setBackground(bg);

        LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f);
        lp.rightMargin = rm;
        lp.leftMargin = lm;
        box.setLayoutParams(lp);

        lbl.setTextSize(10.5f);
        lbl.setTextColor(onPrimaryContainer);
        box.addView(lbl);

        val.setTextSize(14);
        val.setTypeface(Typeface.DEFAULT_BOLD);
        val.setTextColor(onPrimaryContainer);
        box.addView(val);
        return box;
    }

    // TAB 2: Alarms, Smart Alarm Logic (Gradual, Repeat, Silent Bypass, Cool-Down), Low Battery & Custom %
    private View buildAlarmsTab() {
        ScrollView sv = new ScrollView(this);
        sv.setClipToPadding(false);
        LinearLayout col = new LinearLayout(this);
        col.setOrientation(LinearLayout.VERTICAL);
        col.setPadding(dp(16), dp(6), dp(16), dp(56));
        sv.addView(col);

        LinearLayout rulesCard = addCard(col, dp(18), dp(16), dp(14));
        addCardHeader(rulesCard, tr("चार्जिंग अलार्म कंट्रोल", "Charging Alarm Controls"),
                tr("हर फीचर के लिए अलग Material 3 ऑन/ऑफ स्विच", "Dedicated Material 3 toggle for every alert"));
        addSwitchRow(rulesCard, tr("टारगेट चार्ज अलार्म", "Target Charge Alarm"),
                tr("तय % पर पहुँचते ही सम्मानजनक अलार्म बजे", "Alert when target % is reached"), Prefs.MONITOR_ENABLED, null);
        addSwitchRow(rulesCard, tr("फुल चार्ज (100%) अलार्म", "Full Charge (100%) Alarm"),
                tr("100% पूरा होने पर सुरक्षित अलर्ट", "Alert when battery reaches 100%"), Prefs.FULL_CHARGE_ALARM, null);
        addSwitchRow(rulesCard, tr("ओवरचार्ज रिमाइंडर", "Overcharge Reminder"),
                tr("टारगेट से +5% ज़्यादा होने पर याद दिलाए", "Remind at +5% past target"), Prefs.OVERCHARGE_REMINDER, null);
        addSwitchRow(rulesCard, tr("स्लो चार्जर अलर्ट", "Slow Charger Alert"),
                tr("केबल धीमा हो (<450mA) तो चेतावनी", "Warn if charging current <450mA"), Prefs.SLOW_CHARGER_ALERT, null);
        addSwitchRow(rulesCard, tr("कूल-डाउन अलर्ट", "Cool-Down Alert"),
                tr("गर्म होने के बाद तापमान सामान्य होने पर सूचना", "Notify when phone returns to safe temperature"), Prefs.COOLDOWN_ALERT_ENABLED, null);
        addSwitchRow(rulesCard, tr("क्वाइट आवर्स (11 PM – 7 AM)", "Quiet Hours (11 PM – 7 AM)"),
                tr("रात में तेज़ सायरन की जगह शांत वाइब्रेशन", "Gentle vibration during sleep hours"), Prefs.QUIET_HOURS_ENABLED, null);

        // Smart Alarm Logic Card (Gradual, Repeat Interval, Silent Mode Bypass)
        LinearLayout smartCard = addCard(col, dp(18), dp(16), dp(14));
        addCardHeader(smartCard, tr("स्मार्ट अलार्म लॉजिक", "Smart Alarm Logic"),
                tr("स्टेप-बाय-स्टेप आवाज़, रिपीट रिमाइंडर और साइलेंट बाईपास", "Gradual volume, repeat reminders & silent bypass"));
        addSwitchRow(smartCard, tr("धीरे-धीरे तेज़ होने वाला अलार्म", "Gradual Rising Alarm"),
                tr("पहले धीमी आवाज़, फिर धीरे-धीरे फुल वॉल्यूम", "Starts softly and increases step-by-step"), Prefs.RISING_VOLUME, null);
        addSwitchRow(smartCard, tr("रिपीट रिमाइंडर", "Repeat Reminder"),
                tr("चार्जर न हटाने पर तय अंतराल पर दोबारा याद दिलाए", "Politely remind again until unplugged"), Prefs.REPEAT_REMINDER_ENABLED, null);
        addSliderRow(smartCard, tr("रिपीट अंतराल", "Repeat Interval"), Prefs.REPEAT_INTERVAL_MIN, 1, 15, 1, tr(" मिनट", " min"));
        addSwitchRow(smartCard, tr("साइलेंट मोड बाईपास", "Override Silent Mode"),
                tr("फोन साइलेंट/वाइब्रेट पर होने पर भी पूरा वॉल्यूम", "Ring at full volume even in Silent/Vibrate mode"), Prefs.OVERRIDE_SILENT_MODE, null);

        // Low Battery Card
        LinearLayout lowCard = addCard(col, dp(18), dp(16), dp(14));
        addCardHeader(lowCard, tr("लो बैटरी चार्जिंग अलर्ट", "Low Battery Charging Alert"),
                tr("तय न्यूनतम % पर पहुँचते ही चार्ज लगाने का विनम्र अलर्ट", "Respectful alert when battery is low"));
        addSwitchRow(lowCard, tr("लो बैटरी अलर्ट चालू रखें", "Enable Low Battery Alert"),
                tr("तय स्तर से नीचे आते ही वॉयस व नोटिफिकेशन", "Voice & notification below limit"),
                Prefs.LOW_BATTERY_ENABLED, () -> BatteryCheckReceiver.syncSchedule(this));
        addSliderRow(lowCard, tr("न्यूनतम बैटरी स्तर", "Low Battery Level"), Prefs.LOW_BATTERY_PERCENT, 5, 40, 1, "%");

        // Custom % Alerts Card
        LinearLayout customCard = addCard(col, dp(18), dp(16), dp(14));
        addCardHeader(customCard, tr("कस्टम प्रतिशत अलर्ट", "Custom % Alerts"),
                tr("10%, 50%, 60% या किसी भी स्तर पर अलर्ट", "Alerts at any custom battery %"));
        addSwitchRow(customCard, tr("कस्टम प्रतिशत अलर्ट चालू रखें", "Enable Custom % Alerts"),
                tr("नीचे चुने गए सभी % स्तरों पर अलर्ट", "Trigger alerts at levels below"), Prefs.CUSTOM_ALERTS_ENABLED, null);

        customAlertsGroup = new ChipGroup(this);
        customAlertsGroup.setChipSpacingHorizontal(dp(6));
        customCard.addView(customAlertsGroup);
        renderCustomAlertChips();

        MaterialButton addCustomBtn = makePillOutlinedButton(tr("+ नया कस्टम % जोड़ें", "+ Add Custom % Level"));
        addCustomBtn.setOnClickListener(v -> showAddCustomAlertDialog());
        customCard.addView(addCustomBtn);

        // Voice, Vibration & Timers Card
        LinearLayout expCard = addCard(col, dp(18), dp(16), dp(16));
        addCardHeader(expCard, tr("वॉयस, वाइब्रेशन और टाइमर", "Voice, Vibration & Timers"),
                tr("आदरपूर्ण हिंदी अलर्ट, फ्लैश और स्नूज़", "Polite Hindi voice, flashlight & timers"));
        addSwitchRow(expCard, tr("सम्मानजनक वॉयस अनाउंसमेंट", "Respectful Voice Alerts"),
                tr("अलार्म के साथ विनम्र हिंदी/अंग्रेज़ी में बोलकर बताए", "Polite spoken alerts for all events"), Prefs.VOICE_ANNOUNCE_ENABLED, null);
        addSwitchRow(expCard, tr("चार्जर जोड़ने/हटाने पर वॉयस", "Plug / Unplug Voice Greeting"),
                tr("चार्जर जुड़ने पर 'नमस्ते' व ETA और हटाने पर सूचना", "Polite greeting with ETA on connect/disconnect"), Prefs.PLUG_VOICE_ENABLED, null);
        addSwitchRow(expCard, tr("वाइब्रेशन", "Vibration"),
                tr("अलार्म के साथ वाइब्रेट करे", "Vibrate during alarm"), Prefs.VIBRATE_ENABLED, null);
        addSwitchRow(expCard, tr("फ्लैशलाइट ब्लिंक", "Flashlight Blink"),
                tr("अलार्म के समय कैमरा फ्लैश ब्लिंक करे", "Blink camera torch on alarm"), Prefs.FLASHLIGHT_ENABLED, null);
        addSliderRow(expCard, tr("ऑटो-स्टॉप टाइमर", "Auto-Stop"), Prefs.AUTO_STOP_SECONDS, 15, 300, 15, "s");
        addSliderRow(expCard, tr("स्नूज़ समय", "Snooze"), Prefs.SNOOZE_MINUTES, 1, 30, 1, tr(" मिनट", " min"));

        return sv;
    }

    // TAB 3: Auto & Safe
    private View buildSafetyTab() {
        ScrollView sv = new ScrollView(this);
        sv.setClipToPadding(false);
        LinearLayout col = new LinearLayout(this);
        col.setOrientation(LinearLayout.VERTICAL);
        col.setPadding(dp(16), dp(6), dp(16), dp(56));
        sv.addView(col);

        LinearLayout autoCard = addCard(col, dp(18), dp(16), dp(14));
        addCardHeader(autoCard, tr("ज़ीरो-रैम और ऑटो कंट्रोल", "Zero-RAM & Auto Controls"),
                tr("चार्जर लगते ही चालू, हटते ही बंद — 0 बैकग्राउंड RAM", "Starts on plug-in, shuts down on unplug"));

        ramStatusText = new TextView(this);
        ramStatusText.setTextSize(12.5f);
        ramStatusText.setPadding(dp(14), dp(9), dp(14), dp(9));
        GradientDrawable rbg = new GradientDrawable();
        rbg.setColor(0x1A10B981);
        rbg.setCornerRadius(dp(16));
        ramStatusText.setBackground(rbg);
        autoCard.addView(ramStatusText);

        addSwitchRow(autoCard, tr("चार्जर लगते ही ऑटो-ओपन", "Auto-Open on Plug-in"),
                tr("चार्जर कनेक्ट होते ही ऐप स्क्रीन खुले", "Open app automatically when plugged in"), Prefs.AUTO_OPEN_ON_PLUG, null);
        addSwitchRow(autoCard, tr("चार्जर हटाते ही ऑटो-बंद", "Auto-Close on Unplug"),
                tr("अनप्लग होते ही ऐप और सर्विस पूरी तरह बंद", "Close app & service immediately on unplug"), Prefs.AUTO_CLOSE_ON_UNPLUG, null);
        addSwitchRow(autoCard, tr("ऑटो बैकग्राउंड टास्क कंट्रोल", "Auto Background Task Control"),
                tr("चार्जर जुड़ते ही अनावश्यक बैकग्राउंड प्रोसेस बंद करे", "Clean background tasks on plug-in"), Prefs.AUTO_BG_CLEAN_ENABLED, null);
        addSwitchRow(autoCard, tr("फास्ट चार्जिंग डिटेक्टर", "Fast Charging Detector"),
                tr("डैशबोर्ड पर Fast / Slow चार्जिंग की लाइव पहचान", "Show live Fast / Slow detector banner"),
                Prefs.FAST_CHARGE_DETECTOR_ENABLED, this::refreshStats);
        addSwitchRow(autoCard, tr("स्टैंडबाय ड्रेन अलर्ट", "Standby Drain Alert"),
                tr("स्क्रीन बंद होने पर बैटरी तेज़ी से घटे तो तुरंत अलर्ट", "Alert on abnormal screen-off drain"),
                Prefs.STANDBY_DRAIN_ENABLED, () -> BatteryCheckReceiver.syncSchedule(this));

        overlayBtn = makePillOutlinedButton(tr("ऑटो-ओपन परमिशन चालू करें", "Enable Auto-Open Permission"));
        overlayBtn.setOnClickListener(v -> openOverlaySettings());
        autoCard.addView(overlayBtn);

        battOptBtn = makePillOutlinedButton(tr("बैटरी ऑप्टिमाइज़ेशन बंद करें", "Disable Battery Optimization"));
        battOptBtn.setOnClickListener(v -> openBatterySettings());
        autoCard.addView(battOptBtn);

        LinearLayout schedCard = addCard(col, dp(18), dp(16), dp(14));
        addCardHeader(schedCard, tr("स्मार्ट चार्जिंग शेड्यूलर", "Smart Charging Scheduler"),
                tr("अपनी रोज़ाना दिनचर्या के अनुसार चार्जिंग समय तय करें", "Schedule charging target for your daily routine"));
        addSwitchRow(schedCard, tr("स्मार्ट शेड्यूलर चालू रखें", "Enable Smart Scheduler"),
                tr("तय समय पर अपने-आप शेड्यूल्ड टारगेट % लागू होगा", "Auto-apply scheduled target during set hours"),
                Prefs.SCHEDULER_ENABLED, this::updateScheduleSummary);

        schedSummaryText = new TextView(this);
        schedSummaryText.setTextSize(12.5f);
        schedSummaryText.setTextColor(accentPrimary);
        schedSummaryText.setPadding(0, dp(4), 0, dp(4));
        updateScheduleSummary();
        schedCard.addView(schedSummaryText);

        MaterialButton editSchedBtn = makePillOutlinedButton(tr("📅 शेड्यूल समय और % बदलें", "📅 Edit Schedule Hours & Target"));
        editSchedBtn.setOnClickListener(v -> showSchedulerDialog());
        schedCard.addView(editSchedBtn);

        LinearLayout safeCard = addCard(col, dp(18), dp(16), dp(14));
        addCardHeader(safeCard, tr("सुरक्षा और ओवरहीट गार्ड", "Security & Thermal Guard"),
                tr("मोशन सेंसर, एंटी-थेफ्ट PIN और नाइट प्रोटेक्शन", "Motion guard, anti-theft PIN & overheat protection"));
        addSwitchRow(safeCard, tr("मोशन सेंसर अलार्म (PIN लॉक)", "Motion Sensor Alarm (PIN)"),
                tr("चार्जर लगे होने पर भी फोन हिलाने पर अलार्म बजे", "Rings with PIN lock if phone is moved"), Prefs.MOTION_ALARM_ENABLED, null);
        addSwitchRow(safeCard, tr("एंटी-थेफ्ट चार्जर गार्ड (PIN लॉक)", "Anti-Theft Unplug Guard (PIN)"),
                tr("चार्जर निकलते ही PIN-लॉक अलार्म बजे", "Rings with PIN lock on unplug"), Prefs.ANTITHEFT_ENABLED, null);

        MaterialButton pinBtn = makePillOutlinedButton(tr("सुरक्षा PIN बदलें (डिफ़ॉल्ट: 1234)", "Change Security PIN (Default: 1234)"));
        pinBtn.setOnClickListener(v -> showPinDialog());
        safeCard.addView(pinBtn);

        addSwitchRow(safeCard, tr("स्मार्ट नाइट लिमिट (80% सुरक्षा)", "Smart Overnight Limit (80%)"),
                tr("रात 10 PM – 7 AM में 80% पर सुरक्षा अलर्ट", "Protects battery overnight at 80% cap"), Prefs.SMART_NIGHT_LIMIT, null);
        addSwitchRow(safeCard, tr("ओवरहीट चेतावनी", "Overheat Warning"),
                tr("बैटरी ज़्यादा गरम होने पर अलार्म", "Alert when battery gets too hot"), Prefs.TEMP_WARNING_ENABLED, null);
        addSliderRow(safeCard, tr("तापमान सीमा", "Temp Limit"), Prefs.TEMP_WARNING_LEVEL, 35, 60, 1, "°C");

        LinearLayout capCard = addCard(col, dp(18), dp(16), dp(12));
        addCardHeader(capCard, tr("बैटरी डायग्नोस्टिक्स", "Battery Diagnostics"),
                tr("हार्डवेयर से अनुमानित क्षमता", "Hardware capacity readout"));
        capacityText = new TextView(this);
        capacityText.setTextSize(13.5f);
        capacityText.setTextColor(textPrimary);
        capCard.addView(capacityText);

        return sv;
    }

    // TAB 4: History, Weekly Battery Health Chart + Smart Suggestions Panel
    private View buildHistoryTab() {
        ScrollView sv = new ScrollView(this);
        sv.setClipToPadding(false);
        LinearLayout col = new LinearLayout(this);
        col.setOrientation(LinearLayout.VERTICAL);
        col.setPadding(dp(16), dp(6), dp(16), dp(56));
        sv.addView(col);

        LinearLayout kpiRow = new LinearLayout(this);
        kpiRow.setOrientation(LinearLayout.HORIZONTAL);
        LinearLayout.LayoutParams klp = new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT);
        klp.bottomMargin = dp(14);
        kpiRow.setLayoutParams(klp);

        kpiSessions = new TextView(this);
        kpiGain = new TextView(this);
        kpiAvgTime = new TextView(this);
        kpiRow.addView(makeKpi(tr("कुल सेशन", "SESSIONS"), kpiSessions, dp(4), 0));
        kpiRow.addView(makeKpi(tr("औसत गेन", "AVG GAIN"), kpiGain, dp(4), dp(4)));
        kpiRow.addView(makeKpi(tr("औसत समय", "AVG TIME"), kpiAvgTime, 0, dp(4)));
        col.addView(kpiRow);

        LinearLayout chartCard = addCard(col, dp(18), dp(16), dp(14));
        addCardHeader(chartCard, tr("साप्ताहिक बैटरी हेल्थ चार्ट", "Weekly Battery Health Chart"),
                tr("पिछले 7 दिनों/सेशन का बैटरी स्वास्थ्य स्कोर", "Battery health score trend across recent sessions"));
        healthChartView = new HealthChartView(this);
        healthChartView.setDarkTheme(isDark);
        chartCard.addView(healthChartView);

        LinearLayout adviceCard = addCard(col, dp(18), dp(16), dp(14));
        addCardHeader(adviceCard, tr("💡 स्मार्ट सुझाव पैनल", "💡 Smart Suggestions"),
                tr("आपकी पिछली चार्जिंग आदतों का विश्लेषण", "Personalized insights from your charging history"));
        adviceText = new TextView(this);
        adviceText.setTextSize(13);
        adviceText.setTextColor(textPrimary);
        adviceText.setLineSpacing(dp(3), 1f);
        adviceCard.addView(adviceText);

        LinearLayout histCard = addCard(col, dp(18), dp(16), dp(12));
        LinearLayout histHead = new LinearLayout(this);
        histHead.setOrientation(LinearLayout.HORIZONTAL);
        histHead.setGravity(Gravity.CENTER_VERTICAL);

        TextView hTitle = new TextView(this);
        hTitle.setText(tr("पिछले चार्जिंग सेशन", "Recent Sessions"));
        hTitle.setTextSize(16);
        hTitle.setTypeface(Typeface.DEFAULT_BOLD);
        hTitle.setTextColor(textPrimary);
        histHead.addView(hTitle, new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f));

        MaterialButton clearBtn = new MaterialButton(this, null, com.google.android.material.R.attr.borderlessButtonStyle);
        clearBtn.setText(tr("क्लियर", "Clear"));
        clearBtn.setTextColor(ACCENT_RED);
        clearBtn.setOnClickListener(v -> {
            new ChargeHistoryStore(this).clear();
            renderHistory();
        });
        histHead.addView(clearBtn);
        histCard.addView(histHead);

        historyContainer = new LinearLayout(this);
        historyContainer.setOrientation(LinearLayout.VERTICAL);
        histCard.addView(historyContainer);
        renderHistory();

        return sv;
    }

    // TAB 5: Settings + Dedicated Advanced TTS Voice Settings + Material You Dynamic Color
    private View buildSettingsTab() {
        ScrollView sv = new ScrollView(this);
        sv.setClipToPadding(false);
        LinearLayout col = new LinearLayout(this);
        col.setOrientation(LinearLayout.VERTICAL);
        col.setPadding(dp(16), dp(6), dp(16), dp(56));
        sv.addView(col);

        // 1. Material You Appearance & Language Card
        LinearLayout appearCard = addCard(col, dp(18), dp(16), dp(14));
        addCardHeader(appearCard, tr("Material You थीम और भाषा", "Material You Theme & Language"),
                tr("Dynamic Color, डार्क/लाइट मोड और भाषा चुनें", "Wallpaper colors, Dark/Light mode & language"));

        LinearLayout langRow = new LinearLayout(this);
        langRow.setOrientation(LinearLayout.HORIZONTAL);
        MaterialButton hiBtn = makePillOutlinedButton("हिंदी (Hindi)");
        hiBtn.setTextColor(isHi ? accentPrimary : textPrimary);
        hiBtn.setOnClickListener(v -> {
            prefs.edit().putString(Prefs.APP_LANG, "hi").apply();
            recreate();
        });
        LinearLayout.LayoutParams l1 = new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f);
        l1.rightMargin = dp(6);
        langRow.addView(hiBtn, l1);

        MaterialButton enBtn = makePillOutlinedButton("English");
        enBtn.setTextColor(!isHi ? accentPrimary : textPrimary);
        enBtn.setOnClickListener(v -> {
            prefs.edit().putString(Prefs.APP_LANG, "en").apply();
            recreate();
        });
        LinearLayout.LayoutParams l2 = new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f);
        l2.leftMargin = dp(6);
        langRow.addView(enBtn, l2);
        appearCard.addView(langRow);

        addSwitchRow(appearCard, tr("डार्क मोड", "Dark Mode"),
                tr("बंद करने पर क्लीन लाइट मोड चालू होगा", "Turn off for Light Mode"),
                Prefs.DARK_MODE, this::recreate);
        addSwitchRow(appearCard, tr("Dynamic Color (Material You)", "Dynamic Color (Material You)"),
                tr("Android 12+ पर वॉलपेपर के अनुसार ऐप के रंग बदलें", "Adapt app colors to wallpaper on Android 12+"),
                Prefs.DYNAMIC_COLOR_ENABLED, this::recreate);

        // 2. Dedicated Advanced Voice Settings (TTS) Card
        LinearLayout ttsCard = addCard(col, dp(18), dp(16), dp(14));
        addCardHeader(ttsCard, tr("🎙 वॉयस सेटिंग्स (TTS)", "🎙 Voice Settings (TTS)"),
                tr("आवाज़ का चुनाव, स्पीड, पिच और फोर्स स्पीकर", "Voice picker, speed, pitch, test & force speaker"));

        voiceLabel = new TextView(this);
        voiceLabel.setTextSize(12.5f);
        voiceLabel.setTextColor(textSub);
        updateVoiceLabel();
        ttsCard.addView(voiceLabel);

        MaterialButton pickVoiceBtn = makePillOutlinedButton(tr("🗣 आवाज़ का चुनाव (पुरुष / महिला)", "🗣 Choose Voice (Male / Female)"));
        pickVoiceBtn.setOnClickListener(v -> showVoicePickerDialog());
        ttsCard.addView(pickVoiceBtn);

        addSliderRow(ttsCard, tr("आवाज़ की गति (Speed)", "Voice Speed"), Prefs.TTS_SPEED_PCT, 50, 200, 10, "%");
        addSliderRow(ttsCard, tr("पिच / टोन (Pitch)", "Voice Pitch"), Prefs.TTS_PITCH_PCT, 50, 200, 10, "%");

        addSwitchRow(ttsCard, tr("फोर्स स्पीकर (Force Speaker)", "Force Speaker"),
                tr("ब्लूटूथ/ईयरफोन जुड़े होने पर भी मेन स्पीकर पर बजे", "Play on main loudspeaker even if headphones connected"),
                Prefs.FORCE_SPEAKER_ENABLED, null);

        MaterialButton testVoiceBtn = new MaterialButton(this);
        testVoiceBtn.setText(tr("🔊 सुनकर जांचें (Test Voice)", "🔊 Test Voice"));
        testVoiceBtn.setCornerRadius(dp(28));
        testVoiceBtn.setBackgroundTintList(ColorStateList.valueOf(primaryContainer));
        testVoiceBtn.setTextColor(onPrimaryContainer);
        LinearLayout.LayoutParams tvlp = new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT);
        tvlp.topMargin = dp(8);
        testVoiceBtn.setOnClickListener(v -> VoiceAnnouncer.speakForce(this, VoiceAnnouncer.testVoiceSample(this)));
        ttsCard.addView(testVoiceBtn, tvlp);

        // 3. Sound & Notification Customization Card
        LinearLayout custCard = addCard(col, dp(18), dp(16), dp(12));
        addCardHeader(custCard, tr("कस्टमाइज़ेशन", "Customization"),
                tr("डिफ़ॉल्ट अलार्म टोन, वाइब्रेशन पैटर्न और नोटिफिकेशन", "Default tone, vibration pattern & notifications"));

        ringtoneLabel = new TextView(this);
        ringtoneLabel.setTextSize(12.5f);
        ringtoneLabel.setTextColor(textSub);
        updateRingtoneLabel();
        custCard.addView(ringtoneLabel);

        MaterialButton pickTone = makePillOutlinedButton(tr("🎵 डिफ़ॉल्ट अलार्म टोन चुनें", "🎵 Pick Default Alarm Tone"));
        pickTone.setOnClickListener(v -> pickRingtone());
        custCard.addView(pickTone);

        vibPatternLabel = new TextView(this);
        vibPatternLabel.setTextSize(12.5f);
        vibPatternLabel.setTextColor(textSub);
        vibPatternLabel.setPadding(0, dp(12), 0, 0);
        updateVibLabel();
        custCard.addView(vibPatternLabel);

        MaterialButton vibBtn = makePillOutlinedButton(tr("📳 वाइब्रेशन पैटर्न बदलें", "📳 Change Vibration Pattern"));
        vibBtn.setOnClickListener(v -> showVibPatternDialog());
        custCard.addView(vibBtn);

        MaterialButton notifBtn = makePillOutlinedButton(tr("🔔 नोटिफिकेशन कंट्रोल खोलें", "🔔 Open Notification Controls"));
        notifBtn.setOnClickListener(v -> openNotificationSettings());
        custCard.addView(notifBtn);

        return sv;
    }

    private void showVoicePickerDialog() {
        Toast.makeText(this, tr("उपलब्ध आवाज़ें लोड हो रही हैं...", "Loading available voices..."), Toast.LENGTH_SHORT).show();
        voiceQueryTts = new TextToSpeech(this, status -> {
            if (status != TextToSpeech.SUCCESS || voiceQueryTts == null) {
                Toast.makeText(this, tr("TTS इंजन उपलब्ध नहीं है", "TTS engine unavailable"), Toast.LENGTH_SHORT).show();
                return;
            }
            List<String> names = new ArrayList<>();
            List<String> labels = new ArrayList<>();
            names.add("");
            labels.add(tr("सिस्टम डिफ़ॉल्ट हिंदी आवाज़", "System Default Voice"));

            try {
                Set<Voice> voices = voiceQueryTts.getVoices();
                if (voices != null) {
                    int idx = 1;
                    for (Voice v : voices) {
                        if (v.getLocale() != null && "hi".equalsIgnoreCase(v.getLocale().getLanguage())) {
                            names.add(v.getName());
                            String tag = v.getName().toLowerCase(Locale.US);
                            String hint = tag.contains("male") && !tag.contains("female") ? " (पुरुष)"
                                    : (tag.contains("female") ? " (महिला)" : "");
                            labels.add(tr("हिंदी आवाज़ #", "Hindi Voice #") + idx + hint + " [" + v.getName() + "]");
                            idx++;
                        }
                    }
                    if (idx == 1) {
                        for (Voice v : voices) {
                            if (v.getLocale() != null && "en".equalsIgnoreCase(v.getLocale().getLanguage()) && idx <= 8) {
                                names.add(v.getName());
                                labels.add("English #" + idx + " [" + v.getName() + "]");
                                idx++;
                            }
                        }
                    }
                }
            } catch (Exception ignored) {}

            String saved = prefs.getString(Prefs.TTS_VOICE_NAME, "");
            int checked = Math.max(0, names.indexOf(saved));
            runOnUiThread(() -> new AlertDialog.Builder(this)
                    .setTitle(tr("आवाज़ का चुनाव करें", "Choose TTS Voice"))
                    .setSingleChoiceItems(labels.toArray(new String[0]), checked, (d, which) -> {
                        prefs.edit().putString(Prefs.TTS_VOICE_NAME, names.get(which)).apply();
                        updateVoiceLabel();
                        d.dismiss();
                        VoiceAnnouncer.speakForce(this, VoiceAnnouncer.testVoiceSample(this));
                    })
                    .setNegativeButton(tr("बंद करें", "Close"), null)
                    .show());
        });
    }

    private void updateVoiceLabel() {
        if (voiceLabel == null) return;
        String saved = prefs.getString(Prefs.TTS_VOICE_NAME, "");
        voiceLabel.setText(tr("चुनी हुई आवाज़: ", "Selected Voice: ")
                + (saved == null || saved.isEmpty() ? tr("सिस्टम डिफ़ॉल्ट", "System Default") : saved));
    }

    private void showSchedulerDialog() {
        String[] presets = isHi
                ? new String[]{
                    "नाइट सेफ रूटीन (22:00 – 07:00 → 80%)",
                    "सुबह ऑफिस रूटीन (06:00 – 09:00 → 90%)",
                    "दिन का संतुलित रूटीन (09:00 – 21:00 → 85%)",
                    "फुल ट्रैवल रूटीन (05:00 – 08:00 → 100%)"
                }
                : new String[]{
                    "Night Safe Routine (22:00 – 07:00 → 80%)",
                    "Morning Office Routine (06:00 – 09:00 → 90%)",
                    "Day Balanced Routine (09:00 – 21:00 → 85%)",
                    "Travel Full Routine (05:00 – 08:00 → 100%)"
                };
        new AlertDialog.Builder(this)
                .setTitle(tr("चार्जिंग शेड्यूल चुनें", "Choose Charging Schedule"))
                .setItems(presets, (d, which) -> {
                    int s = 22, e = 7, t = 80;
                    if (which == 1) { s = 6; e = 9; t = 90; }
                    else if (which == 2) { s = 9; e = 21; t = 85; }
                    else if (which == 3) { s = 5; e = 8; t = 100; }
                    prefs.edit()
                            .putBoolean(Prefs.SCHEDULER_ENABLED, true)
                            .putInt(Prefs.SCHED_START_HOUR, s)
                            .putInt(Prefs.SCHED_END_HOUR, e)
                            .putInt(Prefs.SCHED_TARGET_PERCENT, t)
                            .apply();
                    updateScheduleSummary();
                    Toast.makeText(this, tr("शेड्यूल सेव हो गया", "Schedule saved"), Toast.LENGTH_SHORT).show();
                })
                .show();
    }

    private void updateScheduleSummary() {
        if (schedSummaryText == null) return;
        boolean on = prefs.getBoolean(Prefs.SCHEDULER_ENABLED, false);
        int s = prefs.getInt(Prefs.SCHED_START_HOUR, 22);
        int e = prefs.getInt(Prefs.SCHED_END_HOUR, 7);
        int t = prefs.getInt(Prefs.SCHED_TARGET_PERCENT, 80);
        String window = String.format(Locale.US, "%02d:00 – %02d:00 → %d%%", s, e, t);
        schedSummaryText.setText(on
                ? (tr("सक्रिय शेड्यूल: ", "Active Schedule: ") + window)
                : (tr("शेड्यूल बंद है (", "Schedule Off (") + window + ")"));
    }

    private void renderCustomAlertChips() {
        customAlertsGroup.removeAllViews();
        List<Integer> levels = Prefs.getCustomAlertLevels(this);
        for (int lvl : levels) {
            Chip chip = new Chip(this);
            chip.setText(lvl + "%  ✕");
            chip.setTextSize(12.5f);
            chip.setChipBackgroundColor(ColorStateList.valueOf(bgTile));
            chip.setChipStrokeColor(ColorStateList.valueOf(accentPrimary));
            chip.setChipStrokeWidth(dp(1));
            chip.setTextColor(textPrimary);
            chip.setOnClickListener(v -> {
                List<Integer> cur = Prefs.getCustomAlertLevels(this);
                cur.remove(Integer.valueOf(lvl));
                Prefs.setCustomAlertLevels(this, cur);
                renderCustomAlertChips();
            });
            customAlertsGroup.addView(chip);
        }
    }

    private void showAddCustomAlertDialog() {
        EditText input = new EditText(this);
        input.setInputType(InputType.TYPE_CLASS_NUMBER);
        input.setHint(tr("उदाहरण: 50 या 60", "Example: 50 or 60"));
        new AlertDialog.Builder(this)
                .setTitle(tr("नया कस्टम % अलर्ट जोड़ें", "Add Custom % Alert"))
                .setMessage(tr("5 से 99 के बीच कोई भी बैटरी प्रतिशत डालें:", "Enter any battery percentage between 5 and 99:"))
                .setView(input)
                .setPositiveButton(tr("जोड़ें", "Add"), (d, w) -> {
                    try {
                        int val = Integer.parseInt(input.getText().toString().trim());
                        if (val >= 5 && val <= 99) {
                            List<Integer> cur = Prefs.getCustomAlertLevels(this);
                            if (!cur.contains(val)) {
                                cur.add(val);
                                Prefs.setCustomAlertLevels(this, cur);
                                renderCustomAlertChips();
                            }
                        } else {
                            Toast.makeText(this, tr("5 से 99 के बीच संख्या डालें", "Enter a number between 5 and 99"), Toast.LENGTH_SHORT).show();
                        }
                    } catch (Exception ignored) {}
                })
                .setNegativeButton(tr("रद्द करें", "Cancel"), null)
                .show();
    }

    private void showVibPatternDialog() {
        String[] names = isHi
                ? new String[]{"तेज़ पल्स (Strong)", "SOS पैटर्न", "हल्का (Gentle)", "रैपिड (Rapid)"}
                : new String[]{"Strong Pulse", "SOS Pattern", "Gentle", "Rapid"};
        int cur = prefs.getInt(Prefs.VIBRATION_PATTERN, 0);
        new AlertDialog.Builder(this)
                .setTitle(tr("वाइब्रेशन पैटर्न चुनें", "Select Vibration Pattern"))
                .setSingleChoiceItems(names, cur, (d, which) -> {
                    prefs.edit().putInt(Prefs.VIBRATION_PATTERN, which).apply();
                    updateVibLabel();
                    d.dismiss();
                })
                .show();
    }

    private void updateVibLabel() {
        if (vibPatternLabel == null) return;
        String[] names = isHi
                ? new String[]{"तेज़ पल्स (Strong)", "SOS पैटर्न", "हल्का (Gentle)", "रैपिड (Rapid)"}
                : new String[]{"Strong Pulse", "SOS Pattern", "Gentle", "Rapid"};
        int idx = clamp(prefs.getInt(Prefs.VIBRATION_PATTERN, 0), 0, 3);
        vibPatternLabel.setText(tr("वाइब्रेशन पैटर्न: ", "Vibration Pattern: ") + names[idx]);
    }

    private View makeKpi(String label, TextView val, int rm, int lm) {
        LinearLayout box = new LinearLayout(this);
        box.setOrientation(LinearLayout.VERTICAL);
        box.setGravity(Gravity.CENTER);
        box.setPadding(dp(8), dp(14), dp(8), dp(14));
        GradientDrawable bg = new GradientDrawable();
        bg.setColor(bgCard);
        bg.setCornerRadius(dp(22));
        bg.setStroke(dp(1), strokeClr);
        box.setBackground(bg);

        LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f);
        lp.rightMargin = rm;
        lp.leftMargin = lm;
        box.setLayoutParams(lp);

        val.setText("0");
        val.setTextSize(19);
        val.setTypeface(Typeface.DEFAULT_BOLD);
        val.setTextColor(accentPrimary);
        box.addView(val);

        TextView l = new TextView(this);
        l.setText(label);
        l.setTextSize(10.5f);
        l.setTextColor(textSub);
        box.addView(l);
        return box;
    }

    private LinearLayout addCard(LinearLayout parent, int padH, int padV, int bottomMargin) {
        MaterialCardView card = new MaterialCardView(this);
        card.setCardBackgroundColor(bgCard);
        card.setStrokeColor(strokeClr);
        card.setStrokeWidth(dp(1));
        card.setRadius(dp(26)); // Material 3 expressive rounded corners (26dp)
        card.setCardElevation(0);

        LinearLayout.LayoutParams clp = new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT);
        clp.bottomMargin = bottomMargin;
        card.setLayoutParams(clp);

        LinearLayout inner = new LinearLayout(this);
        inner.setOrientation(LinearLayout.VERTICAL);
        inner.setPadding(padH, padV, padH, padV);
        card.addView(inner);
        parent.addView(card);
        return inner;
    }

    private void addCardHeader(LinearLayout parent, String title, String sub) {
        TextView t = new TextView(this);
        t.setText(title);
        t.setTextSize(17.5f);
        t.setTypeface(Typeface.DEFAULT_BOLD);
        t.setTextColor(textPrimary);
        parent.addView(t);

        TextView s = new TextView(this);
        s.setText(sub);
        s.setTextSize(12);
        s.setTextColor(textSub);
        s.setPadding(0, dp(2), 0, dp(8));
        parent.addView(s);
    }

    private View makeTile(String label, TextView valTv, TextView subTv, int rightMargin, int leftMargin) {
        LinearLayout box = new LinearLayout(this);
        box.setOrientation(LinearLayout.VERTICAL);
        box.setPadding(dp(14), dp(9), dp(14), dp(9));
        GradientDrawable bg = new GradientDrawable();
        bg.setColor(bgCard);
        bg.setCornerRadius(dp(22));
        bg.setStroke(dp(1), strokeClr);
        box.setBackground(bg);

        LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f);
        lp.rightMargin = rightMargin;
        lp.leftMargin = leftMargin;
        box.setLayoutParams(lp);

        TextView lbl = new TextView(this);
        lbl.setText(label);
        lbl.setTextSize(10);
        lbl.setTypeface(Typeface.DEFAULT_BOLD);
        lbl.setTextColor(textSub);
        box.addView(lbl);

        valTv.setText("--");
        valTv.setTextSize(16);
        valTv.setTypeface(Typeface.DEFAULT_BOLD);
        valTv.setTextColor(textPrimary);
        valTv.setPadding(0, dp(2), 0, dp(1));
        box.addView(valTv);

        subTv.setText("");
        subTv.setTextSize(11);
        subTv.setTextColor(accentPrimary);
        box.addView(subTv);
        return box;
    }

    private void addSwitchRow(LinearLayout parent, String title, String sub, String key, Runnable onToggle) {
        LinearLayout row = new LinearLayout(this);
        row.setOrientation(LinearLayout.HORIZONTAL);
        row.setGravity(Gravity.CENTER_VERTICAL);
        row.setPadding(0, dp(7), 0, dp(7));

        LinearLayout textCol = new LinearLayout(this);
        textCol.setOrientation(LinearLayout.VERTICAL);
        LinearLayout.LayoutParams tlp = new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f);
        tlp.rightMargin = dp(10);
        textCol.setLayoutParams(tlp);

        TextView t = new TextView(this);
        t.setText(title);
        t.setTextSize(14.5f);
        t.setTypeface(Typeface.DEFAULT_BOLD);
        t.setTextColor(textPrimary);
        textCol.addView(t);

        TextView s = new TextView(this);
        s.setText(sub);
        s.setTextSize(11.5f);
        s.setTextColor(textSub);
        textCol.addView(s);
        row.addView(textCol);

        MaterialSwitch sw = new MaterialSwitch(this);
        sw.setChecked(prefs.getBoolean(key, false));
        sw.setOnCheckedChangeListener((b, checked) -> {
            prefs.edit().putBoolean(key, checked).apply();
            if (onToggle != null) onToggle.run();
        });
        row.addView(sw);
        parent.addView(row);
    }

    private interface IntConsumer { void accept(int v); }

    private Slider createSlider(int min, int max, int step, int current, IntConsumer onChange) {
        int clamped = clamp(current, min, max);
        int snapped = min + ((clamped - min) / step) * step;
        Slider slider = new Slider(this);
        slider.setValueFrom(min);
        slider.setValueTo(max);
        slider.setStepSize(step);
        slider.setValue(snapped);
        slider.setTrackActiveTintList(ColorStateList.valueOf(accentPrimary));
        slider.setTrackInactiveTintList(ColorStateList.valueOf(strokeClr));
        slider.setThumbTintList(ColorStateList.valueOf(accentPrimary));
        slider.addOnChangeListener((s, value, fromUser) -> onChange.accept(Math.round(value)));
        return slider;
    }

    private void addSliderRow(LinearLayout parent, String label, String key, int min, int max, int step, String suffix) {
        int cur = clamp(prefs.getInt(key, min), min, max);
        TextView tv = new TextView(this);
        tv.setText(label + ": " + cur + suffix);
        tv.setTextSize(13.5f);
        tv.setTextColor(accentPrimary);
        tv.setPadding(0, dp(4), 0, 0);
        parent.addView(tv);

        parent.addView(createSlider(min, max, step, cur, val -> {
            tv.setText(label + ": " + val + suffix);
            prefs.edit().putInt(key, val).apply();
        }));
    }

    private MaterialButton makePillOutlinedButton(String text) {
        MaterialButton b = new MaterialButton(this, null, com.google.android.material.R.attr.materialButtonOutlinedStyle);
        b.setText(text);
        b.setTextSize(13);
        b.setCornerRadius(dp(28)); // Material 3 Pill-shaped button
        b.setTextColor(textPrimary);
        b.setStrokeColor(ColorStateList.valueOf(strokeClr));
        LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT);
        lp.topMargin = dp(6);
        b.setLayoutParams(lp);
        return b;
    }

    private void showPinDialog() {
        EditText input = new EditText(this);
        input.setInputType(InputType.TYPE_CLASS_NUMBER | InputType.TYPE_NUMBER_VARIATION_PASSWORD);
        input.setHint("4-digit PIN");
        input.setText(prefs.getString(Prefs.ANTITHEFT_PIN, "1234"));
        new AlertDialog.Builder(this)
                .setTitle(tr("सुरक्षा PIN", "Security PIN"))
                .setMessage(tr("एंटी-थेफ्ट और मोशन अलार्म बंद करने के लिए 4+ अंकों का PIN डालें:",
                        "Set a 4+ digit PIN to unlock Anti-Theft & Motion alarms:"))
                .setView(input)
                .setPositiveButton(tr("सेव करें", "Save"), (d, w) -> {
                    String pin = input.getText().toString().trim();
                    if (pin.length() >= 4) {
                        prefs.edit().putString(Prefs.ANTITHEFT_PIN, pin).apply();
                        Toast.makeText(this, tr("PIN अपडेट हो गया", "PIN updated"), Toast.LENGTH_SHORT).show();
                    } else {
                        Toast.makeText(this, tr("कम से कम 4 अंक डालें", "Enter at least 4 digits"), Toast.LENGTH_SHORT).show();
                    }
                })
                .setNegativeButton(tr("रद्द करें", "Cancel"), null)
                .show();
    }

    private void pickRingtone() {
        Intent i = new Intent(RingtoneManager.ACTION_RINGTONE_PICKER);
        i.putExtra(RingtoneManager.EXTRA_RINGTONE_TYPE, RingtoneManager.TYPE_ALARM);
        i.putExtra(RingtoneManager.EXTRA_RINGTONE_TITLE, tr("अलार्म टोन चुनें", "Select Alarm Tone"));
        String cur = prefs.getString(Prefs.ALARM_RINGTONE_URI, "");
        if (!cur.isEmpty()) i.putExtra(RingtoneManager.EXTRA_RINGTONE_EXISTING_URI, Uri.parse(cur));
        ringtoneLauncher.launch(i);
    }

    private void updateRingtoneLabel() {
        if (ringtoneLabel == null) return;
        String cur = prefs.getString(Prefs.ALARM_RINGTONE_URI, "");
        String name = tr("सिस्टम डिफ़ॉल्ट अलार्म", "System Default Alarm");
        if (cur != null && !cur.isEmpty()) {
            try {
                Ringtone r = RingtoneManager.getRingtone(this, Uri.parse(cur));
                if (r != null) name = r.getTitle(this);
            } catch (Exception ignored) {}
        }
        ringtoneLabel.setText(tr("चुनी हुई टोन: ", "Selected Tone: ") + name);
    }

    private void renderHistory() {
        ChargeHistoryStore store = new ChargeHistoryStore(this);
        kpiSessions.setText(String.valueOf(store.count()));
        kpiGain.setText("+" + store.averageGain() + "%");
        kpiAvgTime.setText(store.averageMinutes() + "m");

        if (healthChartView != null) {
            healthChartView.setData(store.getHealthLabels(), store.getHealthScores());
        }
        if (adviceText != null) {
            adviceText.setText(store.generateSmartAdvice(this));
        }

        historyContainer.removeAllViews();
        List<String> items = store.formatted();
        if (items.isEmpty()) {
            TextView empty = new TextView(this);
            empty.setText(tr("अभी कोई सेशन नहीं है। चार्जर कनेक्ट और डिस्कनेक्ट करने पर सेशन अपने-आप सेव होंगे।",
                    "No sessions yet. Plug and unplug charger to log sessions."));
            empty.setTextSize(12.5f);
            empty.setTextColor(textSub);
            empty.setPadding(0, dp(8), 0, dp(4));
            historyContainer.addView(empty);
            return;
        }
        for (String item : items) {
            TextView row = new TextView(this);
            row.setText(item);
            row.setTextSize(12.5f);
            row.setTextColor(textPrimary);
            row.setPadding(dp(14), dp(11), dp(14), dp(11));
            GradientDrawable bg = new GradientDrawable();
            bg.setColor(bgTile);
            bg.setCornerRadius(dp(16));
            row.setBackground(bg);
            LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(
                    LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT);
            lp.bottomMargin = dp(6);
            historyContainer.addView(row, lp);
        }
    }

    @Override
    protected void onResume() {
        super.onResume();
        updatePermissionButtons();
        updateScheduleSummary();
        statsTicker = new Runnable() {
            @Override public void run() {
                refreshStats();
                handler.postDelayed(this, 2000);
            }
        };
        handler.post(statsTicker);
    }

    @Override
    protected void onPause() {
        super.onPause();
        handler.removeCallbacksAndMessages(null);
    }

    private String formatMins(int m) {
        if (m >= 60) {
            int h = m / 60, r = m % 60;
            return isHi ? (h + " घं " + r + " मि") : (h + "h " + r + "m");
        }
        return isHi ? ("~" + m + " मिनट") : ("~" + m + " min");
    }

    private void refreshStats() {
        BatteryInfo b = BatteryInfo.read(this);
        int target = Prefs.effectiveTargetPercent(this);
        int etaTarget = b.estimatedMinutesToTarget(target);
        int etaFull = b.estimatedMinutesToTarget(100);

        String schedTag = Prefs.isInScheduleWindow(this) ? " 📅" : "";
        String sub = b.charging ? (tr("टारगेट: ", "Target: ") + target + "%" + schedTag) : tr("ज़ीरो-रैम आइडल मोड", "Zero-RAM Idle");
        gaugeView.update(b.percent, target, b.charging, sub);

        // Update Dual ETA Pills (Target % AND 100% Full!)
        etaTargetLbl.setText(tr("टारगेट (" + target + "%) तक", "To Target (" + target + "%)"));
        if (!b.charging) {
            etaTargetVal.setText(tr("चार्जर जोड़ें", "Plug In"));
        } else if (b.percent >= target) {
            etaTargetVal.setText(tr("✓ पूरा हो गया", "✓ Reached"));
        } else {
            etaTargetVal.setText(etaTarget > 0 ? formatMins(etaTarget) : tr("गणना जारी...", "Calculating..."));
        }

        etaFullLbl.setText(tr("फुल (100%) तक", "To Full (100%)"));
        if (!b.charging) {
            etaFullVal.setText("--");
        } else if (b.percent >= 100) {
            etaFullVal.setText(tr("✓ 100% फुल", "✓ 100% Full"));
        } else {
            etaFullVal.setText(etaFull > 0 ? formatMins(etaFull) : tr("गणना जारी...", "Calculating..."));
        }

        // Fast Charging Detector Live Banner
        if (speedBanner != null) {
            if (prefs.getBoolean(Prefs.FAST_CHARGE_DETECTOR_ENABLED, true)) {
                speedBanner.setVisibility(View.VISIBLE);
                GradientDrawable sbg = new GradientDrawable();
                sbg.setCornerRadius(dp(20));
                if (!b.charging) {
                    sbg.setColor(bgTile);
                    sbg.setStroke(dp(1), strokeClr);
                    speedBanner.setText(tr("⚡ फास्ट चार्जिंग डिटेक्टर तैयार — चार्जर जोड़ें", "⚡ Fast Charging Detector Ready"));
                    speedBanner.setTextColor(textSub);
                } else if (b.wattageW >= 25.0) {
                    sbg.setColor(0x2610B981);
                    sbg.setStroke(dp(1), ACCENT_GREEN);
                    speedBanner.setText(tr("⚡ सुपर फास्ट चार्जिंग", "⚡ Super Fast Charging")
                            + String.format(Locale.US, " (%.1f W)", b.wattageW));
                    speedBanner.setTextColor(ACCENT_GREEN);
                } else if (b.wattageW >= 12.0 || b.currentNowMa >= 2200) {
                    sbg.setColor(primaryContainer);
                    speedBanner.setText(tr("⚡ फास्ट चार्जिंग चालू है", "⚡ Fast Charging")
                            + String.format(Locale.US, " (%.1f W)", b.wattageW));
                    speedBanner.setTextColor(onPrimaryContainer);
                } else if (b.wattageW >= 5.0 || b.currentNowMa >= 900) {
                    sbg.setColor(0x26F59E0B);
                    sbg.setStroke(dp(1), ACCENT_AMBER);
                    speedBanner.setText(tr("● सामान्य चार्जिंग", "● Normal Charging")
                            + String.format(Locale.US, " (%.1f W)", b.wattageW));
                    speedBanner.setTextColor(ACCENT_AMBER);
                } else {
                    sbg.setColor(0x26EF4444);
                    sbg.setStroke(dp(1), ACCENT_RED);
                    speedBanner.setText(tr("⚠ धीमी चार्जिंग — कृपया केबल/एडॉप्टर जाँचें", "⚠ Slow Charging — Check Cable"));
                    speedBanner.setTextColor(ACCENT_RED);
                }
                speedBanner.setBackground(sbg);
            } else {
                speedBanner.setVisibility(View.GONE);
            }
        }

        boolean active = prefs.getBoolean(Prefs.SERVICE_RUNNING, false) && b.charging;
        GradientDrawable pillBg = new GradientDrawable();
        pillBg.setCornerRadius(dp(20));
        pillBg.setColor(active ? 0x2610B981 : bgTile);
        pillBg.setStroke(dp(1), active ? ACCENT_GREEN : strokeClr);
        statusPill.setBackground(pillBg);
        statusPill.setText(active ? "⚡ ACTIVE" : "0 RAM");
        statusPill.setTextColor(active ? ACCENT_GREEN : textSub);

        if (ramStatusText != null) {
            ramStatusText.setText(active
                    ? tr("● चार्जर कनेक्ट: मॉनिटरिंग चालू है", "● Charger Connected: Monitoring Active")
                    : tr("✓ अनप्लग: बैकग्राउंड सर्विस बंद (0 RAM)", "✓ Unplugged: Background Service STOPPED (0 RAM)"));
            ramStatusText.setTextColor(active ? accentPrimary : ACCENT_GREEN);
        }

        tempVal.setText(String.format(Locale.US, "%.1f°C", b.temperatureExactC));
        tempSub.setText(b.tempBadge());
        tempSub.setTextColor(b.temperatureExactC >= 43 ? ACCENT_RED : (b.temperatureExactC >= 37 ? ACCENT_AMBER : ACCENT_GREEN));

        powerVal.setText(b.wattageW > 0.1 ? String.format(Locale.US, "%.1f W", b.wattageW) : (b.currentNowMa + " mA"));
        powerSub.setText(b.speedLabel());

        voltVal.setText(String.format(Locale.US, "%.2f V", b.voltageMv / 1000.0));
        voltSub.setText(b.plugText());

        healthVal.setText(b.healthText());
        int estCap = b.estimatedFullCapacityMah();
        healthSub.setText(estCap > 0 ? ("~" + estCap + " mAh") : "Optimal");
        healthSub.setTextColor("Good".equals(b.healthText()) ? ACCENT_GREEN : ACCENT_AMBER);

        if (capacityText != null) {
            capacityText.setText(estCap > 0
                    ? (tr("अनुमानित क्षमता: ~", "Estimated Capacity: ~") + estCap + " mAh\n"
                    + tr("हेल्थ: ", "Health: ") + b.healthText() + " • " + String.format(Locale.US, "%.1f°C", b.temperatureExactC))
                    : (tr("हेल्थ: ", "Health: ") + b.healthText() + " • " + tr("क्षमता मापने के लिए चार्जर लगाएं।", "Plug in charger to estimate mAh.")));
        }
    }

    private void updatePermissionButtons() {
        if (overlayBtn != null) {
            if (PowerReceiver.canAutoLaunch(this)) {
                overlayBtn.setText(tr("✓ ऑटो-ओपन परमिशन चालू है", "✓ Auto-Open on Plug-in Ready"));
                overlayBtn.setTextColor(ACCENT_GREEN);
            } else {
                overlayBtn.setText(tr("ऑटो-ओपन परमिशन चालू करें (ज़रूरी)", "Enable Auto-Open Permission (Recommended)"));
                overlayBtn.setTextColor(ACCENT_AMBER);
            }
        }
        if (battOptBtn != null) {
            PowerManager pm = (PowerManager) getSystemService(POWER_SERVICE);
            if (pm != null && pm.isIgnoringBatteryOptimizations(getPackageName())) {
                battOptBtn.setText(tr("✓ बैटरी ऑप्टिमाइज़ेशन बंद है", "✓ Battery Optimization Exempted"));
                battOptBtn.setTextColor(ACCENT_GREEN);
            } else {
                battOptBtn.setText(tr("बैटरी ऑप्टिमाइज़ेशन बंद करें", "Disable Battery Optimization"));
                battOptBtn.setTextColor(textPrimary);
            }
        }
    }

    private int clamp(int v, int min, int max) {
        return Math.max(min, Math.min(max, v));
    }

    private void askNotificationPermission() {
        if (Build.VERSION.SDK_INT >= 33 &&
                ActivityCompat.checkSelfPermission(this, Manifest.permission.POST_NOTIFICATIONS)
                        != PackageManager.PERMISSION_GRANTED) {
            ActivityCompat.requestPermissions(this,
                    new String[]{Manifest.permission.POST_NOTIFICATIONS}, 101);
        }
    }

    private void syncServiceWithChargerState() {
        if (BatteryInfo.read(this).charging) {
            Intent i = new Intent(this, BatteryMonitorService.class);
            i.setAction(BatteryMonitorService.ACTION_START);
            ContextCompat.startForegroundService(this, i);
        } else {
            stopService(new Intent(this, BatteryMonitorService.class));
            prefs.edit().putBoolean(Prefs.SERVICE_RUNNING, false).apply();
        }
    }

    private void openOverlaySettings() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            try {
                Intent i = new Intent(Settings.ACTION_MANAGE_OVERLAY_PERMISSION,
                        Uri.parse("package:" + getPackageName()));
                startActivity(i);
            } catch (Exception ignored) {}
        }
    }

    private void openBatterySettings() {
        try {
            Intent i = new Intent(Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS);
            i.setData(Uri.parse("package:" + getPackageName()));
            startActivity(i);
        } catch (Exception e) {
            startActivity(new Intent(Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS));
        }
    }

    private void openNotificationSettings() {
        try {
            Intent i = new Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS);
            i.putExtra(Settings.EXTRA_APP_PACKAGE, getPackageName());
            startActivity(i);
        } catch (Exception ignored) {}
    }
}
EOF

cat > "README.txt" <<'EOF'
ChargeAlarm 7.0 — Material You Zero-RAM Edition

What's New in 7.0:
- Full Material 3 (Material You) Redesign with Android 12+ Dynamic Color (wallpaper-adaptive) + Dark/Light Mode
- 26dp rounded cards, pill-shaped buttons, smooth tab micro-animations
- Dual ETA on Monitor Dashboard (Target % ETA + 100% Full Charge ETA)
- Dedicated Voice Settings (TTS): Voice Picker (all installed Hindi Male/Female voices), Speed & Pitch sliders, Test Voice button, Force Speaker toggle
- Cool-Down Alert when battery returns to normal temperature after overheating
- Smart Alarm Logic: Gradual Rising Alarm, Repeat Reminder (1–15 min interval), Override Silent Mode
- Preserves all v5.0 & v6.0 features with strict Zero-RAM auto start/stop architecture
EOF
