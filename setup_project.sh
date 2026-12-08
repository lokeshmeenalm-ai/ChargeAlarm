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
        versionCode 5
        versionName '5.0'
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

cat > "app/src/main/res/drawable/ic_tab_settings.xml" <<'EOF'
<vector xmlns:android="http://schemas.android.com/apk/res/android"
    android:width="24dp" android:height="24dp"
    android:viewportWidth="24" android:viewportHeight="24">
    <path android:fillColor="#FFFFFF"
        android:pathData="M19.14,12.94c0.04,-0.3 0.06,-0.61 0.06,-0.94 0,-0.32 -0.02,-0.64 -0.07,-0.94l2.03,-1.58c0.18,-0.14 0.23,-0.41 0.12,-0.61l-1.92,-3.32c-0.12,-0.22 -0.37,-0.29 -0.59,-0.22l-2.39,0.96c-0.5,-0.38 -1.03,-0.7 -1.62,-0.94L14.4,2.81c-0.04,-0.24 -0.24,-0.41 -0.48,-0.41h-3.84c-0.24,0 -0.43,0.17 -0.47,0.41L9.25,5.35C8.66,5.59 8.12,5.92 7.63,6.29L5.24,5.33c-0.22,-0.08 -0.47,0 -0.59,0.22L2.74,8.87C2.62,9.08 2.66,9.34 2.86,9.48l2.03,1.58C4.84,11.36 4.8,11.69 4.8,12s0.02,0.64 0.07,0.94l-2.03,1.58c-0.18,0.14 -0.23,0.41 -0.12,0.61l1.92,3.32c0.12,0.22 0.37,0.29 0.59,0.22l2.39,-0.96c0.5,0.38 1.03,0.7 1.62,0.94l0.36,2.54c0.05,0.24 0.24,0.41 0.48,0.41h3.84c0.24,0 0.44,-0.17 0.47,-0.41l0.36,-2.54c0.59,-0.24 1.13,-0.56 1.62,-0.94l2.39,0.96c0.22,0.08 0.47,0 0.59,-0.22l1.92,-3.32c0.12,-0.22 0.07,-0.47 -0.12,-0.61l-2.01,-1.58zM12,15.6c-1.98,0 -3.6,-1.62 -3.6,-3.6s1.62,-3.6 3.6,-3.6 3.6,1.62 3.6,3.6 -1.62,3.6 -3.6,3.6z" />
</vector>
EOF

cat > "app/src/main/res/menu/bottom_nav_menu.xml" <<'EOF'
<?xml version="1.0" encoding="utf-8"?>
<menu xmlns:android="http://schemas.android.com/apk/res/android">
    <item
        android:id="@+id/nav_monitor"
        android:icon="@drawable/ic_tab_monitor"
        android:title="Monitor" />
    <item
        android:id="@+id/nav_alarms"
        android:icon="@drawable/ic_tab_alarms"
        android:title="Alarms" />
    <item
        android:id="@+id/nav_safety"
        android:icon="@drawable/ic_tab_safety"
        android:title="Safety" />
    <item
        android:id="@+id/nav_history"
        android:icon="@drawable/ic_tab_history"
        android:title="History" />
    <item
        android:id="@+id/nav_settings"
        android:icon="@drawable/ic_tab_settings"
        android:title="Settings" />
</menu>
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
    public static final String SLOW_CHARGER_ALERT = "slow_charger_alert";
    public static final String CUSTOM_ALERTS = "custom_alerts";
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
    public static final String ALARM_RINGTONE_URI = "alarm_ringtone_uri";
    public static final String AUTO_OPEN_ON_PLUG = "auto_open_on_plug";
    public static final String AUTO_CLOSE_ON_UNPLUG = "auto_close_on_unplug";
    public static final String APP_LANG = "app_lang";
    public static final String DARK_MODE = "dark_mode";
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
        if (!p.contains(SLOW_CHARGER_ALERT)) e.putBoolean(SLOW_CHARGER_ALERT, true);
        if (!p.contains(CUSTOM_ALERTS)) e.putString(CUSTOM_ALERTS, "50,90");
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
        if (!p.contains(ALARM_RINGTONE_URI)) e.putString(ALARM_RINGTONE_URI, "");
        if (!p.contains(AUTO_OPEN_ON_PLUG)) e.putBoolean(AUTO_OPEN_ON_PLUG, true);
        if (!p.contains(AUTO_CLOSE_ON_UNPLUG)) e.putBoolean(AUTO_CLOSE_ON_UNPLUG, true);
        if (!p.contains(APP_LANG)) e.putString(APP_LANG, "hi");
        if (!p.contains(DARK_MODE)) e.putBoolean(DARK_MODE, true);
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
        int start = p.getInt(QUIET_START_HOUR, 23);
        int end = p.getInt(QUIET_END_HOUR, 7);
        int hour = Calendar.getInstance().get(Calendar.HOUR_OF_DAY);
        if (start > end) return hour >= start || hour < end;
        return hour >= start && hour < end;
    }

    public static boolean isNightNow() {
        int hour = Calendar.getInstance().get(Calendar.HOUR_OF_DAY);
        return hour >= 22 || hour < 7;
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
            case 1: return new long[]{0, 200, 150, 200, 150, 200, 300, 600, 150, 600, 150, 600}; // SOS
            case 2: return new long[]{0, 300, 600, 300, 600}; // Gentle
            case 3: return new long[]{0, 150, 100, 150, 100, 150, 100}; // Rapid
            default: return new long[]{0, 600, 300, 600, 300, 900}; // Strong Pulse
        }
    }
}
EOF

cat > "app/src/main/java/$PKG_DIR/ChargeHistoryStore.java" <<'EOF'
package com.chargealarm.app;

import android.content.Context;
import android.content.SharedPreferences;

import org.json.JSONArray;
import org.json.JSONObject;

import java.text.SimpleDateFormat;
import java.util.ArrayList;
import java.util.Date;
import java.util.List;
import java.util.Locale;

public class ChargeHistoryStore {
    private final SharedPreferences prefs;

    public ChargeHistoryStore(Context c) {
        prefs = c.getSharedPreferences("charge_history", Context.MODE_PRIVATE);
    }

    public void addSession(long start, long end, int startPct, int endPct, int peakTempC, String plug) {
        if (end <= start) return;
        try {
            JSONArray arr = new JSONArray(prefs.getString("sessions", "[]"));
            JSONObject o = new JSONObject();
            o.put("start", start);
            o.put("end", end);
            o.put("sp", startPct);
            o.put("ep", endPct);
            o.put("pt", peakTempC);
            o.put("pl", plug != null ? plug : "AC");
            JSONArray out = new JSONArray();
            out.put(o);
            for (int i = 0; i < arr.length() && i < 49; i++) out.put(arr.get(i));
            prefs.edit().putString("sessions", out.toString()).apply();
        } catch (Exception ignored) {}
    }

    public void recordHealthSnapshot(int score, int tempC) {
        try {
            int clamped = Math.max(50, Math.min(100, score));
            String dayKey = new SimpleDateFormat("dd MMM", Locale.US).format(new Date());
            JSONArray arr = new JSONArray(prefs.getString("health_points", "[]"));
            JSONArray out = new JSONArray();
            boolean updated = false;
            for (int i = 0; i < arr.length(); i++) {
                JSONObject o = arr.getJSONObject(i);
                if (dayKey.equals(o.optString("d"))) {
                    o.put("s", clamped);
                    o.put("t", tempC);
                    updated = true;
                }
                out.put(o);
            }
            if (!updated) {
                JSONObject n = new JSONObject();
                n.put("d", dayKey);
                n.put("s", clamped);
                n.put("t", tempC);
                out.put(n);
            }
            JSONArray trimmed = new JSONArray();
            int start = Math.max(0, out.length() - 7);
            for (int i = start; i < out.length(); i++) trimmed.put(out.get(i));
            prefs.edit().putString("health_points", trimmed.toString()).apply();
        } catch (Exception ignored) {}
    }

    public List<String> getHealthLabels() {
        List<String> labels = new ArrayList<>();
        try {
            JSONArray arr = new JSONArray(prefs.getString("health_points", "[]"));
            for (int i = 0; i < arr.length(); i++) {
                labels.add(arr.getJSONObject(i).optString("d", "D" + (i + 1)));
            }
        } catch (Exception ignored) {}
        return labels;
    }

    public List<Integer> getHealthScores() {
        List<Integer> scores = new ArrayList<>();
        try {
            JSONArray arr = new JSONArray(prefs.getString("health_points", "[]"));
            for (int i = 0; i < arr.length(); i++) {
                scores.add(arr.getJSONObject(i).optInt("s", 95));
            }
        } catch (Exception ignored) {}
        return scores;
    }

    public void clear() {
        prefs.edit().remove("sessions").apply();
    }

    public int count() {
        try {
            return new JSONArray(prefs.getString("sessions", "[]")).length();
        } catch (Exception e) {
            return 0;
        }
    }

    public int averageGain() {
        try {
            JSONArray arr = new JSONArray(prefs.getString("sessions", "[]"));
            if (arr.length() == 0) return 0;
            int total = 0;
            for (int i = 0; i < arr.length(); i++) {
                JSONObject o = arr.getJSONObject(i);
                total += Math.max(0, o.getInt("ep") - o.getInt("sp"));
            }
            return Math.round((float) total / arr.length());
        } catch (Exception e) {
            return 0;
        }
    }

    public int averageMinutes() {
        try {
            JSONArray arr = new JSONArray(prefs.getString("sessions", "[]"));
            if (arr.length() == 0) return 0;
            long total = 0;
            for (int i = 0; i < arr.length(); i++) {
                JSONObject o = arr.getJSONObject(i);
                total += Math.max(0, (o.getLong("end") - o.getLong("start")) / 60000);
            }
            return (int) Math.round((double) total / arr.length());
        } catch (Exception e) {
            return 0;
        }
    }

    public List<String> formatted() {
        List<String> list = new ArrayList<>();
        SimpleDateFormat sdf = new SimpleDateFormat("dd MMM, HH:mm", Locale.getDefault());
        try {
            JSONArray arr = new JSONArray(prefs.getString("sessions", "[]"));
            for (int i = 0; i < arr.length(); i++) {
                JSONObject o = arr.getJSONObject(i);
                long mins = Math.max(0, (o.getLong("end") - o.getLong("start")) / 60000);
                int sp = o.getInt("sp");
                int ep = o.getInt("ep");
                int gain = ep - sp;
                String gainStr = gain >= 0 ? ("+" + gain + "%") : (gain + "%");
                int pt = o.optInt("pt", 0);
                String ptStr = pt > 0 ? (" • Max " + pt + "°C") : "";
                list.add(sdf.format(new Date(o.getLong("start"))) + "\n"
                        + sp + "% → " + ep + "% (" + gainStr + ")  •  " + mins + " min" + ptStr);
            }
        } catch (Exception ignored) {}
        return list;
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
        percentPaint.setTextSize(44f * d);
        percentPaint.setTypeface(Typeface.create(Typeface.SANS_SERIF, Typeface.BOLD));

        statusPaint.setTextAlign(Paint.Align.CENTER);
        statusPaint.setTextSize(13f * d);
        statusPaint.setTypeface(Typeface.create(Typeface.SANS_SERIF, Typeface.BOLD));

        subPaint.setTextAlign(Paint.Align.CENTER);
        subPaint.setTextSize(12f * d);

        setDarkTheme(true);
    }

    public void setDarkTheme(boolean dark) {
        this.darkTheme = dark;
        trackPaint.setColor(dark ? 0xFF1E293B : 0xFFE2E8F0);
        markerPaint.setColor(dark ? 0xFFF8FAFC : 0xFF0F172A);
        percentPaint.setColor(dark ? 0xFFF8FAFC : 0xFF0F172A);
        subPaint.setColor(dark ? 0xFF94A3B8 : 0xFF475569);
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
        int size = (int) (210 * d);
        int w = resolveSize(size, widthMeasureSpec);
        int h = resolveSize(size, heightMeasureSpec);
        int min = Math.min(w, h);
        setMeasuredDimension(min, min);
    }

    @Override
    protected void onDraw(Canvas canvas) {
        super.onDraw(canvas);
        float d = getResources().getDisplayMetrics().density;
        float pad = 20f * d;
        float cx = getWidth() / 2f;
        float cy = getHeight() / 2f;
        arcRect.set(pad, pad, getWidth() - pad, getHeight() - pad);

        int accent = accentColor((int) animatedPercent);
        glowPaint.setColor((accent & 0x00FFFFFF) | (darkTheme ? 0x26000000 : 0x1E000000));
        statusPaint.setColor(accent);

        float startAngle = 135f;
        float maxSweep = 270f;
        float sweep = maxSweep * (Math.max(0f, Math.min(100f, animatedPercent)) / 100f);

        canvas.drawArc(arcRect, startAngle, maxSweep, false, trackPaint);

        if (sweep > 0.5f) {
            progressPaint.setShader(new SweepGradient(cx, cy,
                    new int[]{0xFF0284C7, accent, 0xFF10B981, 0xFF0284C7}, null));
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
        canvas.drawText(charging ? "⚡ CHARGING" : "● ON BATTERY", cx, cy - 32f * d, statusPaint);
        canvas.drawText(subtitle, cx, cy + 34f * d, subPaint);
    }

    private int accentColor(int pct) {
        if (pct <= 20) return 0xFFEF4444;
        if (pct < 50) return 0xFFF59E0B;
        if (pct >= 80) return 0xFF10B981;
        return 0xFF0EA5E9;
    }
}
EOF

cat > "app/src/main/java/$PKG_DIR/HealthChartView.java" <<'EOF'
package com.chargealarm.app;

import android.content.Context;
import android.graphics.Canvas;
import android.graphics.LinearGradient;
import android.graphics.Paint;
import android.graphics.Path;
import android.graphics.RectF;
import android.graphics.Shader;
import android.graphics.Typeface;
import android.view.View;

import java.util.ArrayList;
import java.util.List;

public class HealthChartView extends View {

    private List<String> labels = new ArrayList<>();
    private List<Integer> scores = new ArrayList<>();
    private boolean darkTheme = true;

    private final Paint gridPaint = new Paint(Paint.ANTI_ALIAS_FLAG);
    private final Paint barPaint = new Paint(Paint.ANTI_ALIAS_FLAG);
    private final Paint linePaint = new Paint(Paint.ANTI_ALIAS_FLAG);
    private final Paint dotPaint = new Paint(Paint.ANTI_ALIAS_FLAG);
    private final Paint labelPaint = new Paint(Paint.ANTI_ALIAS_FLAG);
    private final Paint valuePaint = new Paint(Paint.ANTI_ALIAS_FLAG);
    private final RectF barRect = new RectF();

    public HealthChartView(Context context) {
        super(context);
        float d = getResources().getDisplayMetrics().density;
        gridPaint.setStrokeWidth(1f * d);
        linePaint.setStyle(Paint.Style.STROKE);
        linePaint.setStrokeWidth(2.5f * d);
        linePaint.setColor(0xFF38BDF8);
        dotPaint.setStyle(Paint.Style.FILL);
        dotPaint.setColor(0xFF10B981);

        labelPaint.setTextAlign(Paint.Align.CENTER);
        labelPaint.setTextSize(10.5f * d);
        valuePaint.setTextAlign(Paint.Align.CENTER);
        valuePaint.setTextSize(10.5f * d);
        valuePaint.setTypeface(Typeface.DEFAULT_BOLD);
        setDarkTheme(true);
    }

    public void setDarkTheme(boolean dark) {
        this.darkTheme = dark;
        gridPaint.setColor(dark ? 0xFF1E2D4A : 0xFFE2E8F0);
        labelPaint.setColor(dark ? 0xFF94A3B8 : 0xFF475569);
        valuePaint.setColor(dark ? 0xFFF8FAFC : 0xFF0F172A);
        invalidate();
    }

    public void setData(List<String> lbls, List<Integer> scs) {
        this.labels = lbls != null ? lbls : new ArrayList<>();
        this.scores = scs != null ? scs : new ArrayList<>();
        invalidate();
    }

    @Override
    protected void onMeasure(int widthMeasureSpec, int heightMeasureSpec) {
        float d = getResources().getDisplayMetrics().density;
        int w = MeasureSpec.getSize(widthMeasureSpec);
        int h = (int) (165 * d);
        setMeasuredDimension(w, h);
    }

    @Override
    protected void onDraw(Canvas canvas) {
        super.onDraw(canvas);
        float d = getResources().getDisplayMetrics().density;
        int n = scores.size();
        if (n == 0) return;

        float padL = 16f * d, padR = 16f * d, padT = 24f * d, padB = 26f * d;
        float chartW = getWidth() - padL - padR;
        float chartH = getHeight() - padT - padB;

        // Horizontal reference lines (100%, 75%, 50%)
        for (int i = 0; i <= 2; i++) {
            float y = padT + (chartH * i / 2f);
            canvas.drawLine(padL, y, getWidth() - padR, y, gridPaint);
        }

        float slot = chartW / Math.max(1, n);
        float barW = Math.min(28f * d, slot * 0.48f);
        Path linePath = new Path();

        for (int i = 0; i < n; i++) {
            int sc = Math.max(50, Math.min(100, scores.get(i)));
            float norm = (sc - 50f) / 50f; // 50%..100% scale
            float cx = padL + slot * i + slot / 2f;
            float top = padT + chartH * (1f - norm);
            float bottom = padT + chartH;

            barPaint.setShader(new LinearGradient(cx, top, cx, bottom,
                    0xAA10B981, 0x3338BDF8, Shader.TileMode.CLAMP));
            barRect.set(cx - barW / 2f, top, cx + barW / 2f, bottom);
            canvas.drawRoundRect(barRect, 6f * d, 6f * d, barPaint);

            if (i == 0) linePath.moveTo(cx, top);
            else linePath.lineTo(cx, top);
        }

        if (n > 1) canvas.drawPath(linePath, linePaint);

        for (int i = 0; i < n; i++) {
            int sc = Math.max(50, Math.min(100, scores.get(i)));
            float norm = (sc - 50f) / 50f;
            float cx = padL + slot * i + slot / 2f;
            float top = padT + chartH * (1f - norm);

            canvas.drawCircle(cx, top, 4f * d, dotPaint);
            canvas.drawText(sc + "%", cx, top - 7f * d, valuePaint);
            String lbl = i < labels.size() ? labels.get(i) : ("W" + (i + 1));
            canvas.drawText(lbl, cx, getHeight() - 6f * d, labelPaint);
        }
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

    private boolean registered = false;
    private boolean sensorRegistered = false;
    private boolean targetFired, fullFired, overFired, tempFired, slowFired, motionFired, nightFired;
    private boolean sessionSaved = false;
    private long sessionStart;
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
        targetFired = fullFired = overFired = tempFired = slowFired = motionFired = nightFired = false;
        firedMilestones.clear();
        sessionSaved = false;
        sessionStart = System.currentTimeMillis();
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
        // 5-second grace period after plugging in so user can place the phone down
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
        int target = prefs.getInt(Prefs.TARGET_PERCENT, 80);

        // Smart Night Limit (80% overnight cap)
        if (prefs.getBoolean(Prefs.SMART_NIGHT_LIMIT, false) && Prefs.isNightNow()) {
            if (!nightFired && b.percent >= 80) {
                nightFired = true;
                fireAlarm(b.percent, "night_limit");
            }
        }

        if (monitor && !targetFired && b.percent >= target) {
            targetFired = true;
            fireAlarm(b.percent, "charge");
        }
        if (prefs.getBoolean(Prefs.FULL_CHARGE_ALARM, true) && !fullFired && b.percent >= 100) {
            fullFired = true;
            fireAlarm(100, "full");
        }
        if (prefs.getBoolean(Prefs.OVERCHARGE_REMINDER, true) && targetFired && !overFired
                && b.percent >= Math.min(100, target + 5)) {
            overFired = true;
            fireAlarm(b.percent, "over");
        }
        if (prefs.getBoolean(Prefs.TEMP_WARNING_ENABLED, true) && !tempFired
                && b.temperatureC >= prefs.getInt(Prefs.TEMP_WARNING_LEVEL, 45)) {
            tempFired = true;
            fireAlarm(b.temperatureC, "temp");
        }

        // Custom percentage milestone alerts (e.g. 10%, 50%, 60%, 90%)
        for (int lvl : Prefs.getCustomAlertLevels(this)) {
            if (lvl != target && lvl > sessionStartPct && b.percent >= lvl && !firedMilestones.contains(lvl)) {
                firedMilestones.add(lvl);
                fireAlarm(lvl, "milestone");
            }
        }

        if (prefs.getBoolean(Prefs.SLOW_CHARGER_ALERT, true) && !slowFired
                && (System.currentTimeMillis() - sessionStart) > 30000
                && b.percent < 90 && b.currentNowMa > 0 && b.currentNowMa < 450) {
            slowFired = true;
            notifySlowCharger(b.currentNowMa);
        }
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
            case "theft": return hi ? "चार्जर निकाल दिया गया!" : "Charger Unplugged!";
            case "motion": return hi ? "मोशन अलर्ट: फोन हिलाया गया!" : "Motion Alert: Phone Moved!";
            case "night_limit": return hi ? ("नाइट स्मार्ट लिमिट (" + value + "%)") : ("Smart Night Limit (" + value + "%)");
            case "milestone": return hi ? ("कस्टम अलर्ट: बैटरी " + value + "%") : ("Custom Alert: " + value + "% Reached");
            case "test": return hi ? ("टेस्ट अलार्म (" + value + "%)") : ("Test Alarm (" + value + "%)");
            default: return hi ? ("बैटरी " + value + "% चार्ज हो गई") : (value + "% Target Reached");
        }
    }

    private Notification monitorNotification(BatteryInfo b) {
        PendingIntent pi = PendingIntent.getActivity(this, 1,
                new Intent(this, MainActivity.class),
                PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE);

        int target = prefs.getInt(Prefs.TARGET_PERCENT, 80);
        boolean hi = Prefs.isHindi(this);
        String text = String.format(Locale.US, "%d%% • %.1f°C • %s • Target %d%%",
                b.percent, b.temperatureExactC, b.speedLabel(), target);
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

import java.util.Locale;

public class AlarmActivity extends AppCompatActivity {

    private MediaPlayer player;
    private Vibrator vibrator;
    private CameraManager cameraManager;
    private TextToSpeech tts;
    private String cameraId;
    private boolean torchOn;
    private float volume = 0.2f;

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

        if (!quietMode) {
            startAlarmSound();
            startVoiceAnnouncement();
        }
        startVibration();
        startFlashlight();
        scheduleAutoStop();
        buildUi();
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
        boolean danger = pinLocked || "temp".equals(type);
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
        msg.setText(messageFor(hi, type));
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
            inputBg.setCornerRadius(dp(14));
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

    private String messageFor(boolean hi, String t) {
        switch (t) {
            case "full": return hi ? "बैटरी 100% फुल हो गई है। बैटरी हेल्थ बचाने के लिए चार्जर निकाल लें।" : "Battery is 100% full. Unplug charger to protect battery health.";
            case "over": return hi ? "टारगेट से ज़्यादा चार्ज हो रहा है, कृपया चार्जर हटाएं।" : "Charging past your target limit. Please unplug.";
            case "temp": return hi ? "बैटरी ज़्यादा गरम हो रही है। चार्जर हटाकर फोन ठंडा होने दें।" : "Battery is overheating. Unplug and let it cool down.";
            case "theft": return hi ? "किसी ने आपका फोन चार्जर से निकाल दिया है!" : "Someone unplugged your phone from the charger!";
            case "motion": return hi ? "मोशन सेंसर अलर्ट: रखे हुए फोन को किसी ने छुआ या हिलाया है!" : "Motion sensor alert: Someone touched or moved your phone!";
            case "night_limit": return hi ? "रात भर की स्मार्ट चार्जिंग सीमा (80%) पूरी हो गई है। चार्जर हटाएं।" : "Overnight smart charging cap (80%) reached. Unplug charger.";
            case "milestone": return hi ? ("आपका कस्टम बैटरी लेवल (" + value + "%) पूरा हो गया है।") : ("Your custom battery milestone (" + value + "%) has been reached.");
            case "test": return hi ? "यह टेस्ट अलार्म है — हिंदी वॉइस, साउंड और वाइब्रेशन सही काम कर रहे हैं।" : "Test alarm — voice, sound, and vibration are working properly.";
            default: return hi ? "फोन को ओवरचार्ज से बचाने के लिए अब चार्जर निकाल लें।" : "Target reached. Unplug your charger now.";
        }
    }

    private String spokenText(boolean hi, String t) {
        if (hi) {
            switch (t) {
                case "full": return "बैटरी फुल हो गई है। कृपया चार्जर निकाल लें।";
                case "over": return "चेतावनी। बैटरी " + value + " प्रतिशत से ज़्यादा ओवरचार्ज हो रही है।";
                case "temp": return "सावधान। बैटरी बहुत गरम हो गई है। तापमान " + value + " डिग्री सेल्सियस है।";
                case "theft": return "सावधान। चार्जर निकाल दिया गया है।";
                case "motion": return "सावधान। किसी ने आपका फोन हिलाया है।";
                case "night_limit": return "नाइट स्मार्ट चार्जिंग सीमा पूरी हो गई है। बैटरी " + value + " प्रतिशत है।";
                case "milestone": return "बैटरी " + value + " प्रतिशत चार्ज हो गई है।";
                case "test": return "यह चार्ज अलार्म का टेस्ट है। बैटरी " + value + " प्रतिशत है।";
                default: return "बैटरी " + value + " प्रतिशत चार्ज हो गई है। कृपया चार्जर निकाल लें।";
            }
        }
        return BatteryMonitorService.titleFor(this, t, value) + ". Please check your phone.";
    }

    private void startVoiceAnnouncement() {
        if (!Prefs.get(this).getBoolean(Prefs.VOICE_ANNOUNCE_ENABLED, true)) return;
        boolean hi = Prefs.isHindi(this);
        tts = new TextToSpeech(this, status -> {
            if (status == TextToSpeech.SUCCESS && tts != null) {
                Locale targetLocale = hi ? new Locale("hi", "IN") : Locale.US;
                int res = tts.setLanguage(targetLocale);
                if (res == TextToSpeech.LANG_MISSING_DATA || res == TextToSpeech.LANG_NOT_SUPPORTED) {
                    tts.setLanguage(Locale.US);
                }
                tts.setAudioAttributes(new AudioAttributes.Builder()
                        .setUsage(AudioAttributes.USAGE_ALARM)
                        .setContentType(AudioAttributes.CONTENT_TYPE_SPEECH).build());
                tts.speak(spokenText(hi, type), TextToSpeech.QUEUE_FLUSH, null, "charge_alarm_tts");
            }
        });
    }

    private void startAlarmSound() {
        try {
            AudioManager am = (AudioManager) getSystemService(Context.AUDIO_SERVICE);
            if (am != null) am.setStreamVolume(AudioManager.STREAM_ALARM,
                    am.getStreamMaxVolume(AudioManager.STREAM_ALARM), 0);

            String customUri = Prefs.get(this).getString(Prefs.ALARM_RINGTONE_URI, "");
            Uri uri = (customUri != null && !customUri.isEmpty())
                    ? Uri.parse(customUri)
                    : RingtoneManager.getDefaultUri(RingtoneManager.TYPE_ALARM);
            if (uri == null) uri = RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION);

            player = new MediaPlayer();
            player.setDataSource(this, uri);
            player.setAudioAttributes(new AudioAttributes.Builder()
                    .setUsage(AudioAttributes.USAGE_ALARM)
                    .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION).build());
            player.setLooping(true);

            boolean rising = Prefs.get(this).getBoolean(Prefs.RISING_VOLUME, true);
            if (rising) {
                player.setVolume(volume, volume);
                volumeUp = new Runnable() {
                    @Override public void run() {
                        volume = Math.min(1f, volume + 0.1f);
                        if (player != null) player.setVolume(volume, volume);
                        if (volume < 1f) handler.postDelayed(this, 1500);
                    }
                };
                handler.postDelayed(volumeUp, 1500);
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
import com.google.android.material.materialswitch.MaterialSwitch;
import com.google.android.material.navigation.NavigationBarView;
import com.google.android.material.slider.Slider;

import java.util.List;
import java.util.Locale;

public class MainActivity extends AppCompatActivity {

    private int bgMain, bgNav, bgCard, bgTile, strokeClr, textPrimary, textSub;
    private static final int ACCENT_CYAN = 0xFF0EA5E9;
    private static final int ACCENT_GREEN = 0xFF10B981;
    private static final int ACCENT_AMBER = 0xFFF59E0B;
    private static final int ACCENT_RED = 0xFFEF4444;

    private boolean isDark, isHi;
    private SharedPreferences prefs;
    private BatteryGaugeView gaugeView;
    private HealthChartView healthChartView;
    private TextView statusPill, ramStatusText, capacityText;
    private TextView tempVal, tempSub, powerVal, powerSub, voltVal, voltSub, healthVal, healthSub;
    private TextView targetLabel, ringtoneLabel, vibPatternLabel;
    private TextView kpiSessions, kpiGain, kpiAvgTime;
    private Slider targetSlider;
    private ChipGroup customAlertsGroup;
    private MaterialButton overlayBtn, battOptBtn;
    private LinearLayout historyContainer;

    private View tabMonitor, tabAlarms, tabSafety, tabHistory, tabSettings;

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
        super.onCreate(savedInstanceState);
        Prefs.ensureDefaults(this);
        prefs = Prefs.get(this);
        isDark = Prefs.isDark(this);
        isHi = Prefs.isHindi(this);
        applyPalette();
        askNotificationPermission();
        syncServiceWithChargerState();

        // Record initial health snapshot so weekly chart has live data immediately
        BatteryInfo b = BatteryInfo.read(this);
        new ChargeHistoryStore(this).recordHealthSnapshot(
                BatteryMonitorService.computeHealthScore(b, b.temperatureC), b.temperatureC);

        buildUi();

        ContextCompat.registerReceiver(this, closeAppReceiver,
                new IntentFilter(Prefs.ACTION_CLOSE_APP), ContextCompat.RECEIVER_NOT_EXPORTED);
        closeReceiverRegistered = true;
    }

    private void applyPalette() {
        if (isDark) {
            bgMain = 0xFF0B1120;
            bgNav = 0xFF0F172A;
            bgCard = 0xFF131C31;
            bgTile = 0xFF0F172A;
            strokeClr = 0xFF1E2D4A;
            textPrimary = 0xFFF8FAFC;
            textSub = 0xFF94A3B8;
        } else {
            bgMain = 0xFFF1F5F9;
            bgNav = 0xFFFFFFFF;
            bgCard = 0xFFFFFFFF;
            bgTile = 0xFFF8FAFC;
            strokeClr = 0xFFCBD5E1;
            textPrimary = 0xFF0F172A;
            textSub = 0xFF475569;
        }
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
        super.onDestroy();
    }

    private int dp(int v) {
        return Math.round(v * getResources().getDisplayMetrics().density);
    }

    private void buildUi() {
        LinearLayout shell = new LinearLayout(this);
        shell.setOrientation(LinearLayout.VERTICAL);
        shell.setBackgroundColor(bgMain);

        // 1. Fixed Top Header Bar (with System Status Bar Insets fix!)
        LinearLayout topBar = new LinearLayout(this);
        topBar.setOrientation(LinearLayout.HORIZONTAL);
        topBar.setGravity(Gravity.CENTER_VERTICAL);
        topBar.setPadding(dp(18), dp(14), dp(18), dp(10));

        LinearLayout titleCol = new LinearLayout(this);
        titleCol.setOrientation(LinearLayout.VERTICAL);
        titleCol.setLayoutParams(new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f));

        TextView appTitle = new TextView(this);
        appTitle.setText(tr("चार्ज अलार्म", "ChargeAlarm"));
        appTitle.setTextSize(21);
        appTitle.setTypeface(Typeface.DEFAULT_BOLD);
        appTitle.setTextColor(textPrimary);
        titleCol.addView(appTitle);

        TextView appSub = new TextView(this);
        appSub.setText(tr("ज़ीरो-रैम ऑटो गार्ड • v5.0", "Zero-RAM Auto Guard • v5.0"));
        appSub.setTextSize(11.5f);
        appSub.setTextColor(textSub);
        titleCol.addView(appSub);
        topBar.addView(titleCol);

        statusPill = new TextView(this);
        statusPill.setTextSize(11);
        statusPill.setTypeface(Typeface.DEFAULT_BOLD);
        statusPill.setPadding(dp(10), dp(5), dp(10), dp(5));
        topBar.addView(statusPill);

        MaterialButton testTopBtn = new MaterialButton(this, null, com.google.android.material.R.attr.materialButtonOutlinedStyle);
        testTopBtn.setText(tr("टेस्ट", "Test"));
        testTopBtn.setTextSize(12);
        testTopBtn.setTextColor(ACCENT_CYAN);
        testTopBtn.setStrokeColor(ColorStateList.valueOf(strokeClr));
        testTopBtn.setCornerRadius(dp(16));
        testTopBtn.setMinWidth(0);
        testTopBtn.setMinimumWidth(0);
        testTopBtn.setPadding(dp(12), dp(4), dp(12), dp(4));
        LinearLayout.LayoutParams tlp = new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.WRAP_CONTENT, dp(34));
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

        // 3. Fixed Modern 5-Tab Bottom Navigation Bar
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
        int[] colors = new int[]{ACCENT_CYAN, textSub};
        ColorStateList navColors = new ColorStateList(states, colors);
        nav.setItemIconTintList(navColors);
        nav.setItemTextColor(navColors);
        nav.setItemActiveIndicatorColor(ColorStateList.valueOf(0x220EA5E9));

        nav.setOnItemSelectedListener(item -> {
            int id = item.getItemId();
            tabMonitor.setVisibility(id == R.id.nav_monitor ? View.VISIBLE : View.GONE);
            tabAlarms.setVisibility(id == R.id.nav_alarms ? View.VISIBLE : View.GONE);
            tabSafety.setVisibility(id == R.id.nav_safety ? View.VISIBLE : View.GONE);
            tabHistory.setVisibility(id == R.id.nav_history ? View.VISIBLE : View.GONE);
            tabSettings.setVisibility(id == R.id.nav_settings ? View.VISIBLE : View.GONE);
            if (id == R.id.nav_history) renderHistory();
            if (id == R.id.nav_safety) updatePermissionButtons();
            if (id == R.id.nav_settings) { updateRingtoneLabel(); updateVibLabel(); }
            return true;
        });
        shell.addView(nav, new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT));

        // Edge-to-Edge Window Insets Fix: prevents overlap with status bar / notch / gesture bar
        ViewCompat.setOnApplyWindowInsetsListener(shell, (v, insets) -> {
            Insets sb = insets.getInsets(WindowInsetsCompat.Type.systemBars());
            topBar.setPadding(dp(18), dp(12) + sb.top, dp(18), dp(10));
            nav.setPadding(0, 0, 0, sb.bottom);
            return insets;
        });

        setContentView(shell);
    }

    // TAB 1: Zero-Scroll Live Monitor Dashboard
    private View buildMonitorTab() {
        LinearLayout col = new LinearLayout(this);
        col.setOrientation(LinearLayout.VERTICAL);
        col.setPadding(dp(16), dp(4), dp(16), dp(12));
        col.setGravity(Gravity.CENTER_HORIZONTAL);

        LinearLayout gaugeWrap = new LinearLayout(this);
        gaugeWrap.setGravity(Gravity.CENTER);
        gaugeWrap.setLayoutParams(new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, 0, 1f));
        gaugeView = new BatteryGaugeView(this);
        gaugeView.setDarkTheme(isDark);
        gaugeWrap.addView(gaugeView);
        col.addView(gaugeWrap);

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
        r2lp.bottomMargin = dp(10);
        row2.setLayoutParams(r2lp);

        voltVal = new TextView(this); voltSub = new TextView(this);
        healthVal = new TextView(this); healthSub = new TextView(this);
        row2.addView(makeTile(tr("वोल्टेज", "VOLTAGE"), voltVal, voltSub, dp(4), 0));
        row2.addView(makeTile(tr("हेल्थ", "HEALTH"), healthVal, healthSub, 0, dp(4)));
        col.addView(row2);

        LinearLayout targetCard = addCard(col, dp(14), dp(12), 0);
        LinearLayout topTarget = new LinearLayout(this);
        topTarget.setOrientation(LinearLayout.HORIZONTAL);
        topTarget.setGravity(Gravity.CENTER_VERTICAL);

        int curTarget = clamp(prefs.getInt(Prefs.TARGET_PERCENT, 80), 10, 100);
        targetLabel = new TextView(this);
        targetLabel.setText(tr("टारगेट: ", "Target: ") + curTarget + "%");
        targetLabel.setTextSize(15);
        targetLabel.setTypeface(Typeface.DEFAULT_BOLD);
        targetLabel.setTextColor(ACCENT_CYAN);
        topTarget.addView(targetLabel, new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f));

        ChipGroup presets = new ChipGroup(this);
        presets.setChipSpacingHorizontal(dp(4));
        int[] presetVals = {80, 85, 90, 100};
        for (int pv : presetVals) {
            Chip chip = new Chip(this);
            chip.setText(pv + "%");
            chip.setTextSize(11.5f);
            chip.setChipMinHeight(dp(28));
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

    // TAB 2: Alarms, Hindi TTS & Custom % Alerts (with generous bottom padding!)
    private View buildAlarmsTab() {
        ScrollView sv = new ScrollView(this);
        sv.setClipToPadding(false);
        LinearLayout col = new LinearLayout(this);
        col.setOrientation(LinearLayout.VERTICAL);
        col.setPadding(dp(16), dp(6), dp(16), dp(52));
        sv.addView(col);

        LinearLayout rulesCard = addCard(col, dp(16), dp(14), dp(12));
        addCardHeader(rulesCard, tr("चार्जिंग अलार्म", "Charging Alerts"),
                tr("तय स्तर और ओवरचार्ज सुरक्षा", "Smart target & overcharge alerts"));
        addSwitchRow(rulesCard, tr("टारगेट चार्ज अलार्म", "Target Charge Alarm"),
                tr("तय % पर पहुँचते ही अलार्म बजे", "Ring when target % is reached"), Prefs.MONITOR_ENABLED);
        addSwitchRow(rulesCard, tr("फुल चार्ज (100%) अलार्म", "Full Charge (100%) Alarm"),
                tr("100% पूरा होने पर अलग अलर्ट", "Separate alert at 100%"), Prefs.FULL_CHARGE_ALARM);
        addSwitchRow(rulesCard, tr("ओवरचार्ज रिमाइंडर", "Overcharge Reminder"),
                tr("टारगेट से +5% ज़्यादा होने पर अलर्ट", "Remind at +5% past target"), Prefs.OVERCHARGE_REMINDER);
        addSwitchRow(rulesCard, tr("स्लो चार्जर अलर्ट", "Slow Charger Alert"),
                tr("केबल धीमा हो (<450mA) तो चेतावनी", "Warn if charging current <450mA"), Prefs.SLOW_CHARGER_ALERT);
        addSwitchRow(rulesCard, tr("क्वाइट आवर्स (11 PM – 7 AM)", "Quiet Hours (11 PM – 7 AM)"),
                tr("रात में तेज़ सायरन की जगह शांत वाइब्रेशन", "Gentle vibration during sleep hours"), Prefs.QUIET_HOURS_ENABLED);

        // Custom Percentage Milestone Alerts Card
        LinearLayout customCard = addCard(col, dp(16), dp(14), dp(12));
        addCardHeader(customCard, tr("कस्टम प्रतिशत अलर्ट", "Custom % Alerts"),
                tr("10%, 50%, 60% या किसी भी स्तर पर वॉइस/अलार्म अलर्ट (हटाने के लिए चिप टैप करें)",
                   "Voice & alarm alerts at any custom % (tap chip to remove)"));

        customAlertsGroup = new ChipGroup(this);
        customAlertsGroup.setChipSpacingHorizontal(dp(6));
        customCard.addView(customAlertsGroup);
        renderCustomAlertChips();

        MaterialButton addCustomBtn = makeOutlinedButton(tr("+ नया कस्टम % जोड़ें", "+ Add Custom % Level"));
        addCustomBtn.setOnClickListener(v -> showAddCustomAlertDialog());
        customCard.addView(addCustomBtn);

        // Sound, Voice & Sliders Card
        LinearLayout expCard = addCard(col, dp(16), dp(14), dp(16));
        addCardHeader(expCard, tr("साउंड, हिंदी वॉइस और कंट्रोल", "Voice, Sound & Controls"),
                tr("वॉइस अनाउंसमेंट, वाइब्रेशन और टाइमर", "TTS, vibration, rising volume & timers"));
        addSwitchRow(expCard, tr("वॉइस अनाउंसमेंट (हिंदी/Eng)", "Voice Announcement (TTS)"),
                tr("बैटरी लेवल और अलर्ट बोलकर बताए", "Speaks alerts aloud clearly"), Prefs.VOICE_ANNOUNCE_ENABLED);
        addSwitchRow(expCard, tr("वाइब्रेशन", "Vibration"),
                tr("अलार्म के साथ वाइब्रेट करे", "Vibrate during alarm"), Prefs.VIBRATE_ENABLED);
        addSwitchRow(expCard, tr("धीरे-धीरे तेज़ आवाज़", "Rising Volume"),
                tr("आवाज़ धीरे-धीरे बढ़े", "Gradually increase volume"), Prefs.RISING_VOLUME);
        addSwitchRow(expCard, tr("फ्लैशलाइट ब्लिंक", "Flashlight Blink"),
                tr("अलार्म के समय कैमरा फ्लैश ब्लिंक करे", "Blink camera torch on alarm"), Prefs.FLASHLIGHT_ENABLED);
        addSliderRow(expCard, tr("ऑटो-स्टॉप टाइमर", "Auto-Stop"), Prefs.AUTO_STOP_SECONDS, 15, 300, 15, "s");
        addSliderRow(expCard, tr("स्नूज़ समय", "Snooze"), Prefs.SNOOZE_MINUTES, 1, 30, 1, " min");

        return sv;
    }

    // TAB 3: Auto & Safe (Zero-RAM, Motion Sensor Alarm, Smart Night Limit)
    private View buildSafetyTab() {
        ScrollView sv = new ScrollView(this);
        sv.setClipToPadding(false);
        LinearLayout col = new LinearLayout(this);
        col.setOrientation(LinearLayout.VERTICAL);
        col.setPadding(dp(16), dp(6), dp(16), dp(52));
        sv.addView(col);

        LinearLayout autoCard = addCard(col, dp(16), dp(14), dp(12));
        addCardHeader(autoCard, tr("ज़ीरो-रैम ऑटो इंजन", "Zero-RAM Auto Engine"),
                tr("चार्जर लगते ही चालू, हटते ही बंद — 0 बैकग्राउंड RAM", "Starts on plug-in, shuts down on unplug"));

        ramStatusText = new TextView(this);
        ramStatusText.setTextSize(12.5f);
        ramStatusText.setPadding(dp(12), dp(8), dp(12), dp(8));
        GradientDrawable rbg = new GradientDrawable();
        rbg.setColor(0x1A10B981);
        rbg.setCornerRadius(dp(10));
        ramStatusText.setBackground(rbg);
        autoCard.addView(ramStatusText);

        addSwitchRow(autoCard, tr("चार्जर लगते ही ऑटो-ओपन", "Auto-Open on Plug-in"),
                tr("चार्जर कनेक्ट होते ही ऐप स्क्रीन खुले", "Open app automatically when plugged in"), Prefs.AUTO_OPEN_ON_PLUG);
        addSwitchRow(autoCard, tr("चार्जर हटाते ही ऑटो-बंद", "Auto-Close on Unplug"),
                tr("अनप्लग होते ही ऐप और सर्विस पूरी तरह बंद", "Close app & service immediately on unplug"), Prefs.AUTO_CLOSE_ON_UNPLUG);

        overlayBtn = makeOutlinedButton(tr("ऑटो-ओपन परमिशन चालू करें", "Enable Auto-Open Permission"));
        overlayBtn.setOnClickListener(v -> openOverlaySettings());
        autoCard.addView(overlayBtn);

        battOptBtn = makeOutlinedButton(tr("बैटरी ऑप्टिमाइज़ेशन बंद करें", "Disable Battery Optimization"));
        battOptBtn.setOnClickListener(v -> openBatterySettings());
        autoCard.addView(battOptBtn);

        // Security, Motion Sensor & Smart Night Limit Card
        LinearLayout safeCard = addCard(col, dp(16), dp(14), dp(12));
        addCardHeader(safeCard, tr("सुरक्षा और स्मार्ट चार्जिंग", "Security & Smart Charging"),
                tr("मोशन सेंसर, एंटी-थेफ्ट PIN और नाइट प्रोटेक्शन", "Motion guard, anti-theft PIN & overnight limit"));

        addSwitchRow(safeCard, tr("मोशन सेंसर अलार्म (PIN लॉक)", "Motion Sensor Alarm (PIN)"),
                tr("चार्जर लगे होने पर भी फोन हिलाने पर अलार्म बजे", "Rings with PIN lock if phone is moved while charging"), Prefs.MOTION_ALARM_ENABLED);
        addSwitchRow(safeCard, tr("एंटी-थेफ्ट चार्जर गार्ड (PIN लॉक)", "Anti-Theft Unplug Guard (PIN)"),
                tr("चार्जर निकलते ही PIN-लॉक अलार्म बजे", "Rings with PIN lock if charger is unplugged"), Prefs.ANTITHEFT_ENABLED);

        MaterialButton pinBtn = makeOutlinedButton(tr("सुरक्षा PIN बदलें (डिफ़ॉल्ट: 1234)", "Change Security PIN (Default: 1234)"));
        pinBtn.setOnClickListener(v -> showPinDialog());
        safeCard.addView(pinBtn);

        addSwitchRow(safeCard, tr("स्मार्ट नाइट लिमिट (80% ऑटो-कट अलर्ट)", "Smart Overnight Limit (80%)"),
                tr("रात 10 PM – 7 AM में 80% पर सुरक्षा अलर्ट", "Protects battery overnight at 80% cap"), Prefs.SMART_NIGHT_LIMIT);
        addSwitchRow(safeCard, tr("ओवरहीट चेतावनी", "Overheat Warning"),
                tr("बैटरी ज़्यादा गरम होने पर अलार्म", "Alert when battery gets too hot"), Prefs.TEMP_WARNING_ENABLED);
        addSliderRow(safeCard, tr("तापमान सीमा", "Temp Limit"), Prefs.TEMP_WARNING_LEVEL, 35, 60, 1, "°C");

        LinearLayout capCard = addCard(col, dp(16), dp(14), dp(12));
        addCardHeader(capCard, tr("बैटरी डायग्नोस्टिक्स", "Battery Diagnostics"),
                tr("हार्डवेयर से अनुमानित क्षमता", "Hardware capacity readout"));
        capacityText = new TextView(this);
        capacityText.setTextSize(13.5f);
        capacityText.setTextColor(textPrimary);
        capCard.addView(capacityText);

        return sv;
    }

    // TAB 4: History & Weekly Battery Health Chart
    private View buildHistoryTab() {
        ScrollView sv = new ScrollView(this);
        sv.setClipToPadding(false);
        LinearLayout col = new LinearLayout(this);
        col.setOrientation(LinearLayout.VERTICAL);
        col.setPadding(dp(16), dp(6), dp(16), dp(52));
        sv.addView(col);

        LinearLayout kpiRow = new LinearLayout(this);
        kpiRow.setOrientation(LinearLayout.HORIZONTAL);
        LinearLayout.LayoutParams klp = new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT);
        klp.bottomMargin = dp(12);
        kpiRow.setLayoutParams(klp);

        kpiSessions = new TextView(this);
        kpiGain = new TextView(this);
        kpiAvgTime = new TextView(this);
        kpiRow.addView(makeKpi(tr("कुल सेशन", "SESSIONS"), kpiSessions, dp(4), 0));
        kpiRow.addView(makeKpi(tr("औसत गेन", "AVG GAIN"), kpiGain, dp(4), dp(4)));
        kpiRow.addView(makeKpi(tr("औसत समय", "AVG TIME"), kpiAvgTime, 0, dp(4)));
        col.addView(kpiRow);

        // Weekly Battery Health Chart Card
        LinearLayout chartCard = addCard(col, dp(16), dp(14), dp(12));
        addCardHeader(chartCard, tr("साप्ताहिक बैटरी हेल्थ चार्ट", "Weekly Battery Health Chart"),
                tr("पिछले 7 दिनों/सेशन का बैटरी स्वास्थ्य स्कोर", "Battery health score trend across recent sessions"));
        healthChartView = new HealthChartView(this);
        healthChartView.setDarkTheme(isDark);
        chartCard.addView(healthChartView);

        // Recent Charging Sessions Card
        LinearLayout histCard = addCard(col, dp(16), dp(14), dp(12));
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

    // TAB 5: Dedicated Settings Tab (Language, Theme, Customization)
    private View buildSettingsTab() {
        ScrollView sv = new ScrollView(this);
        sv.setClipToPadding(false);
        LinearLayout col = new LinearLayout(this);
        col.setOrientation(LinearLayout.VERTICAL);
        col.setPadding(dp(16), dp(6), dp(16), dp(52));
        sv.addView(col);

        // Language & Theme Card
        LinearLayout appearCard = addCard(col, dp(16), dp(14), dp(12));
        addCardHeader(appearCard, tr("भाषा और थीम", "Language & Appearance"),
                tr("हिंदी / English और डार्क / लाइट मोड चुनें", "Switch language and Dark / Light mode"));

        LinearLayout langRow = new LinearLayout(this);
        langRow.setOrientation(LinearLayout.HORIZONTAL);
        MaterialButton hiBtn = makeOutlinedButton("हिंदी (Hindi)");
        hiBtn.setTextColor(isHi ? ACCENT_CYAN : textPrimary);
        hiBtn.setOnClickListener(v -> {
            prefs.edit().putString(Prefs.APP_LANG, "hi").apply();
            recreate();
        });
        LinearLayout.LayoutParams l1 = new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f);
        l1.rightMargin = dp(6);
        langRow.addView(hiBtn, l1);

        MaterialButton enBtn = makeOutlinedButton("English");
        enBtn.setTextColor(!isHi ? ACCENT_CYAN : textPrimary);
        enBtn.setOnClickListener(v -> {
            prefs.edit().putString(Prefs.APP_LANG, "en").apply();
            recreate();
        });
        LinearLayout.LayoutParams l2 = new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f);
        l2.leftMargin = dp(6);
        langRow.addView(enBtn, l2);
        appearCard.addView(langRow);

        // Dark / Light Mode Toggle
        LinearLayout themeRow = new LinearLayout(this);
        themeRow.setOrientation(LinearLayout.HORIZONTAL);
        themeRow.setGravity(Gravity.CENTER_VERTICAL);
        themeRow.setPadding(0, dp(14), 0, dp(4));

        LinearLayout tCol = new LinearLayout(this);
        tCol.setOrientation(LinearLayout.VERTICAL);
        tCol.setLayoutParams(new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f));
        TextView tt = new TextView(this);
        tt.setText(tr("डार्क मोड", "Dark Mode"));
        tt.setTextSize(14.5f);
        tt.setTypeface(Typeface.DEFAULT_BOLD);
        tt.setTextColor(textPrimary);
        tCol.addView(tt);
        TextView ts = new TextView(this);
        ts.setText(tr("बंद करने पर लाइट मोड चालू होगा", "Turn off for clean Light Mode"));
        ts.setTextSize(11.5f);
        ts.setTextColor(textSub);
        tCol.addView(ts);
        themeRow.addView(tCol);

        MaterialSwitch darkSw = new MaterialSwitch(this);
        darkSw.setChecked(isDark);
        darkSw.setOnCheckedChangeListener((b, checked) -> {
            prefs.edit().putBoolean(Prefs.DARK_MODE, checked).apply();
            recreate();
        });
        themeRow.addView(darkSw);
        appearCard.addView(themeRow);

        // Customization Card
        LinearLayout custCard = addCard(col, dp(16), dp(14), dp(12));
        addCardHeader(custCard, tr("कस्टमाइज़ेशन", "Customization"),
                tr("डिफ़ॉल्ट अलार्म टोन, वाइब्रेशन पैटर्न और नोटिफिकेशन", "Default tone, vibration pattern & notifications"));

        ringtoneLabel = new TextView(this);
        ringtoneLabel.setTextSize(12.5f);
        ringtoneLabel.setTextColor(textSub);
        updateRingtoneLabel();
        custCard.addView(ringtoneLabel);

        MaterialButton pickTone = makeOutlinedButton(tr("🎵 डिफ़ॉल्ट अलार्म टोन चुनें", "🎵 Pick Default Alarm Tone"));
        pickTone.setOnClickListener(v -> pickRingtone());
        custCard.addView(pickTone);

        vibPatternLabel = new TextView(this);
        vibPatternLabel.setTextSize(12.5f);
        vibPatternLabel.setTextColor(textSub);
        vibPatternLabel.setPadding(0, dp(12), 0, 0);
        updateVibLabel();
        custCard.addView(vibPatternLabel);

        MaterialButton vibBtn = makeOutlinedButton(tr("📳 वाइब्रेशन पैटर्न बदलें", "📳 Change Vibration Pattern"));
        vibBtn.setOnClickListener(v -> showVibPatternDialog());
        custCard.addView(vibBtn);

        MaterialButton notifBtn = makeOutlinedButton(tr("🔔 नोटिफिकेशन कंट्रोल खोलें", "🔔 Open Notification Controls"));
        notifBtn.setOnClickListener(v -> openNotificationSettings());
        custCard.addView(notifBtn);

        return sv;
    }

    private void renderCustomAlertChips() {
        customAlertsGroup.removeAllViews();
        List<Integer> levels = Prefs.getCustomAlertLevels(this);
        for (int lvl : levels) {
            Chip chip = new Chip(this);
            chip.setText(lvl + "%  ✕");
            chip.setTextSize(12.5f);
            chip.setChipBackgroundColor(ColorStateList.valueOf(bgTile));
            chip.setChipStrokeColor(ColorStateList.valueOf(ACCENT_CYAN));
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
        box.setPadding(dp(8), dp(12), dp(8), dp(12));
        GradientDrawable bg = new GradientDrawable();
        bg.setColor(bgCard);
        bg.setCornerRadius(dp(14));
        bg.setStroke(dp(1), strokeClr);
        box.setBackground(bg);

        LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f);
        lp.rightMargin = rm;
        lp.leftMargin = lm;
        box.setLayoutParams(lp);

        val.setText("0");
        val.setTextSize(18);
        val.setTypeface(Typeface.DEFAULT_BOLD);
        val.setTextColor(ACCENT_CYAN);
        box.addView(val);

        TextView l = new TextView(this);
        l.setText(label);
        l.setTextSize(10);
        l.setTextColor(textSub);
        box.addView(l);
        return box;
    }

    private LinearLayout addCard(LinearLayout parent, int padH, int padV, int bottomMargin) {
        MaterialCardView card = new MaterialCardView(this);
        card.setCardBackgroundColor(bgCard);
        card.setStrokeColor(strokeClr);
        card.setStrokeWidth(dp(1));
        card.setRadius(dp(18));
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
        t.setTextSize(16.5f);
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
        box.setPadding(dp(12), dp(10), dp(12), dp(10));
        GradientDrawable bg = new GradientDrawable();
        bg.setColor(bgCard);
        bg.setCornerRadius(dp(14));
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
        valTv.setTextSize(16.5f);
        valTv.setTypeface(Typeface.DEFAULT_BOLD);
        valTv.setTextColor(textPrimary);
        valTv.setPadding(0, dp(2), 0, dp(1));
        box.addView(valTv);

        subTv.setText("");
        subTv.setTextSize(11);
        subTv.setTextColor(ACCENT_CYAN);
        box.addView(subTv);
        return box;
    }

    private void addSwitchRow(LinearLayout parent, String title, String sub, String key) {
        LinearLayout row = new LinearLayout(this);
        row.setOrientation(LinearLayout.HORIZONTAL);
        row.setGravity(Gravity.CENTER_VERTICAL);
        row.setPadding(0, dp(6), 0, dp(6));

        LinearLayout textCol = new LinearLayout(this);
        textCol.setOrientation(LinearLayout.VERTICAL);
        LinearLayout.LayoutParams tlp = new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f);
        tlp.rightMargin = dp(10);
        textCol.setLayoutParams(tlp);

        TextView t = new TextView(this);
        t.setText(title);
        t.setTextSize(14);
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
        sw.setOnCheckedChangeListener((b, checked) -> prefs.edit().putBoolean(key, checked).apply());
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
        slider.setTrackActiveTintList(ColorStateList.valueOf(ACCENT_CYAN));
        slider.setTrackInactiveTintList(ColorStateList.valueOf(isDark ? 0xFF1E293B : 0xFFCBD5E1));
        slider.setThumbTintList(ColorStateList.valueOf(ACCENT_CYAN));
        slider.addOnChangeListener((s, value, fromUser) -> onChange.accept(Math.round(value)));
        return slider;
    }

    private void addSliderRow(LinearLayout parent, String label, String key, int min, int max, int step, String suffix) {
        int cur = clamp(prefs.getInt(key, min), min, max);
        TextView tv = new TextView(this);
        tv.setText(label + ": " + cur + suffix);
        tv.setTextSize(13);
        tv.setTextColor(ACCENT_CYAN);
        tv.setPadding(0, dp(4), 0, 0);
        parent.addView(tv);

        parent.addView(createSlider(min, max, step, cur, val -> {
            tv.setText(label + ": " + val + suffix);
            prefs.edit().putInt(key, val).apply();
        }));
    }

    private MaterialButton makeOutlinedButton(String text) {
        MaterialButton b = new MaterialButton(this, null, com.google.android.material.R.attr.materialButtonOutlinedStyle);
        b.setText(text);
        b.setTextSize(13);
        b.setCornerRadius(dp(12));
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
            row.setPadding(dp(12), dp(10), dp(12), dp(10));
            GradientDrawable bg = new GradientDrawable();
            bg.setColor(bgTile);
            bg.setCornerRadius(dp(10));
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

    private void refreshStats() {
        BatteryInfo b = BatteryInfo.read(this);
        int target = prefs.getInt(Prefs.TARGET_PERCENT, 80);
        int eta = b.estimatedMinutesToTarget(target);
        String sub = eta > 0 ? ("~" + eta + " min → " + target + "%")
                : (b.charging ? (tr("टारगेट: ", "Target: ") + target + "%") : tr("ज़ीरो-रैम आइडल मोड", "Zero-RAM Idle"));
        gaugeView.update(b.percent, target, b.charging, sub);

        boolean active = prefs.getBoolean(Prefs.SERVICE_RUNNING, false) && b.charging;
        GradientDrawable pillBg = new GradientDrawable();
        pillBg.setCornerRadius(dp(16));
        pillBg.setColor(active ? 0x2610B981 : 0x2694A3B8);
        pillBg.setStroke(dp(1), active ? ACCENT_GREEN : strokeClr);
        statusPill.setBackground(pillBg);
        statusPill.setText(active ? "⚡ ACTIVE" : "0 RAM");
        statusPill.setTextColor(active ? ACCENT_GREEN : textSub);

        if (ramStatusText != null) {
            ramStatusText.setText(active
                    ? tr("● चार्जर कनेक्ट: मॉनिटरिंग चालू है", "● Charger Connected: Monitoring Active")
                    : tr("✓ अनप्लग: बैकग्राउंड सर्विस बंद (0 RAM)", "✓ Unplugged: Background Service STOPPED (0 RAM)"));
            ramStatusText.setTextColor(active ? ACCENT_CYAN : ACCENT_GREEN);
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
ChargeAlarm 5.0 — Zero-RAM Auto Battery Guard

What's New in 5.0:
- Fixed Android 15 edge-to-edge top status bar overlap via WindowInsetsCompat
- Added generous bottom spacing above Bottom Navigation Bar on all scrollable tabs
- Clear Hindi & English Text-to-Speech (TTS) announcements
- Custom Percentage Milestone Alerts (add/remove any % like 10%, 50%, 60%, 90%)
- Motion Sensor Alarm (Accelerometer + 4-digit PIN Lock while charging)
- Smart Overnight Charging Limit (80% protection cap)
- Weekly Battery Health Chart (HealthChartView) in History tab
- Dedicated Settings Tab: Hindi/English switcher, Dark/Light mode, default tone, vibration patterns, notification controls
EOF
