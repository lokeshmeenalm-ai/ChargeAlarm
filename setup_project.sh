#!/usr/bin/env bash
set -e

PKG_DIR="com/chargealarm/app"

mkdir -p "app/src/main/java/$PKG_DIR"
mkdir -p "app/src/main/res/values"
mkdir -p "app/src/main/res/drawable"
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
        versionCode 3
        versionName '3.0'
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

cat > "app/src/main/AndroidManifest.xml" <<'EOF'
<?xml version="1.0" encoding="utf-8"?>
<manifest xmlns:android="http://schemas.android.com/apk/res/android">

    <uses-permission android:name="android.permission.RECEIVE_BOOT_COMPLETED" />
    <uses-permission android:name="android.permission.FOREGROUND_SERVICE" />
    <uses-permission android:name="android.permission.FOREGROUND_SERVICE_SPECIAL_USE" />
    <uses-permission android:name="android.permission.POST_NOTIFICATIONS" />
    <uses-permission android:name="android.permission.VIBRATE" />
    <uses-permission android:name="android.permission.WAKE_LOCK" />
    <uses-permission android:name="android.permission.USE_FULL_SCREEN_INTENT" />
    <uses-permission android:name="android.permission.REQUEST_IGNORE_BATTERY_OPTIMIZATIONS" />

    <application
        android:theme="@style/AppTheme"
        android:label="@string/app_name"
        android:icon="@mipmap/ic_launcher"
        android:roundIcon="@mipmap/ic_launcher_round"
        android:allowBackup="true"
        android:supportsRtl="true">

        <activity
            android:name=".AlarmActivity"
            android:exported="false"
            android:showWhenLocked="true"
            android:turnScreenOn="true"
            android:excludeFromRecents="true" />

        <activity
            android:name=".MainActivity"
            android:exported="true">
            <intent-filter>
                <action android:name="android.intent.action.MAIN" />
                <category android:name="android.intent.category.LAUNCHER" />
            </intent-filter>
        </activity>

        <service
            android:name=".BatteryMonitorService"
            android:exported="false"
            android:foregroundServiceType="specialUse">
            <property
                android:name="android.app.PROPERTY_SPECIAL_USE_FGS_SUBTYPE"
                android:value="battery-charge-monitoring" />
        </service>

        <receiver android:name=".PowerReceiver" android:exported="true">
            <intent-filter>
                <action android:name="android.intent.action.ACTION_POWER_CONNECTED" />
                <action android:name="android.intent.action.ACTION_POWER_DISCONNECTED" />
            </intent-filter>
        </receiver>

        <receiver android:name=".BootReceiver" android:exported="true">
            <intent-filter>
                <action android:name="android.intent.action.BOOT_COMPLETED" />
            </intent-filter>
        </receiver>

        <receiver android:name=".SnoozeReceiver" android:exported="false" />

    </application>
</manifest>
EOF

cat > "app/src/main/res/values/styles.xml" <<'EOF'
<resources>
    <style name="AppTheme" parent="Theme.Material3.Dark.NoActionBar">
        <item name="colorPrimary">#38BDF8</item>
        <item name="colorOnPrimary">#061523</item>
        <item name="colorSecondary">#10B981</item>
        <item name="colorOnSecondary">#042016</item>
        <item name="colorSurface">#131C31</item>
        <item name="colorOnSurface">#F8FAFC</item>
        <item name="android:colorBackground">#0B1120</item>
        <item name="android:statusBarColor">#0B1120</item>
        <item name="android:navigationBarColor">#0B1120</item>
        <item name="android:windowLightStatusBar">false</item>
    </style>
</resources>
EOF

cat > "app/src/main/res/drawable/ic_launcher_background.xml" <<'EOF'
<vector xmlns:android="http://schemas.android.com/apk/res/android"
    xmlns:aapt="http://schemas.android.com/aapt"
    android:width="108dp"
    android:height="108dp"
    android:viewportWidth="108"
    android:viewportHeight="108">
    <path android:pathData="M0,0h108v108h-108z">
        <aapt:attr name="android:fillColor">
            <gradient
                android:startX="0"
                android:startY="0"
                android:endX="108"
                android:endY="108"
                android:type="linear">
                <item android:color="#0A1022" android:offset="0.0" />
                <item android:color="#102042" android:offset="0.55" />
                <item android:color="#0C3B5E" android:offset="1.0" />
            </gradient>
        </aapt:attr>
    </path>
    <path
        android:pathData="M54,54m-42,0a42,42 0,1 1,84 0a42,42 0,1 1,-84 0"
        android:strokeWidth="1.2"
        android:strokeColor="#2238BDF8"
        android:fillColor="#00000000" />
    <path
        android:pathData="M54,54m-31,0a31,31 0,1 1,62 0a31,31 0,1 1,-62 0"
        android:strokeWidth="1.2"
        android:strokeColor="#3310B981"
        android:fillColor="#00000000" />
</vector>
EOF

cat > "app/src/main/res/drawable/ic_launcher_foreground.xml" <<'EOF'
<vector xmlns:android="http://schemas.android.com/apk/res/android"
    xmlns:aapt="http://schemas.android.com/aapt"
    android:width="108dp"
    android:height="108dp"
    android:viewportWidth="108"
    android:viewportHeight="108">
    <path
        android:pathData="M54,23 A31,31 0 1,1 23,54"
        android:strokeWidth="4.5"
        android:strokeLineCap="round"
        android:fillColor="#00000000">
        <aapt:attr name="android:strokeColor">
            <gradient
                android:startX="23"
                android:startY="23"
                android:endX="85"
                android:endY="85"
                android:type="linear">
                <item android:color="#38BDF8" android:offset="0.0" />
                <item android:color="#10B981" android:offset="1.0" />
            </gradient>
        </aapt:attr>
    </path>
    <path
        android:pathData="M58,28 L37,56 L51,56 L47,80 L71,50 L56,50 Z">
        <aapt:attr name="android:fillColor">
            <gradient
                android:startX="42"
                android:startY="28"
                android:endX="66"
                android:endY="80"
                android:type="linear">
                <item android:color="#7DD3FC" android:offset="0.0" />
                <item android:color="#38BDF8" android:offset="0.5" />
                <item android:color="#34D399" android:offset="1.0" />
            </gradient>
        </aapt:attr>
    </path>
</vector>
EOF

cat > "app/src/main/res/mipmap-anydpi-v26/ic_launcher.xml" <<'EOF'
<?xml version="1.0" encoding="utf-8"?>
<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
    <background android:drawable="@drawable/ic_launcher_background" />
    <foreground android:drawable="@drawable/ic_launcher_foreground" />
</adaptive-icon>
EOF

cat > "app/src/main/res/mipmap-anydpi-v26/ic_launcher_round.xml" <<'EOF'
<?xml version="1.0" encoding="utf-8"?>
<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
    <background android:drawable="@drawable/ic_launcher_background" />
    <foreground android:drawable="@drawable/ic_launcher_foreground" />
</adaptive-icon>
EOF

cat > "app/src/main/res/mipmap-anydpi/ic_launcher.xml" <<'EOF'
<vector xmlns:android="http://schemas.android.com/apk/res/android"
    android:width="48dp"
    android:height="48dp"
    android:viewportWidth="48"
    android:viewportHeight="48">
    <path
        android:fillColor="#0F1C36"
        android:pathData="M10,2h28a8,8 0,0 1,8 8v28a8,8 0,0 1,-8 8h-28a8,8 0,0 1,-8 -8v-28a8,8 0,0 1,8 -8z" />
    <path
        android:fillColor="#38BDF8"
        android:pathData="M26,9 L15,25 L23,25 L21,39 L33,22 L25,22 Z" />
</vector>
EOF

cat > "app/src/main/res/mipmap-anydpi/ic_launcher_round.xml" <<'EOF'
<vector xmlns:android="http://schemas.android.com/apk/res/android"
    android:width="48dp"
    android:height="48dp"
    android:viewportWidth="48"
    android:viewportHeight="48">
    <path
        android:fillColor="#0F1C36"
        android:pathData="M24,24m-22,0a22,22 0,1 1,44 0a22,22 0,1 1,-44 0" />
    <path
        android:fillColor="#38BDF8"
        android:pathData="M26,9 L15,25 L23,25 L21,39 L33,22 L25,22 Z" />
</vector>
EOF

cat > "app/src/main/res/drawable/ic_notification.xml" <<'EOF'
<vector xmlns:android="http://schemas.android.com/apk/res/android"
    android:width="24dp"
    android:height="24dp"
    android:viewportWidth="24"
    android:viewportHeight="24">
    <path
        android:fillColor="#FFFFFF"
        android:pathData="M13,2 L4,14 H11 L10,22 L20,10 H13 Z" />
</vector>
EOF

cat > "app/src/main/java/$PKG_DIR/Prefs.java" <<'EOF'
package com.chargealarm.app;

import android.content.Context;
import android.content.SharedPreferences;

import java.util.Calendar;

public class Prefs {
    public static final String NAME = "settings";

    public static final String TARGET_PERCENT = "target_percent";
    public static final String MONITOR_ENABLED = "monitor_enabled";
    public static final String VIBRATE_ENABLED = "vibrate_enabled";
    public static final String FULL_CHARGE_ALARM = "full_charge_alarm";
    public static final String OVERCHARGE_REMINDER = "overcharge_reminder";
    public static final String LOW_BATTERY_ENABLED = "low_battery_enabled";
    public static final String LOW_BATTERY_PERCENT = "low_battery_percent";
    public static final String TEMP_WARNING_ENABLED = "temp_warning_enabled";
    public static final String TEMP_WARNING_LEVEL = "temp_warning_level";
    public static final String ANTITHEFT_ENABLED = "antitheft_enabled";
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
    public static final String SERVICE_RUNNING = "service_running";

    public static SharedPreferences get(Context c) {
        return c.getSharedPreferences(NAME, Context.MODE_PRIVATE);
    }

    public static void ensureDefaults(Context c) {
        SharedPreferences p = get(c);
        SharedPreferences.Editor e = p.edit();
        if (!p.contains(TARGET_PERCENT)) e.putInt(TARGET_PERCENT, 80);
        if (!p.contains(MONITOR_ENABLED)) e.putBoolean(MONITOR_ENABLED, true);
        if (!p.contains(VIBRATE_ENABLED)) e.putBoolean(VIBRATE_ENABLED, true);
        if (!p.contains(FULL_CHARGE_ALARM)) e.putBoolean(FULL_CHARGE_ALARM, true);
        if (!p.contains(OVERCHARGE_REMINDER)) e.putBoolean(OVERCHARGE_REMINDER, true);
        if (!p.contains(LOW_BATTERY_ENABLED)) e.putBoolean(LOW_BATTERY_ENABLED, true);
        if (!p.contains(LOW_BATTERY_PERCENT)) e.putInt(LOW_BATTERY_PERCENT, 20);
        if (!p.contains(TEMP_WARNING_ENABLED)) e.putBoolean(TEMP_WARNING_ENABLED, true);
        if (!p.contains(TEMP_WARNING_LEVEL)) e.putInt(TEMP_WARNING_LEVEL, 45);
        if (!p.contains(ANTITHEFT_ENABLED)) e.putBoolean(ANTITHEFT_ENABLED, false);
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
        e.apply();
    }

    public static boolean isQuietNow(Context c) {
        SharedPreferences p = get(c);
        if (!p.getBoolean(QUIET_HOURS_ENABLED, false)) return false;
        int start = p.getInt(QUIET_START_HOUR, 23);
        int end = p.getInt(QUIET_END_HOUR, 7);
        int hour = Calendar.getInstance().get(Calendar.HOUR_OF_DAY);
        if (start > end) {
            return hour >= start || hour < end;
        }
        return hour >= start && hour < end;
    }
}
EOF

cat > "app/src/main/java/$PKG_DIR/BatteryInfo.java" <<'EOF'
package com.chargealarm.app;

import android.content.Context;
import android.content.Intent;
import android.content.IntentFilter;
import android.os.BatteryManager;

public class BatteryInfo {
    public int percent, temperatureC, voltageMv, status, plugged, health, currentNowMa;
    public double temperatureExactC, wattageW;
    public long chargeCounterUah;
    public boolean charging;

    public static BatteryInfo read(Context ctx) {
        return from(ctx, ctx.registerReceiver(null, new IntentFilter(Intent.ACTION_BATTERY_CHANGED)));
    }

    public static BatteryInfo from(Context ctx, Intent i) {
        BatteryInfo b = new BatteryInfo();
        if (i != null) {
            int level = i.getIntExtra(BatteryManager.EXTRA_LEVEL, -1);
            int scale = i.getIntExtra(BatteryManager.EXTRA_SCALE, -1);
            b.percent = (level >= 0 && scale > 0) ? level * 100 / scale : 0;
            int rawTemp = i.getIntExtra(BatteryManager.EXTRA_TEMPERATURE, 0);
            b.temperatureExactC = rawTemp / 10.0;
            b.temperatureC = rawTemp / 10;
            b.voltageMv = i.getIntExtra(BatteryManager.EXTRA_VOLTAGE, 0);
            b.status = i.getIntExtra(BatteryManager.EXTRA_STATUS, -1);
            b.plugged = i.getIntExtra(BatteryManager.EXTRA_PLUGGED, 0);
            b.health = i.getIntExtra(BatteryManager.EXTRA_HEALTH, 0);
            b.charging = b.status == BatteryManager.BATTERY_STATUS_CHARGING
                    || b.status == BatteryManager.BATTERY_STATUS_FULL;
        }
        BatteryManager bm = (BatteryManager) ctx.getSystemService(Context.BATTERY_SERVICE);
        if (bm != null) {
            b.currentNowMa = Math.abs(bm.getIntProperty(BatteryManager.BATTERY_PROPERTY_CURRENT_NOW) / 1000);
            b.chargeCounterUah = bm.getLongProperty(BatteryManager.BATTERY_PROPERTY_CHARGE_COUNTER);
        }
        if (b.voltageMv > 0 && b.currentNowMa > 0) {
            b.wattageW = (b.voltageMv / 1000.0) * (b.currentNowMa / 1000.0);
        }
        return b;
    }

    public String healthText() {
        switch (health) {
            case BatteryManager.BATTERY_HEALTH_GOOD: return "Good";
            case BatteryManager.BATTERY_HEALTH_OVERHEAT: return "Overheat";
            case BatteryManager.BATTERY_HEALTH_DEAD: return "Dead";
            case BatteryManager.BATTERY_HEALTH_OVER_VOLTAGE: return "Over Voltage";
            case BatteryManager.BATTERY_HEALTH_COLD: return "Cold";
            default: return "Normal";
        }
    }

    public String plugText() {
        if (plugged == BatteryManager.BATTERY_PLUGGED_AC) return "AC Fast";
        if (plugged == BatteryManager.BATTERY_PLUGGED_USB) return "USB";
        if (plugged == BatteryManager.BATTERY_PLUGGED_WIRELESS) return "Wireless";
        return "Battery";
    }

    public String tempBadge() {
        if (temperatureExactC >= 43.0) return "Hot";
        if (temperatureExactC >= 37.0) return "Warm";
        return "Cool";
    }

    public int estimatedMinutesToTarget(int target) {
        if (!charging || percent >= target || currentNowMa <= 0 || chargeCounterUah <= 0 || percent <= 0) return -1;
        double fullUah = chargeCounterUah / (percent / 100.0);
        double needUah = fullUah * ((target - percent) / 100.0);
        double hours = needUah / (currentNowMa * 1000.0);
        int mins = (int) Math.round(hours * 60);
        return (mins > 0 && mins < 2000) ? mins : -1;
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

    public void addSession(long start, long end, int startPct, int endPct) {
        if (end <= start) return;
        try {
            JSONArray arr = new JSONArray(prefs.getString("sessions", "[]"));
            JSONObject o = new JSONObject();
            o.put("start", start);
            o.put("end", end);
            o.put("sp", startPct);
            o.put("ep", endPct);
            JSONArray out = new JSONArray();
            out.put(o);
            for (int i = 0; i < arr.length() && i < 49; i++) out.put(arr.get(i));
            prefs.edit().putString("sessions", out.toString()).apply();
        } catch (Exception ignored) {}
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
                list.add(sdf.format(new Date(o.getLong("start"))) + "  •  "
                        + sp + "% → " + ep + "% (" + gainStr + ")  •  " + mins + " min");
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
    private String subtitle = "Checking battery...";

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
        trackPaint.setStrokeWidth(16f * d);
        trackPaint.setStrokeCap(Paint.Cap.ROUND);
        trackPaint.setColor(0xFF1E293B);

        glowPaint.setStyle(Paint.Style.STROKE);
        glowPaint.setStrokeWidth(26f * d);
        glowPaint.setStrokeCap(Paint.Cap.ROUND);
        glowPaint.setColor(0x2238BDF8);

        progressPaint.setStyle(Paint.Style.STROKE);
        progressPaint.setStrokeWidth(16f * d);
        progressPaint.setStrokeCap(Paint.Cap.ROUND);

        markerPaint.setStyle(Paint.Style.FILL);
        markerPaint.setColor(0xFFF8FAFC);

        percentPaint.setColor(0xFFF8FAFC);
        percentPaint.setTextAlign(Paint.Align.CENTER);
        percentPaint.setTextSize(46f * d);
        percentPaint.setTypeface(Typeface.create(Typeface.SANS_SERIF, Typeface.BOLD));

        statusPaint.setColor(0xFF38BDF8);
        statusPaint.setTextAlign(Paint.Align.CENTER);
        statusPaint.setTextSize(14f * d);
        statusPaint.setTypeface(Typeface.create(Typeface.SANS_SERIF, Typeface.BOLD));

        subPaint.setColor(0xFF94A3B8);
        subPaint.setTextAlign(Paint.Align.CENTER);
        subPaint.setTextSize(12.5f * d);
    }

    public void update(int percent, int target, boolean isCharging, String subText) {
        this.targetPercent = target;
        this.charging = isCharging;
        this.subtitle = subText != null ? subText : "";

        if (animator != null) animator.cancel();
        animator = ValueAnimator.ofFloat(animatedPercent, percent);
        animator.setDuration(450);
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
        int size = (int) (220 * d);
        int w = resolveSize(size, widthMeasureSpec);
        int h = resolveSize(size, heightMeasureSpec);
        int min = Math.min(w, h);
        setMeasuredDimension(min, min);
    }

    @Override
    protected void onDraw(Canvas canvas) {
        super.onDraw(canvas);
        float d = getResources().getDisplayMetrics().density;
        float pad = 22f * d;
        float cx = getWidth() / 2f;
        float cy = getHeight() / 2f;
        arcRect.set(pad, pad, getWidth() - pad, getHeight() - pad);

        int accent = accentColor((int) animatedPercent);
        glowPaint.setColor((accent & 0x00FFFFFF) | 0x26000000);
        statusPaint.setColor(accent);

        float startAngle = 135f;
        float maxSweep = 270f;
        float sweep = maxSweep * (Math.max(0f, Math.min(100f, animatedPercent)) / 100f);

        canvas.drawArc(arcRect, startAngle, maxSweep, false, trackPaint);

        if (sweep > 0.5f) {
            progressPaint.setShader(new SweepGradient(cx, cy,
                    new int[]{0xFF38BDF8, accent, 0xFF10B981, 0xFF38BDF8}, null));
            canvas.drawArc(arcRect, startAngle, sweep, false, glowPaint);
            canvas.drawArc(arcRect, startAngle, sweep, false, progressPaint);
        }

        // Target percentage marker dot on the ring
        float targetAngleDeg = startAngle + maxSweep * (targetPercent / 100f);
        double rad = Math.toRadians(targetAngleDeg);
        float radius = (getWidth() - 2f * pad) / 2f;
        float mx = cx + (float) (radius * Math.cos(rad));
        float my = cy + (float) (radius * Math.sin(rad));
        canvas.drawCircle(mx, my, 5.5f * d, markerPaint);

        canvas.drawText(Math.round(animatedPercent) + "%", cx, cy + 8f * d, percentPaint);
        canvas.drawText(charging ? "⚡ CHARGING" : "● ON BATTERY", cx, cy - 34f * d, statusPaint);
        canvas.drawText(subtitle, cx, cy + 36f * d, subPaint);
    }

    private int accentColor(int pct) {
        if (pct <= 20) return 0xFFEF4444;
        if (pct < 50) return 0xFFF59E0B;
        if (pct >= 80) return 0xFF10B981;
        return 0xFF38BDF8;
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
import android.os.Build;
import android.os.IBinder;

import androidx.core.app.NotificationCompat;

import java.util.Locale;

public class BatteryMonitorService extends Service {

    public static final String ACTION_START = "ACTION_START";
    public static final String ACTION_STOP = "ACTION_STOP";
    public static final String ACTION_THEFT = "ACTION_THEFT";

    private static final String CH_MONITOR = "charging_monitor";
    private static final String CH_ALARM = "charging_alarm";
    private static final int N_MONITOR = 2001;
    private static final int N_ALARM = 2002;

    private boolean registered = false;
    private boolean targetFired, fullFired, overFired, tempFired, lowFired;
    private long sessionStart;
    private int sessionStartPct;

    private SharedPreferences prefs;
    private ChargeHistoryStore history;

    private final BroadcastReceiver batteryReceiver = new BroadcastReceiver() {
        @Override public void onReceive(Context c, Intent i) { handle(i); }
    };

    @Override
    public void onCreate() {
        super.onCreate();
        Prefs.ensureDefaults(this);
        prefs = Prefs.get(this);
        history = new ChargeHistoryStore(this);
        createChannels();
    }

    @Override
    public int onStartCommand(Intent intent, int flags, int startId) {
        String action = intent != null ? intent.getAction() : ACTION_START;
        if (ACTION_STOP.equals(action)) {
            stopMonitoring(true);
            return START_NOT_STICKY;
        }
        if (ACTION_THEFT.equals(action)) {
            startForeground(N_MONITOR, monitorNotification(BatteryInfo.read(this)));
            fireAlarm(BatteryInfo.read(this).percent, "theft");
            return START_STICKY;
        }
        startMonitoring();
        return START_STICKY;
    }

    private void startMonitoring() {
        targetFired = fullFired = overFired = tempFired = lowFired = false;
        BatteryInfo b = BatteryInfo.read(this);
        sessionStart = System.currentTimeMillis();
        sessionStartPct = b.percent;
        prefs.edit().putBoolean(Prefs.SERVICE_RUNNING, true).apply();
        if (!registered) {
            registerReceiver(batteryReceiver, new IntentFilter(Intent.ACTION_BATTERY_CHANGED));
            registered = true;
        }
        startForeground(N_MONITOR, monitorNotification(b));
    }

    private void stopMonitoring(boolean saveHistory) {
        prefs.edit().putBoolean(Prefs.SERVICE_RUNNING, false).apply();
        if (saveHistory && sessionStart > 0) {
            history.addSession(sessionStart, System.currentTimeMillis(),
                    sessionStartPct, BatteryInfo.read(this).percent);
        }
        if (registered) {
            try { unregisterReceiver(batteryReceiver); } catch (Exception ignored) {}
            registered = false;
        }
        stopForeground(STOP_FOREGROUND_REMOVE);
        stopSelf();
    }

    @Override
    public void onDestroy() {
        prefs.edit().putBoolean(Prefs.SERVICE_RUNNING, false).apply();
        if (registered) {
            try { unregisterReceiver(batteryReceiver); } catch (Exception ignored) {}
            registered = false;
        }
        super.onDestroy();
    }

    private void handle(Intent intent) {
        BatteryInfo b = BatteryInfo.from(this, intent);
        startForeground(N_MONITOR, monitorNotification(b));

        boolean monitor = prefs.getBoolean(Prefs.MONITOR_ENABLED, true);
        int target = prefs.getInt(Prefs.TARGET_PERCENT, 80);

        if (b.charging) {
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
        } else {
            if (prefs.getBoolean(Prefs.LOW_BATTERY_ENABLED, true) && !lowFired
                    && b.percent <= prefs.getInt(Prefs.LOW_BATTERY_PERCENT, 20)) {
                lowFired = true;
                fireAlarm(b.percent, "low");
            } else if (!prefs.getBoolean(Prefs.ANTITHEFT_ENABLED, false)) {
                stopMonitoring(true);
            }
        }
    }

    private void fireAlarm(int value, String type) {
        boolean isCritical = "theft".equals(type) || "temp".equals(type);
        boolean quiet = !isCritical && Prefs.isQuietNow(this);

        Intent alarmIntent = new Intent(this, AlarmActivity.class);
        alarmIntent.putExtra("percent", value);
        alarmIntent.putExtra("type", type);
        alarmIntent.putExtra("quiet", quiet);
        alarmIntent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK);

        PendingIntent pi = PendingIntent.getActivity(this, type.hashCode(), alarmIntent,
                PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE);

        String title = titleFor(type, value);
        Notification n = new NotificationCompat.Builder(this, CH_ALARM)
                .setSmallIcon(R.drawable.ic_notification)
                .setContentTitle(title)
                .setContentText(quiet ? "Quiet mode • बंद करने के लिए tap करें" : "बंद करने के लिए tap करें")
                .setPriority(NotificationCompat.PRIORITY_MAX)
                .setCategory(NotificationCompat.CATEGORY_ALARM)
                .setFullScreenIntent(pi, true)
                .setContentIntent(pi)
                .setAutoCancel(true)
                .build();

        getSystemService(NotificationManager.class).notify(N_ALARM, n);

        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.Q) startActivity(alarmIntent);
    }

    static String titleFor(String type, int value) {
        switch (type) {
            case "full": return "Battery 100% Full";
            case "over": return value + "% — Overcharging";
            case "temp": return "Overheat Alert: " + value + "°C";
            case "low": return "Low Battery: " + value + "%";
            case "theft": return "Charger Unplugged!";
            case "test": return "Test Alarm (" + value + "%)";
            default: return value + "% Target Reached";
        }
    }

    private Notification monitorNotification(BatteryInfo b) {
        PendingIntent pi = PendingIntent.getActivity(this, 1,
                new Intent(this, MainActivity.class),
                PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE);

        int target = prefs.getInt(Prefs.TARGET_PERCENT, 80);
        String text = String.format(Locale.US, "%d%% • %.1f°C • Target %d%%",
                b.percent, b.temperatureExactC, target);
        int eta = b.estimatedMinutesToTarget(target);
        if (eta > 0) text += " • ~" + eta + "m left";

        return new NotificationCompat.Builder(this, CH_MONITOR)
                .setSmallIcon(R.drawable.ic_notification)
                .setContentTitle(b.charging ? "⚡ Charging Guard Active" : "Battery Guard Active")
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
        boolean danger = "temp".equals(type) || "theft".equals(type) || "low".equals(type);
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

        // Animated glowing badge circle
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
        badge.setText("temp".equals(type) ? (value + "°C") : (value + "%"));
        badge.setTextSize(38);
        badge.setTextColor(0xFFF8FAFC);
        badge.setTypeface(Typeface.DEFAULT_BOLD);
        badge.setGravity(Gravity.CENTER);
        ringWrap.addView(badge, new FrameLayout.LayoutParams(dp(146), dp(146), Gravity.CENTER));
        root.addView(ringWrap);

        TextView title = new TextView(this);
        title.setText(BatteryMonitorService.titleFor(type, value));
        title.setTextSize(26);
        title.setTypeface(Typeface.DEFAULT_BOLD);
        title.setTextColor(0xFFF8FAFC);
        title.setGravity(Gravity.CENTER);
        root.addView(title);

        TextView msg = new TextView(this);
        msg.setText(messageFor(type));
        msg.setTextSize(15);
        msg.setTextColor(0xFFCBD5E1);
        msg.setGravity(Gravity.CENTER);
        msg.setPadding(0, dp(10), 0, dp(32));
        root.addView(msg);

        if ("theft".equals(type)) {
            EditText pinInput = new EditText(this);
            pinInput.setHint("Enter Anti-Theft PIN");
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
            unlock.setText("Unlock & Stop Alarm");
            unlock.setTextSize(16);
            unlock.setCornerRadius(dp(28));
            unlock.setBackgroundTintList(ColorStateList.valueOf(accent));
            unlock.setTextColor(0xFFFFFFFF);
            unlock.setPadding(0, dp(14), 0, dp(14));
            unlock.setOnClickListener(v -> {
                String expected = Prefs.get(this).getString(Prefs.ANTITHEFT_PIN, "1234");
                if (expected.equals(pinInput.getText().toString().trim())) {
                    stopAll();
                    finish();
                } else {
                    Toast.makeText(this, "गलत PIN! फिर से प्रयास करें", Toast.LENGTH_SHORT).show();
                }
            });
            root.addView(unlock, new LinearLayout.LayoutParams(
                    LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT));
        } else {
            MaterialButton stop = new MaterialButton(this);
            stop.setText("अलार्म बंद करें");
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
            snooze.setText("Snooze (" + snoozeMin + " min)");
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

    private String messageFor(String t) {
        switch (t) {
            case "full": return "बैटरी 100% भर गई है। बैटरी हेल्थ बचाने के लिए चार्जर निकाल लें।";
            case "over": return "टारगेट से ज़्यादा चार्ज हो रहा है, कृपया चार्जर हटाएं।";
            case "temp": return "बैटरी ज़्यादा गरम हो रही है। चार्जर हटाकर फोन ठंडा होने दें।";
            case "low": return "बैटरी कम है। कृपया चार्जर लगाएं।";
            case "theft": return "किसी ने आपका फोन चार्जर से निकाल दिया है!";
            case "test": return "यह टेस्ट अलार्म है — साउंड, वाइब्रेशन और UI सही से काम कर रहे हैं।";
            default: return "फोन को ओवरचार्ज से बचाने के लिए अब चार्जर निकाल लें।";
        }
    }

    private void startVoiceAnnouncement() {
        if (!Prefs.get(this).getBoolean(Prefs.VOICE_ANNOUNCE_ENABLED, true)) return;
        tts = new TextToSpeech(this, status -> {
            if (status == TextToSpeech.SUCCESS && tts != null) {
                tts.setLanguage(Locale.US);
                String spoken = BatteryMonitorService.titleFor(type, value) + ". Please check your charger.";
                tts.speak(spoken, TextToSpeech.QUEUE_FLUSH, null, "charge_alarm_tts");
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
        long[] pattern = {0, 600, 300, 600, 300, 900};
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
import android.content.Intent;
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

import com.google.android.material.button.MaterialButton;
import com.google.android.material.card.MaterialCardView;
import com.google.android.material.chip.Chip;
import com.google.android.material.chip.ChipGroup;
import com.google.android.material.materialswitch.MaterialSwitch;
import com.google.android.material.slider.Slider;

import java.util.List;
import java.util.Locale;

public class MainActivity extends AppCompatActivity {

    private static final int BG_DARK = 0xFF0B1120;
    private static final int CARD_BG = 0xFF131C31;
    private static final int TILE_BG = 0xFF0F172A;
    private static final int STROKE_CLR = 0xFF1E2D4A;
    private static final int TEXT_PRIMARY = 0xFFF8FAFC;
    private static final int TEXT_SUB = 0xFF94A3B8;
    private static final int ACCENT_CYAN = 0xFF38BDF8;
    private static final int ACCENT_GREEN = 0xFF10B981;
    private static final int ACCENT_AMBER = 0xFFF59E0B;
    private static final int ACCENT_RED = 0xFFEF4444;

    private SharedPreferences prefs;
    private BatteryGaugeView gaugeView;
    private TextView statusPill, tempVal, tempSub, powerVal, powerSub, voltVal, voltSub, healthVal, healthSub;
    private TextView targetLabel, ringtoneLabel;
    private Slider targetSlider;
    private MaterialButton battOptBtn;
    private LinearLayout historyContainer;

    private final Handler handler = new Handler(Looper.getMainLooper());
    private Runnable statsTicker;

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
        askNotificationPermission();
        startServiceIfCharging();
        buildUi();
    }

    private int dp(int v) {
        return Math.round(v * getResources().getDisplayMetrics().density);
    }

    private void buildUi() {
        ScrollView scroll = new ScrollView(this);
        scroll.setBackgroundColor(BG_DARK);
        scroll.setFillViewport(true);

        LinearLayout root = new LinearLayout(this);
        root.setOrientation(LinearLayout.VERTICAL);
        root.setPadding(dp(18), dp(20), dp(18), dp(36));
        scroll.addView(root);

        // 1. Top Header Bar
        LinearLayout topBar = new LinearLayout(this);
        topBar.setOrientation(LinearLayout.HORIZONTAL);
        topBar.setGravity(Gravity.CENTER_VERTICAL);
        topBar.setPadding(dp(4), 0, dp(4), dp(16));

        LinearLayout titleCol = new LinearLayout(this);
        titleCol.setOrientation(LinearLayout.VERTICAL);
        LinearLayout.LayoutParams tlp = new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f);
        titleCol.setLayoutParams(tlp);

        TextView appTitle = new TextView(this);
        appTitle.setText("Charge Alarm");
        appTitle.setTextSize(24);
        appTitle.setTypeface(Typeface.DEFAULT_BOLD);
        appTitle.setTextColor(TEXT_PRIMARY);
        titleCol.addView(appTitle);

        TextView appSub = new TextView(this);
        appSub.setText("Smart Battery Guard • v3.0");
        appSub.setTextSize(12.5f);
        appSub.setTextColor(TEXT_SUB);
        titleCol.addView(appSub);
        topBar.addView(titleCol);

        statusPill = new TextView(this);
        statusPill.setTextSize(12);
        statusPill.setTypeface(Typeface.DEFAULT_BOLD);
        statusPill.setPadding(dp(12), dp(6), dp(12), dp(6));
        topBar.addView(statusPill);
        root.addView(topBar);

        // 2. Hero Battery Card + 2x2 Telemetry Grid
        LinearLayout heroCard = addCard(root);
        heroCard.setGravity(Gravity.CENTER_HORIZONTAL);

        gaugeView = new BatteryGaugeView(this);
        heroCard.addView(gaugeView);

        LinearLayout row1 = new LinearLayout(this);
        row1.setOrientation(LinearLayout.HORIZONTAL);
        LinearLayout.LayoutParams r1lp = new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT);
        r1lp.topMargin = dp(12);
        row1.setLayoutParams(r1lp);

        tempVal = new TextView(this); tempSub = new TextView(this);
        powerVal = new TextView(this); powerSub = new TextView(this);
        row1.addView(makeTile("TEMPERATURE", tempVal, tempSub, dp(6), 0));
        row1.addView(makeTile("POWER", powerVal, powerSub, 0, dp(6)));
        heroCard.addView(row1);

        LinearLayout row2 = new LinearLayout(this);
        row2.setOrientation(LinearLayout.HORIZONTAL);
        LinearLayout.LayoutParams r2lp = new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT);
        r2lp.topMargin = dp(10);
        row2.setLayoutParams(r2lp);

        voltVal = new TextView(this); voltSub = new TextView(this);
        healthVal = new TextView(this); healthSub = new TextView(this);
        row2.addView(makeTile("VOLTAGE", voltVal, voltSub, dp(6), 0));
        row2.addView(makeTile("HEALTH", healthVal, healthSub, 0, dp(6)));
        heroCard.addView(row2);

        // 3. Target & Quick Presets Card
        LinearLayout targetCard = addCard(root);
        addCardHeader(targetCard, "Charge Target", "बैटरी की लंबी लाइफ के लिए 80%–85% बेस्ट है");

        int curTarget = clamp(prefs.getInt(Prefs.TARGET_PERCENT, 80), 10, 100);
        targetLabel = new TextView(this);
        targetLabel.setText("Alarm Target: " + curTarget + "%");
        targetLabel.setTextSize(16);
        targetLabel.setTypeface(Typeface.DEFAULT_BOLD);
        targetLabel.setTextColor(ACCENT_CYAN);
        targetLabel.setPadding(0, dp(8), 0, dp(4));
        targetCard.addView(targetLabel);

        ChipGroup presets = new ChipGroup(this);
        presets.setChipSpacingHorizontal(dp(8));
        int[] presetVals = {80, 85, 90, 95, 100};
        for (int pv : presetVals) {
            Chip chip = new Chip(this);
            chip.setText(pv + "%");
            chip.setChipBackgroundColor(ColorStateList.valueOf(TILE_BG));
            chip.setChipStrokeColor(ColorStateList.valueOf(STROKE_CLR));
            chip.setChipStrokeWidth(dp(1));
            chip.setTextColor(TEXT_PRIMARY);
            chip.setOnClickListener(v -> {
                prefs.edit().putInt(Prefs.TARGET_PERCENT, pv).apply();
                targetSlider.setValue(pv);
                targetLabel.setText("Alarm Target: " + pv + "%");
                refreshStats();
            });
            presets.addView(chip);
        }
        targetCard.addView(presets);

        targetSlider = createSlider(10, 100, 1, curTarget, val -> {
            prefs.edit().putInt(Prefs.TARGET_PERCENT, val).apply();
            targetLabel.setText("Alarm Target: " + val + "%");
            refreshStats();
        });
        targetCard.addView(targetSlider);

        addSwitchRow(targetCard, "Target Charge Alarm", "तय % पर पहुँचते ही अलार्म बजे", Prefs.MONITOR_ENABLED, null);
        addSwitchRow(targetCard, "Full Charge (100%) Alarm", "100% पूरा होने पर अलग से अलर्ट", Prefs.FULL_CHARGE_ALARM, null);
        addSwitchRow(targetCard, "Overcharge Reminder", "टारगेट से +5% ज़्यादा होने पर याद दिलाए", Prefs.OVERCHARGE_REMINDER, null);
        addSwitchRow(targetCard, "Smart Quiet Hours (11 PM – 7 AM)", "रात में तेज़ सायरन की जगह शांत वाइब्रेशन", Prefs.QUIET_HOURS_ENABLED, null);

        // 4. Battery Safety & Anti-Theft Card
        LinearLayout safetyCard = addCard(root);
        addCardHeader(safetyCard, "Safety & Anti-Theft", "ओवरहीट, लो बैटरी और चार्जर चोरी से सुरक्षा");

        addSwitchRow(safetyCard, "Low Battery Alarm", "बैटरी कम होने पर अलर्ट दे", Prefs.LOW_BATTERY_ENABLED, null);
        addSliderRow(safetyCard, "Low Battery Limit", Prefs.LOW_BATTERY_PERCENT, 5, 50, 1, "%");

        addSwitchRow(safetyCard, "Overheat Warning", "बैटरी ज़्यादा गरम होने पर अलार्म", Prefs.TEMP_WARNING_ENABLED, null);
        addSliderRow(safetyCard, "Temperature Limit", Prefs.TEMP_WARNING_LEVEL, 35, 60, 1, "°C");

        addSwitchRow(safetyCard, "Anti-Theft Charger Guard", "चार्जर निकलते ही PIN-लॉक अलार्म बजे", Prefs.ANTITHEFT_ENABLED, null);

        MaterialButton pinBtn = makeOutlinedButton("Change Anti-Theft PIN (Default: 1234)");
        pinBtn.setOnClickListener(v -> showPinDialog());
        safetyCard.addView(pinBtn);

        // 5. Alarm Experience Card
        LinearLayout alarmCard = addCard(root);
        addCardHeader(alarmCard, "Alarm Experience", "साउंड, वॉइस अनाउंसमेंट और वाइब्रेशन कंट्रोल");

        ringtoneLabel = new TextView(this);
        ringtoneLabel.setTextSize(13);
        ringtoneLabel.setTextColor(TEXT_SUB);
        ringtoneLabel.setPadding(0, dp(4), 0, dp(8));
        updateRingtoneLabel();
        alarmCard.addView(ringtoneLabel);

        MaterialButton pickTone = makeOutlinedButton("🎵 Custom Alarm Tone चुनें");
        pickTone.setOnClickListener(v -> pickRingtone());
        alarmCard.addView(pickTone);

        addSwitchRow(alarmCard, "Voice Announcement (TTS)", "अलार्म के साथ बैटरी लेवल बोलकर बताए", Prefs.VOICE_ANNOUNCE_ENABLED, null);
        addSwitchRow(alarmCard, "Vibration Pattern", "तेज़ वाइब्रेशन अलर्ट", Prefs.VIBRATE_ENABLED, null);
        addSwitchRow(alarmCard, "Rising Volume", "आवाज़ धीरे-धीरे तेज़ हो", Prefs.RISING_VOLUME, null);
        addSwitchRow(alarmCard, "Flashlight Blink", "अलार्म के समय कैमरा फ्लैश ब्लिंक करे", Prefs.FLASHLIGHT_ENABLED, null);
        addSliderRow(alarmCard, "Auto-Stop Timer", Prefs.AUTO_STOP_SECONDS, 15, 300, 15, "s");
        addSliderRow(alarmCard, "Snooze Duration", Prefs.SNOOZE_MINUTES, 1, 30, 1, " min");

        // 6. Quick Actions & System Permissions Card
        LinearLayout actionCard = addCard(root);
        addCardHeader(actionCard, "Quick Controls", "बैकग्राउंड सर्विस, टेस्ट अलार्म और परमिशन");

        LinearLayout btnRow = new LinearLayout(this);
        btnRow.setOrientation(LinearLayout.HORIZONTAL);

        MaterialButton startBtn = makeFilledButton("Start Guard", ACCENT_CYAN, 0xFF061523);
        startBtn.setOnClickListener(v -> {
            Intent i = new Intent(this, BatteryMonitorService.class);
            i.setAction(BatteryMonitorService.ACTION_START);
            ContextCompat.startForegroundService(this, i);
            Toast.makeText(this, "Battery Guard शुरू हो गया", Toast.LENGTH_SHORT).show();
            handler.postDelayed(this::refreshStats, 400);
        });
        LinearLayout.LayoutParams b1lp = new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f);
        b1lp.rightMargin = dp(6);
        btnRow.addView(startBtn, b1lp);

        MaterialButton testBtn = makeFilledButton("Test Alarm", ACCENT_GREEN, 0xFF042016);
        testBtn.setOnClickListener(v -> {
            Intent a = new Intent(this, AlarmActivity.class);
            a.putExtra("percent", BatteryInfo.read(this).percent);
            a.putExtra("type", "test");
            startActivity(a);
        });
        LinearLayout.LayoutParams b2lp = new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f);
        b2lp.leftMargin = dp(6);
        btnRow.addView(testBtn, b2lp);
        actionCard.addView(btnRow);

        battOptBtn = makeOutlinedButton("Battery Optimization बंद करें");
        battOptBtn.setOnClickListener(v -> openBatterySettings());
        actionCard.addView(battOptBtn);

        MaterialButton notifBtn = makeOutlinedButton("Notification Settings");
        notifBtn.setOnClickListener(v -> openNotificationSettings());
        actionCard.addView(notifBtn);

        // 7. Charging History Card
        LinearLayout histCard = addCard(root);
        LinearLayout histHead = new LinearLayout(this);
        histHead.setOrientation(LinearLayout.HORIZONTAL);
        histHead.setGravity(Gravity.CENTER_VERTICAL);

        TextView hTitle = new TextView(this);
        hTitle.setText("Charging History");
        hTitle.setTextSize(18);
        hTitle.setTypeface(Typeface.DEFAULT_BOLD);
        hTitle.setTextColor(TEXT_PRIMARY);
        histHead.addView(hTitle, new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f));

        MaterialButton clearBtn = new MaterialButton(this, null, com.google.android.material.R.attr.borderlessButtonStyle);
        clearBtn.setText("Clear");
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

        setContentView(scroll);
    }

    private LinearLayout addCard(LinearLayout parent) {
        MaterialCardView card = new MaterialCardView(this);
        card.setCardBackgroundColor(CARD_BG);
        card.setStrokeColor(STROKE_CLR);
        card.setStrokeWidth(dp(1));
        card.setRadius(dp(20));
        card.setCardElevation(0);

        LinearLayout.LayoutParams clp = new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT);
        clp.bottomMargin = dp(14);
        card.setLayoutParams(clp);

        LinearLayout inner = new LinearLayout(this);
        inner.setOrientation(LinearLayout.VERTICAL);
        inner.setPadding(dp(18), dp(16), dp(18), dp(16));
        card.addView(inner);
        parent.addView(card);
        return inner;
    }

    private void addCardHeader(LinearLayout parent, String title, String sub) {
        TextView t = new TextView(this);
        t.setText(title);
        t.setTextSize(18);
        t.setTypeface(Typeface.DEFAULT_BOLD);
        t.setTextColor(TEXT_PRIMARY);
        parent.addView(t);

        TextView s = new TextView(this);
        s.setText(sub);
        s.setTextSize(12.5f);
        s.setTextColor(TEXT_SUB);
        s.setPadding(0, dp(2), 0, dp(10));
        parent.addView(s);
    }

    private View makeTile(String label, TextView valTv, TextView subTv, int rightMargin, int leftMargin) {
        LinearLayout box = new LinearLayout(this);
        box.setOrientation(LinearLayout.VERTICAL);
        box.setPadding(dp(14), dp(12), dp(14), dp(12));
        GradientDrawable bg = new GradientDrawable();
        bg.setColor(TILE_BG);
        bg.setCornerRadius(dp(14));
        bg.setStroke(dp(1), STROKE_CLR);
        box.setBackground(bg);

        LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f);
        lp.rightMargin = rightMargin;
        lp.leftMargin = leftMargin;
        box.setLayoutParams(lp);

        TextView lbl = new TextView(this);
        lbl.setText(label);
        lbl.setTextSize(10.5f);
        lbl.setTypeface(Typeface.DEFAULT_BOLD);
        lbl.setTextColor(TEXT_SUB);
        box.addView(lbl);

        valTv.setText("--");
        valTv.setTextSize(18);
        valTv.setTypeface(Typeface.DEFAULT_BOLD);
        valTv.setTextColor(TEXT_PRIMARY);
        valTv.setPadding(0, dp(4), 0, dp(2));
        box.addView(valTv);

        subTv.setText("");
        subTv.setTextSize(11.5f);
        subTv.setTextColor(ACCENT_CYAN);
        box.addView(subTv);
        return box;
    }

    private void addSwitchRow(LinearLayout parent, String title, String sub, String key, Runnable onToggle) {
        LinearLayout row = new LinearLayout(this);
        row.setOrientation(LinearLayout.HORIZONTAL);
        row.setGravity(Gravity.CENTER_VERTICAL);
        row.setPadding(0, dp(8), 0, dp(8));

        LinearLayout textCol = new LinearLayout(this);
        textCol.setOrientation(LinearLayout.VERTICAL);
        LinearLayout.LayoutParams tlp = new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f);
        tlp.rightMargin = dp(12);
        textCol.setLayoutParams(tlp);

        TextView t = new TextView(this);
        t.setText(title);
        t.setTextSize(15);
        t.setTypeface(Typeface.DEFAULT_BOLD);
        t.setTextColor(TEXT_PRIMARY);
        textCol.addView(t);

        TextView s = new TextView(this);
        s.setText(sub);
        s.setTextSize(12);
        s.setTextColor(TEXT_SUB);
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
        slider.setTrackActiveTintList(ColorStateList.valueOf(ACCENT_CYAN));
        slider.setTrackInactiveTintList(ColorStateList.valueOf(0xFF1E293B));
        slider.setThumbTintList(ColorStateList.valueOf(ACCENT_CYAN));
        slider.addOnChangeListener((s, value, fromUser) -> onChange.accept(Math.round(value)));
        return slider;
    }

    private void addSliderRow(LinearLayout parent, String label, String key, int min, int max, int step, String suffix) {
        int cur = clamp(prefs.getInt(key, min), min, max);
        TextView tv = new TextView(this);
        tv.setText(label + ": " + cur + suffix);
        tv.setTextSize(13.5f);
        tv.setTextColor(ACCENT_CYAN);
        tv.setPadding(0, dp(6), 0, 0);
        parent.addView(tv);

        Slider slider = createSlider(min, max, step, cur, val -> {
            tv.setText(label + ": " + val + suffix);
            prefs.edit().putInt(key, val).apply();
        });
        parent.addView(slider);
    }

    private MaterialButton makeFilledButton(String text, int bgColor, int textColor) {
        MaterialButton b = new MaterialButton(this);
        b.setText(text);
        b.setTextSize(14);
        b.setCornerRadius(dp(14));
        b.setBackgroundTintList(ColorStateList.valueOf(bgColor));
        b.setTextColor(textColor);
        b.setPadding(0, dp(12), 0, dp(12));
        return b;
    }

    private MaterialButton makeOutlinedButton(String text) {
        MaterialButton b = new MaterialButton(this, null, com.google.android.material.R.attr.materialButtonOutlinedStyle);
        b.setText(text);
        b.setTextSize(13.5f);
        b.setCornerRadius(dp(14));
        b.setTextColor(TEXT_PRIMARY);
        b.setStrokeColor(ColorStateList.valueOf(STROKE_CLR));
        LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT);
        lp.topMargin = dp(8);
        b.setLayoutParams(lp);
        return b;
    }

    private void showPinDialog() {
        EditText input = new EditText(this);
        input.setInputType(InputType.TYPE_CLASS_NUMBER | InputType.TYPE_NUMBER_VARIATION_PASSWORD);
        input.setHint("4-digit PIN");
        input.setText(prefs.getString(Prefs.ANTITHEFT_PIN, "1234"));
        new AlertDialog.Builder(this)
                .setTitle("Anti-Theft PIN")
                .setMessage("चार्जर निकलने पर अलार्म बंद करने के लिए नया PIN सेट करें:")
                .setView(input)
                .setPositiveButton("Save", (d, w) -> {
                    String pin = input.getText().toString().trim();
                    if (pin.length() >= 4) {
                        prefs.edit().putString(Prefs.ANTITHEFT_PIN, pin).apply();
                        Toast.makeText(this, "PIN अपडेट हो गया", Toast.LENGTH_SHORT).show();
                    } else {
                        Toast.makeText(this, "कम से कम 4 अंकों का PIN डालें", Toast.LENGTH_SHORT).show();
                    }
                })
                .setNegativeButton("Cancel", null)
                .show();
    }

    private void pickRingtone() {
        Intent i = new Intent(RingtoneManager.ACTION_RINGTONE_PICKER);
        i.putExtra(RingtoneManager.EXTRA_RINGTONE_TYPE, RingtoneManager.TYPE_ALARM);
        i.putExtra(RingtoneManager.EXTRA_RINGTONE_TITLE, "Alarm Tone चुनें");
        String cur = prefs.getString(Prefs.ALARM_RINGTONE_URI, "");
        if (!cur.isEmpty()) i.putExtra(RingtoneManager.EXTRA_RINGTONE_EXISTING_URI, Uri.parse(cur));
        ringtoneLauncher.launch(i);
    }

    private void updateRingtoneLabel() {
        String cur = prefs.getString(Prefs.ALARM_RINGTONE_URI, "");
        String name = "System Default Alarm";
        if (cur != null && !cur.isEmpty()) {
            try {
                Ringtone r = RingtoneManager.getRingtone(this, Uri.parse(cur));
                if (r != null) name = r.getTitle(this);
            } catch (Exception ignored) {}
        }
        ringtoneLabel.setText("Selected Tone: " + name);
    }

    private void renderHistory() {
        historyContainer.removeAllViews();
        ChargeHistoryStore store = new ChargeHistoryStore(this);
        List<String> items = store.formatted();
        if (items.isEmpty()) {
            TextView empty = new TextView(this);
            empty.setText("अभी कोई चार्जिंग हिस्ट्री नहीं है। चार्जर कनेक्ट करने पर सेशन अपने-आप सेव होंगे।");
            empty.setTextSize(13);
            empty.setTextColor(TEXT_SUB);
            empty.setPadding(0, dp(6), 0, dp(4));
            historyContainer.addView(empty);
            return;
        }
        TextView summary = new TextView(this);
        summary.setText("Sessions: " + store.count() + "  •  Avg Gain: +" + store.averageGain() + "%");
        summary.setTextSize(12.5f);
        summary.setTextColor(ACCENT_GREEN);
        summary.setPadding(0, 0, 0, dp(10));
        historyContainer.addView(summary);

        for (String item : items) {
            TextView row = new TextView(this);
            row.setText(item);
            row.setTextSize(13);
            row.setTextColor(TEXT_PRIMARY);
            row.setPadding(dp(12), dp(10), dp(12), dp(10));
            GradientDrawable bg = new GradientDrawable();
            bg.setColor(TILE_BG);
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
        updateBatteryOptButton();
        renderHistory();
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
        String sub = eta > 0 ? ("~" + eta + " min to " + target + "%") : ("Target: " + target + "%");
        gaugeView.update(b.percent, target, b.charging, sub);

        boolean active = prefs.getBoolean(Prefs.SERVICE_RUNNING, false);
        GradientDrawable pillBg = new GradientDrawable();
        pillBg.setCornerRadius(dp(20));
        pillBg.setColor(active ? 0x2610B981 : 0x2694A3B8);
        pillBg.setStroke(dp(1), active ? ACCENT_GREEN : STROKE_CLR);
        statusPill.setBackground(pillBg);
        statusPill.setText(active ? "● ACTIVE" : "○ STANDBY");
        statusPill.setTextColor(active ? ACCENT_GREEN : TEXT_SUB);

        tempVal.setText(String.format(Locale.US, "%.1f°C", b.temperatureExactC));
        tempSub.setText(b.tempBadge());
        tempSub.setTextColor(b.temperatureExactC >= 43 ? ACCENT_RED : (b.temperatureExactC >= 37 ? ACCENT_AMBER : ACCENT_GREEN));

        powerVal.setText(b.wattageW > 0.1 ? String.format(Locale.US, "%.1f W", b.wattageW) : (b.currentNowMa + " mA"));
        powerSub.setText(b.currentNowMa + " mA");

        voltVal.setText(String.format(Locale.US, "%.2f V", b.voltageMv / 1000.0));
        voltSub.setText(b.plugText());

        healthVal.setText(b.healthText());
        healthSub.setText("Good".equals(b.healthText()) ? "Optimal" : "Check Battery");
        healthSub.setTextColor("Good".equals(b.healthText()) ? ACCENT_GREEN : ACCENT_AMBER);
    }

    private void updateBatteryOptButton() {
        PowerManager pm = (PowerManager) getSystemService(POWER_SERVICE);
        if (pm != null && pm.isIgnoringBatteryOptimizations(getPackageName())) {
            battOptBtn.setText("✓ Battery Optimization Exempted");
            battOptBtn.setTextColor(ACCENT_GREEN);
        } else {
            battOptBtn.setText("Battery Optimization बंद करें (Recommended)");
            battOptBtn.setTextColor(TEXT_PRIMARY);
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

    private void startServiceIfCharging() {
        if (BatteryInfo.read(this).charging) {
            Intent i = new Intent(this, BatteryMonitorService.class);
            i.setAction(BatteryMonitorService.ACTION_START);
            ContextCompat.startForegroundService(this, i);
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
Charge Alarm 3.0 — Smart Battery Guard

What's New in 3.0:
- Modern Material 3 Dark UI with animated Circular Battery Gauge
- Brand-new Adaptive Launcher Icon & monochrome status-bar icon
- Live 4-tile Telemetry Grid (Temperature, Wattage/Current, Voltage/Source, Health)
- Quick Target Presets (80%, 85%, 90%, 95%, 100%) + smooth Material Sliders
- Custom Alarm Tone Picker + Voice Announcement (TTS)
- Smart Quiet Hours (11 PM – 7 AM)
- Anti-Theft Charger Guard with customizable 4-digit PIN lock
- 1-Tap Test Alarm button & Battery Optimization status indicator
- Enhanced Charging History with session gain insights & Clear button
EOF
