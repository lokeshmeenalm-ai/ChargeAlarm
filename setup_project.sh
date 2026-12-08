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
        versionCode 4
        versionName '4.0'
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
    <uses-permission android:name="android.permission.SYSTEM_ALERT_WINDOW" />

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
            android:launchMode="singleTop"
            android:showWhenLocked="true"
            android:turnScreenOn="true"
            android:excludeFromRecents="true" />

        <activity
            android:name=".MainActivity"
            android:exported="true"
            android:launchMode="singleTask">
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

cat > "app/src/main/res/drawable/ic_tab_monitor.xml" <<'EOF'
<vector xmlns:android="http://schemas.android.com/apk/res/android"
    android:width="24dp" android:height="24dp"
    android:viewportWidth="24" android:viewportHeight="24">
    <path android:fillColor="#FFFFFF"
        android:pathData="M13,2 L4,14 H11 L10,22 L20,10 H13 Z" />
</vector>
EOF

cat > "app/src/main/res/drawable/ic_tab_alarms.xml" <<'EOF'
<vector xmlns:android="http://schemas.android.com/apk/res/android"
    android:width="24dp" android:height="24dp"
    android:viewportWidth="24" android:viewportHeight="24">
    <path android:fillColor="#FFFFFF"
        android:pathData="M12,22c1.1,0 2,-0.9 2,-2h-4c0,1.1 0.9,2 2,2zM18,16v-5c0,-3.07 -1.63,-5.64 -4.5,-6.32V4c0,-0.83 -0.67,-1.5 -1.5,-1.5s-1.5,0.67 -1.5,1.5v0.68C7.64,5.36 6,7.92 6,11v5l-2,2v1h16v-1l-2,-2z" />
</vector>
EOF

cat > "app/src/main/res/drawable/ic_tab_safety.xml" <<'EOF'
<vector xmlns:android="http://schemas.android.com/apk/res/android"
    android:width="24dp" android:height="24dp"
    android:viewportWidth="24" android:viewportHeight="24">
    <path android:fillColor="#FFFFFF"
        android:pathData="M12,1 L3,5v6c0,5.55 3.84,10.74 9,12 5.16,-1.26 9,-6.45 9,-12V5l-9,-4z" />
</vector>
EOF

cat > "app/src/main/res/drawable/ic_tab_history.xml" <<'EOF'
<vector xmlns:android="http://schemas.android.com/apk/res/android"
    android:width="24dp" android:height="24dp"
    android:viewportWidth="24" android:viewportHeight="24">
    <path android:fillColor="#FFFFFF"
        android:pathData="M13,3a9,9 0,0 0,-9 9H1l3.89,3.89 0.07,0.14L9,12H6c0,-3.87 3.13,-7 7,-7s7,3.13 7,7 -3.13,7 -7,7c-1.93,0 -3.68,-0.79 -4.94,-2.06l-1.42,1.42A8.954,8.954 0,0 0,13 21a9,9 0,0 0,0 -18zm-1,5v5l4.28,2.54 0.72,-1.21 -3.5,-2.08V8H12z" />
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
        android:title="Auto &amp; Safe" />
    <item
        android:id="@+id/nav_history"
        android:icon="@drawable/ic_tab_history"
        android:title="History" />
</menu>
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
    public static final String SLOW_CHARGER_ALERT = "slow_charger_alert";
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
    public static final String AUTO_OPEN_ON_PLUG = "auto_open_on_plug";
    public static final String AUTO_CLOSE_ON_UNPLUG = "auto_close_on_unplug";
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
        if (!p.contains(FULL_CHARGE_ALARM)) e.putBoolean(FULL_CHARGE_ALARM, true);
        if (!p.contains(OVERCHARGE_REMINDER)) e.putBoolean(OVERCHARGE_REMINDER, true);
        if (!p.contains(SLOW_CHARGER_ALERT)) e.putBoolean(SLOW_CHARGER_ALERT, true);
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
        if (!p.contains(AUTO_OPEN_ON_PLUG)) e.putBoolean(AUTO_OPEN_ON_PLUG, true);
        if (!p.contains(AUTO_CLOSE_ON_UNPLUG)) e.putBoolean(AUTO_CLOSE_ON_UNPLUG, true);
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
                    || b.status == BatteryManager.BATTERY_STATUS_FULL
                    || b.plugged != 0;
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
        if (plugged == BatteryManager.BATTERY_PLUGGED_AC) return "AC Adapter";
        if (plugged == BatteryManager.BATTERY_PLUGGED_USB) return "USB Port";
        if (plugged == BatteryManager.BATTERY_PLUGGED_WIRELESS) return "Wireless";
        return "Unplugged";
    }

    public String speedLabel() {
        if (!charging) return "Idle";
        if (wattageW >= 25.0) return "⚡ Super Fast";
        if (wattageW >= 12.0) return "⚡ Fast Charge";
        if (wattageW >= 5.0 || currentNowMa >= 1000) return "Normal";
        if (currentNowMa > 0) return "Slow Cable";
        return "Charging";
    }

    public String tempBadge() {
        if (temperatureExactC >= 43.0) return "Hot";
        if (temperatureExactC >= 37.0) return "Warm";
        return "Cool";
    }

    public int estimatedFullCapacityMah() {
        if (chargeCounterUah <= 0 || percent <= 5) return -1;
        int mah = (int) Math.round((chargeCounterUah / 1000.0) / (percent / 100.0));
        return (mah >= 1000 && mah <= 15000) ? mah : -1;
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

cat > "app/src/main/java/$PKG_DIR/PowerReceiver.java" <<'EOF'
package com.chargealarm.app;

import android.content.BroadcastReceiver;
import android.content.Context;
import android.content.Intent;
import android.os.Build;
import android.provider.Settings;

import androidx.core.content.ContextCompat;

public class PowerReceiver extends BroadcastReceiver {
    @Override
    public void onReceive(Context context, Intent intent) {
        if (intent == null || intent.getAction() == null) return;
        Prefs.ensureDefaults(context);
        String action = intent.getAction();

        if (Intent.ACTION_POWER_CONNECTED.equals(action)) {
            Intent s = new Intent(context, BatteryMonitorService.class);
            s.setAction(BatteryMonitorService.ACTION_START);
            ContextCompat.startForegroundService(context, s);

            boolean autoOpen = Prefs.get(context).getBoolean(Prefs.AUTO_OPEN_ON_PLUG, true);
            if (autoOpen && canAutoLaunch(context)) {
                Intent open = new Intent(context, MainActivity.class);
                open.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK | Intent.FLAG_ACTIVITY_SINGLE_TOP);
                open.putExtra("from_charger", true);
                try {
                    context.startActivity(open);
                } catch (Exception ignored) {}
            }
        } else if (Intent.ACTION_POWER_DISCONNECTED.equals(action)) {
            boolean antitheft = Prefs.get(context).getBoolean(Prefs.ANTITHEFT_ENABLED, false);
            if (antitheft) {
                Intent s = new Intent(context, BatteryMonitorService.class);
                s.setAction(BatteryMonitorService.ACTION_THEFT);
                ContextCompat.startForegroundService(context, s);
            } else {
                // Zero-RAM instant shutdown: stop service cleanly without waking a new FGS
                context.stopService(new Intent(context, BatteryMonitorService.class));
                Prefs.get(context).edit().putBoolean(Prefs.SERVICE_RUNNING, false).apply();

                if (Prefs.get(context).getBoolean(Prefs.AUTO_CLOSE_ON_UNPLUG, true)) {
                    Intent close = new Intent(Prefs.ACTION_CLOSE_APP);
                    close.setPackage(context.getPackageName());
                    context.sendBroadcast(close);
                }
            }
        }
    }

    public static boolean canAutoLaunch(Context context) {
        return Build.VERSION.SDK_INT < Build.VERSION_CODES.Q || Settings.canDrawOverlays(context);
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
    private static final int N_SLOW = 2003;

    private boolean registered = false;
    private boolean targetFired, fullFired, overFired, tempFired, slowFired;
    private boolean sessionSaved = false;
    private long sessionStart;
    private int sessionStartPct;
    private int peakTempC;
    private String sessionPlug = "AC";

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
            // Strict Zero-RAM rule: never stay alive when not charging
            stopMonitoring();
            return START_NOT_STICKY;
        }
        startMonitoring(b);
        return START_NOT_STICKY;
    }

    private void startMonitoring(BatteryInfo b) {
        targetFired = fullFired = overFired = tempFired = slowFired = false;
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
        startForeground(N_MONITOR, monitorNotification(b));
    }

    private void saveHistoryOnce() {
        if (!sessionSaved && sessionStart > 0) {
            sessionSaved = true;
            history.addSession(sessionStart, System.currentTimeMillis(),
                    sessionStartPct, BatteryInfo.read(this).percent, peakTempC, sessionPlug);
        }
    }

    private void stopMonitoring() {
        saveHistoryOnce();
        prefs.edit().putBoolean(Prefs.SERVICE_RUNNING, false).apply();
        if (registered) {
            try { unregisterReceiver(batteryReceiver); } catch (Exception ignored) {}
            registered = false;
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

        startForeground(N_MONITOR, monitorNotification(b));

        boolean monitor = prefs.getBoolean(Prefs.MONITOR_ENABLED, true);
        int target = prefs.getInt(Prefs.TARGET_PERCENT, 80);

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
        if (prefs.getBoolean(Prefs.SLOW_CHARGER_ALERT, true) && !slowFired
                && (System.currentTimeMillis() - sessionStart) > 30000
                && b.percent < 90 && b.currentNowMa > 0 && b.currentNowMa < 450) {
            slowFired = true;
            notifySlowCharger(b.currentNowMa);
        }
    }

    private void notifySlowCharger(int ma) {
        Notification n = new NotificationCompat.Builder(this, CH_ALARM)
                .setSmallIcon(R.drawable.ic_notification)
                .setContentTitle("Slow Charging Detected (" + ma + " mA)")
                .setContentText("आपका केबल या एडॉप्टर बहुत धीमा चार्ज कर रहा है।")
                .setPriority(NotificationCompat.PRIORITY_DEFAULT)
                .setAutoCancel(true)
                .build();
        getSystemService(NotificationManager.class).notify(N_SLOW, n);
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

        if (PowerReceiver.canAutoLaunch(this)) {
            try { startActivity(alarmIntent); } catch (Exception ignored) {}
        }
    }

    static String titleFor(String type, int value) {
        switch (type) {
            case "full": return "Battery 100% Full";
            case "over": return value + "% — Overcharging";
            case "temp": return "Overheat Alert: " + value + "°C";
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
        String text = String.format(Locale.US, "%d%% • %.1f°C • %s • Target %d%%",
                b.percent, b.temperatureExactC, b.speedLabel(), target);
        int eta = b.estimatedMinutesToTarget(target);
        if (eta > 0) text += " • ~" + eta + "m";

        return new NotificationCompat.Builder(this, CH_MONITOR)
                .setSmallIcon(R.drawable.ic_notification)
                .setContentTitle("⚡ ChargeAlarm Active (Auto-stops on unplug)")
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
        boolean danger = "temp".equals(type) || "theft".equals(type);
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
                    // Clean zero-RAM shutdown after unlocking anti-theft
                    stopService(new Intent(this, BatteryMonitorService.class));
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

    private static final int BG_DARK = 0xFF0B1120;
    private static final int NAV_BG = 0xFF0F172A;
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
    private TextView statusPill, ramStatusText, capacityText;
    private TextView tempVal, tempSub, powerVal, powerSub, voltVal, voltSub, healthVal, healthSub;
    private TextView targetLabel, ringtoneLabel;
    private TextView kpiSessions, kpiGain, kpiAvgTime;
    private Slider targetSlider;
    private MaterialButton overlayBtn, battOptBtn;
    private LinearLayout historyContainer;

    private View tabMonitor, tabAlarms, tabSafety, tabHistory;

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
        askNotificationPermission();
        syncServiceWithChargerState();
        buildUi();

        ContextCompat.registerReceiver(this, closeAppReceiver,
                new IntentFilter(Prefs.ACTION_CLOSE_APP), ContextCompat.RECEIVER_NOT_EXPORTED);
        closeReceiverRegistered = true;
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
        shell.setBackgroundColor(BG_DARK);

        // Fixed Top Header Bar
        LinearLayout topBar = new LinearLayout(this);
        topBar.setOrientation(LinearLayout.HORIZONTAL);
        topBar.setGravity(Gravity.CENTER_VERTICAL);
        topBar.setPadding(dp(18), dp(14), dp(18), dp(10));

        LinearLayout titleCol = new LinearLayout(this);
        titleCol.setOrientation(LinearLayout.VERTICAL);
        titleCol.setLayoutParams(new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f));

        TextView appTitle = new TextView(this);
        appTitle.setText("ChargeAlarm");
        appTitle.setTextSize(21);
        appTitle.setTypeface(Typeface.DEFAULT_BOLD);
        appTitle.setTextColor(TEXT_PRIMARY);
        titleCol.addView(appTitle);

        TextView appSub = new TextView(this);
        appSub.setText("Zero-RAM Auto Guard • v4.0");
        appSub.setTextSize(11.5f);
        appSub.setTextColor(TEXT_SUB);
        titleCol.addView(appSub);
        topBar.addView(titleCol);

        statusPill = new TextView(this);
        statusPill.setTextSize(11);
        statusPill.setTypeface(Typeface.DEFAULT_BOLD);
        statusPill.setPadding(dp(10), dp(5), dp(10), dp(5));
        topBar.addView(statusPill);

        MaterialButton testTopBtn = new MaterialButton(this, null, com.google.android.material.R.attr.materialButtonOutlinedStyle);
        testTopBtn.setText("Test");
        testTopBtn.setTextSize(12);
        testTopBtn.setTextColor(ACCENT_CYAN);
        testTopBtn.setStrokeColor(ColorStateList.valueOf(STROKE_CLR));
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

        // Tab Content Container (fills remaining height cleanly)
        FrameLayout content = new FrameLayout(this);
        content.setLayoutParams(new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, 0, 1f));

        tabMonitor = buildMonitorTab();
        tabAlarms = buildAlarmsTab();
        tabSafety = buildSafetyTab();
        tabHistory = buildHistoryTab();

        tabAlarms.setVisibility(View.GONE);
        tabSafety.setVisibility(View.GONE);
        tabHistory.setVisibility(View.GONE);

        content.addView(tabMonitor);
        content.addView(tabAlarms);
        content.addView(tabSafety);
        content.addView(tabHistory);
        shell.addView(content);

        // Fixed Modern Bottom Navigation Bar
        View divider = new View(this);
        divider.setBackgroundColor(STROKE_CLR);
        shell.addView(divider, new LinearLayout.LayoutParams(LinearLayout.LayoutParams.MATCH_PARENT, dp(1)));

        BottomNavigationView nav = new BottomNavigationView(this);
        nav.setBackgroundColor(NAV_BG);
        nav.inflateMenu(R.menu.bottom_nav_menu);
        nav.setLabelVisibilityMode(NavigationBarView.LABEL_VISIBILITY_LABELED);
        int[][] states = new int[][]{new int[]{android.R.attr.state_checked}, new int[]{}};
        int[] colors = new int[]{ACCENT_CYAN, TEXT_SUB};
        ColorStateList navColors = new ColorStateList(states, colors);
        nav.setItemIconTintList(navColors);
        nav.setItemTextColor(navColors);
        nav.setItemActiveIndicatorColor(ColorStateList.valueOf(0x2238BDF8));

        nav.setOnItemSelectedListener(item -> {
            int id = item.getItemId();
            tabMonitor.setVisibility(id == R.id.nav_monitor ? View.VISIBLE : View.GONE);
            tabAlarms.setVisibility(id == R.id.nav_alarms ? View.VISIBLE : View.GONE);
            tabSafety.setVisibility(id == R.id.nav_safety ? View.VISIBLE : View.GONE);
            tabHistory.setVisibility(id == R.id.nav_history ? View.VISIBLE : View.GONE);
            if (id == R.id.nav_history) renderHistory();
            if (id == R.id.nav_safety) updatePermissionButtons();
            return true;
        });
        shell.addView(nav, new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT));

        setContentView(shell);
    }

    // TAB 1: Zero-Scroll Live Monitor Dashboard
    private View buildMonitorTab() {
        LinearLayout col = new LinearLayout(this);
        col.setOrientation(LinearLayout.VERTICAL);
        col.setPadding(dp(16), dp(4), dp(16), dp(10));
        col.setGravity(Gravity.CENTER_HORIZONTAL);

        // Gauge Area (flexible weight so it never overflows any screen)
        LinearLayout gaugeWrap = new LinearLayout(this);
        gaugeWrap.setGravity(Gravity.CENTER);
        gaugeWrap.setLayoutParams(new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, 0, 1f));
        gaugeView = new BatteryGaugeView(this);
        gaugeWrap.addView(gaugeView);
        col.addView(gaugeWrap);

        // Compact 2x2 Telemetry Grid
        LinearLayout row1 = new LinearLayout(this);
        row1.setOrientation(LinearLayout.HORIZONTAL);
        LinearLayout.LayoutParams r1lp = new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT);
        r1lp.bottomMargin = dp(8);
        row1.setLayoutParams(r1lp);

        tempVal = new TextView(this); tempSub = new TextView(this);
        powerVal = new TextView(this); powerSub = new TextView(this);
        row1.addView(makeTile("TEMP", tempVal, tempSub, dp(4), 0));
        row1.addView(makeTile("POWER", powerVal, powerSub, 0, dp(4)));
        col.addView(row1);

        LinearLayout row2 = new LinearLayout(this);
        row2.setOrientation(LinearLayout.HORIZONTAL);
        LinearLayout.LayoutParams r2lp = new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT);
        r2lp.bottomMargin = dp(10);
        row2.setLayoutParams(r2lp);

        voltVal = new TextView(this); voltSub = new TextView(this);
        healthVal = new TextView(this); healthSub = new TextView(this);
        row2.addView(makeTile("VOLTAGE", voltVal, voltSub, dp(4), 0));
        row2.addView(makeTile("HEALTH", healthVal, healthSub, 0, dp(4)));
        col.addView(row2);

        // Compact Target Card right on Dashboard
        LinearLayout targetCard = addCard(col, dp(14), dp(12), 0);

        LinearLayout topTarget = new LinearLayout(this);
        topTarget.setOrientation(LinearLayout.HORIZONTAL);
        topTarget.setGravity(Gravity.CENTER_VERTICAL);

        int curTarget = clamp(prefs.getInt(Prefs.TARGET_PERCENT, 80), 10, 100);
        targetLabel = new TextView(this);
        targetLabel.setText("Alarm at " + curTarget + "%");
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
            chip.setChipBackgroundColor(ColorStateList.valueOf(TILE_BG));
            chip.setChipStrokeColor(ColorStateList.valueOf(STROKE_CLR));
            chip.setChipStrokeWidth(dp(1));
            chip.setTextColor(TEXT_PRIMARY);
            chip.setOnClickListener(v -> {
                prefs.edit().putInt(Prefs.TARGET_PERCENT, pv).apply();
                targetSlider.setValue(pv);
                targetLabel.setText("Alarm at " + pv + "%");
                refreshStats();
            });
            presets.addView(chip);
        }
        topTarget.addView(presets);
        targetCard.addView(topTarget);

        targetSlider = createSlider(10, 100, 1, curTarget, val -> {
            prefs.edit().putInt(Prefs.TARGET_PERCENT, val).apply();
            targetLabel.setText("Alarm at " + val + "%");
            refreshStats();
        });
        targetCard.addView(targetSlider);

        return col;
    }

    // TAB 2: Alarms & Sound Controls
    private View buildAlarmsTab() {
        ScrollView sv = new ScrollView(this);
        LinearLayout col = new LinearLayout(this);
        col.setOrientation(LinearLayout.VERTICAL);
        col.setPadding(dp(16), dp(6), dp(16), dp(16));
        sv.addView(col);

        LinearLayout rulesCard = addCard(col, dp(16), dp(14), dp(12));
        addCardHeader(rulesCard, "Charging Alerts", "चार्जिंग के दौरान स्मार्ट अलर्ट्स");
        addSwitchRow(rulesCard, "Target Charge Alarm", "तय % पर पहुँचते ही अलार्म बजे", Prefs.MONITOR_ENABLED);
        addSwitchRow(rulesCard, "Full Charge (100%) Alarm", "100% पूरा होने पर अलग अलर्ट", Prefs.FULL_CHARGE_ALARM);
        addSwitchRow(rulesCard, "Overcharge Reminder", "टारगेट से +5% ज़्यादा होने पर याद दिलाए", Prefs.OVERCHARGE_REMINDER);
        addSwitchRow(rulesCard, "Slow Charger Alert", "केबल/एडॉप्टर धीमा हो (<450mA) तो चेतावनी", Prefs.SLOW_CHARGER_ALERT);
        addSwitchRow(rulesCard, "Quiet Hours (11 PM – 7 AM)", "रात में तेज़ सायरन की जगह शांत वाइब्रेशन", Prefs.QUIET_HOURS_ENABLED);

        LinearLayout expCard = addCard(col, dp(16), dp(14), 0);
        addCardHeader(expCard, "Sound & Experience", "अलार्म टोन, वॉइस और वाइब्रेशन");

        ringtoneLabel = new TextView(this);
        ringtoneLabel.setTextSize(12.5f);
        ringtoneLabel.setTextColor(TEXT_SUB);
        updateRingtoneLabel();
        expCard.addView(ringtoneLabel);

        MaterialButton pickTone = makeOutlinedButton("🎵 Custom Alarm Tone चुनें");
        pickTone.setOnClickListener(v -> pickRingtone());
        expCard.addView(pickTone);

        addSwitchRow(expCard, "Voice Announcement (TTS)", "अलार्म के साथ बैटरी लेवल बोलकर बताए", Prefs.VOICE_ANNOUNCE_ENABLED);
        addSwitchRow(expCard, "Vibration", "तेज़ वाइब्रेशन पैटर्न", Prefs.VIBRATE_ENABLED);
        addSwitchRow(expCard, "Rising Volume", "आवाज़ धीरे-धीरे तेज़ हो", Prefs.RISING_VOLUME);
        addSwitchRow(expCard, "Flashlight Blink", "कैमरा फ्लैशलाइट ब्लिंक करे", Prefs.FLASHLIGHT_ENABLED);
        addSliderRow(expCard, "Auto-Stop", Prefs.AUTO_STOP_SECONDS, 15, 300, 15, "s");
        addSliderRow(expCard, "Snooze", Prefs.SNOOZE_MINUTES, 1, 30, 1, " min");

        return sv;
    }

    // TAB 3: Zero-RAM Engine, Auto-Launch & Safety
    private View buildSafetyTab() {
        ScrollView sv = new ScrollView(this);
        LinearLayout col = new LinearLayout(this);
        col.setOrientation(LinearLayout.VERTICAL);
        col.setPadding(dp(16), dp(6), dp(16), dp(16));
        sv.addView(col);

        // Zero-RAM Auto Engine Card
        LinearLayout autoCard = addCard(col, dp(16), dp(14), dp(12));
        addCardHeader(autoCard, "Zero-RAM Auto Engine", "चार्जर लगते ही चालू, हटते ही बंद — बैकग्राउंड RAM = 0");

        ramStatusText = new TextView(this);
        ramStatusText.setTextSize(12.5f);
        ramStatusText.setTextColor(ACCENT_GREEN);
        ramStatusText.setPadding(dp(12), dp(8), dp(12), dp(8));
        GradientDrawable rbg = new GradientDrawable();
        rbg.setColor(0x1A10B981);
        rbg.setCornerRadius(dp(10));
        ramStatusText.setBackground(rbg);
        autoCard.addView(ramStatusText);

        addSwitchRow(autoCard, "Auto-Open on Charger Plug-in", "चार्जर लगाते ही ऐप अपने-आप खुले", Prefs.AUTO_OPEN_ON_PLUG);
        addSwitchRow(autoCard, "Auto-Close on Unplug", "चार्जर हटाते ही ऐप और सर्विस तुरंत बंद हो", Prefs.AUTO_CLOSE_ON_UNPLUG);

        overlayBtn = makeOutlinedButton("Enable Auto-Open Permission (Android 10+)");
        overlayBtn.setOnClickListener(v -> openOverlaySettings());
        autoCard.addView(overlayBtn);

        battOptBtn = makeOutlinedButton("Battery Optimization बंद करें");
        battOptBtn.setOnClickListener(v -> openBatterySettings());
        autoCard.addView(battOptBtn);

        // Safety & Anti-Theft Card
        LinearLayout safeCard = addCard(col, dp(16), dp(14), dp(12));
        addCardHeader(safeCard, "Thermal & Anti-Theft", "ओवरहीट और चार्जर चोरी से सुरक्षा");
        addSwitchRow(safeCard, "Overheat Warning", "बैटरी ज़्यादा गरम होने पर अलार्म", Prefs.TEMP_WARNING_ENABLED);
        addSliderRow(safeCard, "Temp Limit", Prefs.TEMP_WARNING_LEVEL, 35, 60, 1, "°C");
        addSwitchRow(safeCard, "Anti-Theft Charger Guard", "चार्जर निकलते ही PIN-लॉक अलार्म", Prefs.ANTITHEFT_ENABLED);

        MaterialButton pinBtn = makeOutlinedButton("Change Anti-Theft PIN (Default: 1234)");
        pinBtn.setOnClickListener(v -> showPinDialog());
        safeCard.addView(pinBtn);

        // Battery Capacity Diagnostics
        LinearLayout capCard = addCard(col, dp(16), dp(14), 0);
        addCardHeader(capCard, "Battery Diagnostics", "हार्डवेयर से अनुमानित बैटरी क्षमता");
        capacityText = new TextView(this);
        capacityText.setTextSize(13.5f);
        capacityText.setTextColor(TEXT_PRIMARY);
        capCard.addView(capacityText);

        return sv;
    }

    // TAB 4: History & Insights
    private View buildHistoryTab() {
        ScrollView sv = new ScrollView(this);
        LinearLayout col = new LinearLayout(this);
        col.setOrientation(LinearLayout.VERTICAL);
        col.setPadding(dp(16), dp(6), dp(16), dp(16));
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
        kpiRow.addView(makeKpi("SESSIONS", kpiSessions, dp(4), 0));
        kpiRow.addView(makeKpi("AVG GAIN", kpiGain, dp(4), dp(4)));
        kpiRow.addView(makeKpi("AVG TIME", kpiAvgTime, 0, dp(4)));
        col.addView(kpiRow);

        LinearLayout histCard = addCard(col, dp(16), dp(14), 0);
        LinearLayout histHead = new LinearLayout(this);
        histHead.setOrientation(LinearLayout.HORIZONTAL);
        histHead.setGravity(Gravity.CENTER_VERTICAL);

        TextView hTitle = new TextView(this);
        hTitle.setText("Recent Sessions");
        hTitle.setTextSize(16);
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

        return sv;
    }

    private View makeKpi(String label, TextView val, int rm, int lm) {
        LinearLayout box = new LinearLayout(this);
        box.setOrientation(LinearLayout.VERTICAL);
        box.setGravity(Gravity.CENTER);
        box.setPadding(dp(8), dp(12), dp(8), dp(12));
        GradientDrawable bg = new GradientDrawable();
        bg.setColor(CARD_BG);
        bg.setCornerRadius(dp(14));
        bg.setStroke(dp(1), STROKE_CLR);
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
        l.setTextColor(TEXT_SUB);
        box.addView(l);
        return box;
    }

    private LinearLayout addCard(LinearLayout parent, int padH, int padV, int bottomMargin) {
        MaterialCardView card = new MaterialCardView(this);
        card.setCardBackgroundColor(CARD_BG);
        card.setStrokeColor(STROKE_CLR);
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
        t.setTextColor(TEXT_PRIMARY);
        parent.addView(t);

        TextView s = new TextView(this);
        s.setText(sub);
        s.setTextSize(12);
        s.setTextColor(TEXT_SUB);
        s.setPadding(0, dp(2), 0, dp(8));
        parent.addView(s);
    }

    private View makeTile(String label, TextView valTv, TextView subTv, int rightMargin, int leftMargin) {
        LinearLayout box = new LinearLayout(this);
        box.setOrientation(LinearLayout.VERTICAL);
        box.setPadding(dp(12), dp(10), dp(12), dp(10));
        GradientDrawable bg = new GradientDrawable();
        bg.setColor(CARD_BG);
        bg.setCornerRadius(dp(14));
        bg.setStroke(dp(1), STROKE_CLR);
        box.setBackground(bg);

        LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f);
        lp.rightMargin = rightMargin;
        lp.leftMargin = leftMargin;
        box.setLayoutParams(lp);

        TextView lbl = new TextView(this);
        lbl.setText(label);
        lbl.setTextSize(10);
        lbl.setTypeface(Typeface.DEFAULT_BOLD);
        lbl.setTextColor(TEXT_SUB);
        box.addView(lbl);

        valTv.setText("--");
        valTv.setTextSize(16.5f);
        valTv.setTypeface(Typeface.DEFAULT_BOLD);
        valTv.setTextColor(TEXT_PRIMARY);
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
        t.setTextColor(TEXT_PRIMARY);
        textCol.addView(t);

        TextView s = new TextView(this);
        s.setText(sub);
        s.setTextSize(11.5f);
        s.setTextColor(TEXT_SUB);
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
        slider.setTrackInactiveTintList(ColorStateList.valueOf(0xFF1E293B));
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
        b.setTextColor(TEXT_PRIMARY);
        b.setStrokeColor(ColorStateList.valueOf(STROKE_CLR));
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
        ChargeHistoryStore store = new ChargeHistoryStore(this);
        kpiSessions.setText(String.valueOf(store.count()));
        kpiGain.setText("+" + store.averageGain() + "%");
        kpiAvgTime.setText(store.averageMinutes() + "m");

        historyContainer.removeAllViews();
        List<String> items = store.formatted();
        if (items.isEmpty()) {
            TextView empty = new TextView(this);
            empty.setText("अभी कोई सेशन नहीं है। चार्जर कनेक्ट और डिस्कनेक्ट करने पर सेशन अपने-आप सेव होंगे।");
            empty.setTextSize(12.5f);
            empty.setTextColor(TEXT_SUB);
            empty.setPadding(0, dp(8), 0, dp(4));
            historyContainer.addView(empty);
            return;
        }
        for (String item : items) {
            TextView row = new TextView(this);
            row.setText(item);
            row.setTextSize(12.5f);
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
        String sub = eta > 0 ? ("~" + eta + " min to " + target + "%")
                : (b.charging ? ("Target: " + target + "%") : "Zero-RAM Idle Mode");
        gaugeView.update(b.percent, target, b.charging, sub);

        boolean active = prefs.getBoolean(Prefs.SERVICE_RUNNING, false) && b.charging;
        GradientDrawable pillBg = new GradientDrawable();
        pillBg.setCornerRadius(dp(16));
        pillBg.setColor(active ? 0x2610B981 : 0x2694A3B8);
        pillBg.setStroke(dp(1), active ? ACCENT_GREEN : STROKE_CLR);
        statusPill.setBackground(pillBg);
        statusPill.setText(active ? "⚡ ACTIVE" : "0 RAM");
        statusPill.setTextColor(active ? ACCENT_GREEN : TEXT_SUB);

        if (ramStatusText != null) {
            ramStatusText.setText(active
                    ? "● Charger Connected: Monitoring Active"
                    : "✓ Unplugged: Background Service STOPPED (0 RAM)");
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
                    ? ("Estimated Full Capacity: ~" + estCap + " mAh\nHealth: " + b.healthText() + " • Temp: " + String.format(Locale.US, "%.1f°C", b.temperatureExactC))
                    : ("Health: " + b.healthText() + " • Plug in charger to estimate full mAh capacity."));
        }
    }

    private void updatePermissionButtons() {
        if (overlayBtn != null) {
            if (PowerReceiver.canAutoLaunch(this)) {
                overlayBtn.setText("✓ Auto-Open on Plug-in Ready");
                overlayBtn.setTextColor(ACCENT_GREEN);
            } else {
                overlayBtn.setText("Enable Auto-Open Permission (Recommended)");
                overlayBtn.setTextColor(ACCENT_AMBER);
            }
        }
        if (battOptBtn != null) {
            PowerManager pm = (PowerManager) getSystemService(POWER_SERVICE);
            if (pm != null && pm.isIgnoringBatteryOptimizations(getPackageName())) {
                battOptBtn.setText("✓ Battery Optimization Exempted");
                battOptBtn.setTextColor(ACCENT_GREEN);
            } else {
                battOptBtn.setText("Battery Optimization बंद करें");
                battOptBtn.setTextColor(TEXT_PRIMARY);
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
            // Strict Zero-RAM enforcement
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
}
EOF

cat > "README.txt" <<'EOF'
ChargeAlarm 4.0 — Zero-RAM Auto Battery Guard

Architecture & Features:
- Zero-RAM Engine: Manifest-triggered on ACTION_POWER_CONNECTED; shuts down service & closes UI immediately on ACTION_POWER_DISCONNECTED (0 MB lingering RAM).
- True Auto-Open on Android 6–15 (using SYSTEM_ALERT_WINDOW overlay permission).
- Modern 4-Tab Bottom Navigation (Monitor, Alarms, Auto & Safe, History) with zero-scroll main dashboard.
- Live Wattage & Speed Classifier (Super Fast / Fast / Normal / Slow Cable) + Slow Charger Alert.
- Estimated Real Battery Capacity (mAh) & Peak Temperature per session.
- Anti-Theft PIN Lock, Custom Alarm Tone Picker, Voice Announcement (TTS), Smart Quiet Hours, Flashlight Blink, Rising Volume, 1-Tap Test Alarm.
EOF
