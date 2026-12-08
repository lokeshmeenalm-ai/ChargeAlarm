#!/usr/bin/env bash
set -e

PKG_DIR="com/chargealarm/app"

mkdir -p "app/src/main/java/$PKG_DIR"
mkdir -p "app/src/main/res/values"
mkdir -p "app/src/main/res/drawable"

cat > "settings.gradle" <<'EOF'
pluginManagement {
    repositories { google(); mavenCentral(); gradlePluginPortal() }
}
dependencyResolutionManagement {
    repositoriesMode.set(RepositoriesMode.FAIL_ON_PROJECT_REPOS)
    repositories { google(); mavenCentral() }
}
rootProject.name = 'ChargeAlarm'
include ':app'
EOF

cat > "build.gradle" <<'EOF'
plugins {
    id 'com.android.application' version '8.6.1' apply false
}
EOF

cat > "gradle.properties" <<'EOF'
android.useAndroidX=true
android.nonTransitiveRClass=true
org.gradle.jvmargs=-Xmx2048m -Dfile.encoding=UTF-8
EOF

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
        versionCode 2
        versionName '2.0'
    }
}
dependencies {
    implementation 'androidx.core:core:1.15.0'
    implementation 'androidx.appcompat:appcompat:1.7.0'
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
        android:icon="@drawable/ic_notification"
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

cat > "app/src/main/res/values/strings.xml" <<'EOF'
<resources>
    <string name="app_name">Charge Alarm</string>
</resources>
EOF

cat > "app/src/main/res/values/styles.xml" <<'EOF'
<resources>
    <style name="AppTheme" parent="Theme.AppCompat.Light.NoActionBar">
        <item name="android:windowLightStatusBar">true</item>
        <item name="colorAccent">#2563EB</item>
        <item name="android:colorAccent">#2563EB</item>
    </style>
</resources>
EOF

cat > "app/src/main/res/drawable/ic_notification.xml" <<'EOF'
<vector xmlns:android="http://schemas.android.com/apk/res/android"
    android:width="48dp" android:height="48dp"
    android:viewportWidth="48" android:viewportHeight="48">
    <path android:fillColor="#2563EB"
        android:pathData="M20,44 L26,28 L18,28 L30,4 L28,20 L38,20 Z" />
</vector>
EOF

cat > "app/src/main/java/$PKG_DIR/Prefs.java" <<'EOF'
package com.chargealarm.app;

import android.content.Context;
import android.content.SharedPreferences;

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
    public static final String RISING_VOLUME = "rising_volume";
    public static final String FLASHLIGHT_ENABLED = "flashlight_enabled";
    public static final String AUTO_STOP_SECONDS = "auto_stop_seconds";
    public static final String SNOOZE_MINUTES = "snooze_minutes";

    public static SharedPreferences get(Context c) {
        return c.getSharedPreferences(NAME, Context.MODE_PRIVATE);
    }

    public static void ensureDefaults(Context c) {
        SharedPreferences p = get(c);
        if (p.contains(TARGET_PERCENT)) return;
        p.edit()
            .putInt(TARGET_PERCENT, 80)
            .putBoolean(MONITOR_ENABLED, true)
            .putBoolean(VIBRATE_ENABLED, true)
            .putBoolean(FULL_CHARGE_ALARM, true)
            .putBoolean(OVERCHARGE_REMINDER, true)
            .putBoolean(LOW_BATTERY_ENABLED, true)
            .putInt(LOW_BATTERY_PERCENT, 20)
            .putBoolean(TEMP_WARNING_ENABLED, true)
            .putInt(TEMP_WARNING_LEVEL, 45)
            .putBoolean(ANTITHEFT_ENABLED, false)
            .putBoolean(RISING_VOLUME, true)
            .putBoolean(FLASHLIGHT_ENABLED, false)
            .putInt(AUTO_STOP_SECONDS, 120)
            .putInt(SNOOZE_MINUTES, 5)
            .apply();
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
            b.temperatureC = i.getIntExtra(BatteryManager.EXTRA_TEMPERATURE, 0) / 10;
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
        return b;
    }

    public String healthText() {
        switch (health) {
            case BatteryManager.BATTERY_HEALTH_GOOD: return "Good";
            case BatteryManager.BATTERY_HEALTH_OVERHEAT: return "Overheat";
            case BatteryManager.BATTERY_HEALTH_DEAD: return "Dead";
            case BatteryManager.BATTERY_HEALTH_OVER_VOLTAGE: return "Over voltage";
            case BatteryManager.BATTERY_HEALTH_COLD: return "Cold";
            default: return "Unknown";
        }
    }

    public String plugText() {
        if (plugged == BatteryManager.BATTERY_PLUGGED_AC) return "AC charger";
        if (plugged == BatteryManager.BATTERY_PLUGGED_USB) return "USB";
        if (plugged == BatteryManager.BATTERY_PLUGGED_WIRELESS) return "Wireless";
        return "Not plugged";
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

    public List<String> formatted() {
        List<String> list = new ArrayList<>();
        SimpleDateFormat sdf = new SimpleDateFormat("dd MMM, HH:mm", Locale.getDefault());
        try {
            JSONArray arr = new JSONArray(prefs.getString("sessions", "[]"));
            for (int i = 0; i < arr.length(); i++) {
                JSONObject o = arr.getJSONObject(i);
                long mins = Math.max(0, (o.getLong("end") - o.getLong("start")) / 60000);
                list.add(sdf.format(new Date(o.getLong("start"))) + "  •  "
                        + o.getInt("sp") + "% → " + o.getInt("ep") + "%  •  " + mins + " min");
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

import androidx.core.content.ContextCompat;

public class PowerReceiver extends BroadcastReceiver {
    @Override
    public void onReceive(Context context, Intent intent) {
        String action = intent.getAction();
        if (action == null) return;

        if (Intent.ACTION_POWER_CONNECTED.equals(action)) {
            Intent s = new Intent(context, BatteryMonitorService.class);
            s.setAction(BatteryMonitorService.ACTION_START);
            ContextCompat.startForegroundService(context, s);

            if (Build.VERSION.SDK_INT < Build.VERSION_CODES.Q) {
                Intent open = new Intent(context, MainActivity.class);
                open.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK);
                context.startActivity(open);
            }
        } else if (Intent.ACTION_POWER_DISCONNECTED.equals(action)) {
            boolean antitheft = Prefs.get(context).getBoolean(Prefs.ANTITHEFT_ENABLED, false);
            Intent s = new Intent(context, BatteryMonitorService.class);
            s.setAction(antitheft ? BatteryMonitorService.ACTION_THEFT : BatteryMonitorService.ACTION_STOP);
            ContextCompat.startForegroundService(context, s);
        }
    }
}
EOF

cat > "app/src/main/java/$PKG_DIR/BootReceiver.java" <<'EOF'
package com.chargealarm.app;

import android.content.BroadcastReceiver;
import android.content.Context;
import android.content.Intent;

import androidx.core.content.ContextCompat;

public class BootReceiver extends BroadcastReceiver {
    @Override
    public void onReceive(Context context, Intent intent) {
        if (!Intent.ACTION_BOOT_COMPLETED.equals(intent.getAction())) return;
        if (BatteryInfo.read(context).charging) {
            Intent s = new Intent(context, BatteryMonitorService.class);
            s.setAction(BatteryMonitorService.ACTION_START);
            ContextCompat.startForegroundService(context, s);
        }
    }
}
EOF

cat > "app/src/main/java/$PKG_DIR/SnoozeReceiver.java" <<'EOF'
package com.chargealarm.app;

import android.content.BroadcastReceiver;
import android.content.Context;
import android.content.Intent;

public class SnoozeReceiver extends BroadcastReceiver {
    @Override
    public void onReceive(Context context, Intent intent) {
        Intent a = new Intent(context, AlarmActivity.class);
        a.putExtra("percent", intent.getIntExtra("percent", 100));
        a.putExtra("type", intent.getStringExtra("type"));
        a.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK);
        context.startActivity(a);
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
        if (!registered) {
            registerReceiver(batteryReceiver, new IntentFilter(Intent.ACTION_BATTERY_CHANGED));
            registered = true;
        }
        startForeground(N_MONITOR, monitorNotification(b));
    }

    private void stopMonitoring(boolean saveHistory) {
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
        Intent alarmIntent = new Intent(this, AlarmActivity.class);
        alarmIntent.putExtra("percent", value);
        alarmIntent.putExtra("type", type);
        alarmIntent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK);

        PendingIntent pi = PendingIntent.getActivity(this, type.hashCode(), alarmIntent,
                PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE);

        String title = titleFor(type, value);
        Notification n = new NotificationCompat.Builder(this, CH_ALARM)
                .setSmallIcon(R.drawable.ic_notification)
                .setContentTitle(title)
                .setContentText("बंद करने के लिए tap करें")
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
            case "full": return "Battery 100% full हो गई";
            case "over": return value + "% — overcharge हो रहा है";
            case "temp": return "Battery गरम: " + value + "°C";
            case "low": return "Low battery: " + value + "%";
            case "theft": return "Charger निकाला गया!";
            default: return value + "% charge हो गया";
        }
    }

    private Notification monitorNotification(BatteryInfo b) {
        PendingIntent pi = PendingIntent.getActivity(this, 1,
                new Intent(this, MainActivity.class),
                PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE);

        String text = "Battery " + b.percent + "%  •  " + b.temperatureC + "°C";
        int eta = b.estimatedMinutesToTarget(prefs.getInt(Prefs.TARGET_PERCENT, 80));
        if (eta > 0) text += "  •  ~" + eta + " min to target";

        return new NotificationCompat.Builder(this, CH_MONITOR)
                .setSmallIcon(R.drawable.ic_notification)
                .setContentTitle(b.charging ? "Charging monitor चालू है" : "Battery monitor चालू है")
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

import android.app.AlarmManager;
import android.app.PendingIntent;
import android.content.Context;
import android.content.Intent;
import android.content.SharedPreferences;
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
import android.view.Gravity;
import android.view.WindowManager;
import android.widget.Button;
import android.widget.LinearLayout;
import android.widget.TextView;

import androidx.appcompat.app.AppCompatActivity;

public class AlarmActivity extends AppCompatActivity {

    private MediaPlayer player;
    private Vibrator vibrator;
    private CameraManager cameraManager;
    private String cameraId;
    private boolean torchOn;
    private float volume = 0.2f;

    private final Handler handler = new Handler(Looper.getMainLooper());
    private Runnable volumeUp, torchBlink, autoStop;

    private int value;
    private String type;

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        Prefs.ensureDefaults(this);
        showOverLockScreen();

        value = getIntent().getIntExtra("percent", 100);
        type = getIntent().getStringExtra("type");
        if (type == null) type = "charge";

        startAlarmSound();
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

    private void buildUi() {
        LinearLayout root = new LinearLayout(this);
        root.setOrientation(LinearLayout.VERTICAL);
        root.setGravity(Gravity.CENTER);
        root.setPadding(50, 50, 50, 50);
        root.setBackgroundColor("temp".equals(type) || "theft".equals(type) ? 0xFFDC2626 : 0xFF2563EB);

        TextView title = new TextView(this);
        title.setText(BatteryMonitorService.titleFor(type, value));
        title.setTextSize(28);
        title.setTextColor(0xFFFFFFFF);
        title.setGravity(Gravity.CENTER);
        title.setPadding(0, 0, 0, 20);
        root.addView(title);

        TextView msg = new TextView(this);
        msg.setText(messageFor(type));
        msg.setTextSize(17);
        msg.setTextColor(0xFFFFFFFF);
        msg.setGravity(Gravity.CENTER);
        msg.setPadding(0, 0, 0, 40);
        root.addView(msg);

        Button stop = new Button(this);
        stop.setText("अलार्म बंद करें");
        stop.setTextSize(18);
        stop.setOnClickListener(v -> { stopAll(); finish(); });
        root.addView(stop);

        Button snooze = new Button(this);
        int snoozeMin = Prefs.get(this).getInt(Prefs.SNOOZE_MINUTES, 5);
        snooze.setText("Snooze (" + snoozeMin + " min)");
        snooze.setTextSize(16);
        snooze.setOnClickListener(v -> { scheduleSnooze(snoozeMin); stopAll(); finish(); });
        LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT);
        lp.topMargin = 24;
        root.addView(snooze, lp);

        setContentView(root);
    }

    private String messageFor(String t) {
        switch (t) {
            case "full": return "Battery पूरी भर गई। Charger निकाल लें।";
            case "over": return "Target से ज़्यादा charge हो रहा है, charger हटाएँ।";
            case "temp": return "Battery गरम हो रही है। Charger हटाकर phone ठंडा होने दें।";
            case "low": return "Battery कम है। Charger लगाएँ।";
            case "theft": return "किसी ने charger निकाल दिया है!";
            default: return "Phone को overcharge से बचाने के लिए charger निकाल लें।";
        }
    }

    private void startAlarmSound() {
        try {
            AudioManager am = (AudioManager) getSystemService(Context.AUDIO_SERVICE);
            if (am != null) am.setStreamVolume(AudioManager.STREAM_ALARM,
                    am.getStreamMaxVolume(AudioManager.STREAM_ALARM), 0);

            Uri uri = RingtoneManager.getDefaultUri(RingtoneManager.TYPE_ALARM);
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
import android.net.Uri;
import android.os.Build;
import android.os.Bundle;
import android.os.Handler;
import android.os.Looper;
import android.provider.Settings;
import android.view.Gravity;
import android.view.View;
import android.widget.Button;
import android.widget.LinearLayout;
import android.widget.ScrollView;
import android.widget.SeekBar;
import android.widget.Switch;
import android.widget.TextView;

import androidx.appcompat.app.AppCompatActivity;
import androidx.core.app.ActivityCompat;
import androidx.core.content.ContextCompat;

public class MainActivity extends AppCompatActivity {

    private SharedPreferences prefs;
    private TextView statsView;
    private final Handler handler = new Handler(Looper.getMainLooper());
    private Runnable statsTicker;

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        Prefs.ensureDefaults(this);
        prefs = Prefs.get(this);
        askNotificationPermission();
        startServiceIfCharging();
        buildUi();
    }

    private void buildUi() {
        ScrollView scroll = new ScrollView(this);
        LinearLayout root = new LinearLayout(this);
        root.setOrientation(LinearLayout.VERTICAL);
        root.setPadding(40, 50, 40, 60);
        scroll.addView(root);

        root.addView(header("🔋 Charge Alarm"));

        statsView = new TextView(this);
        statsView.setTextSize(15);
        statsView.setPadding(0, 10, 0, 20);
        root.addView(statsView);

        root.addView(section("Charge alarm"));
        root.addView(seek("इस % पर alarm बजे", Prefs.TARGET_PERCENT, 10, 100, "%"));
        root.addView(sw("Monitoring चालू रखें", Prefs.MONITOR_ENABLED));
        root.addView(sw("Full (100%) charge alarm", Prefs.FULL_CHARGE_ALARM));
        root.addView(sw("Overcharge reminder", Prefs.OVERCHARGE_REMINDER));

        root.addView(section("Low battery"));
        root.addView(sw("Low battery alarm", Prefs.LOW_BATTERY_ENABLED));
        root.addView(seek("Low battery %", Prefs.LOW_BATTERY_PERCENT, 5, 50, "%"));

        root.addView(section("Safety"));
        root.addView(sw("Temperature warning", Prefs.TEMP_WARNING_ENABLED));
        root.addView(seek("Temperature limit", Prefs.TEMP_WARNING_LEVEL, 35, 60, "°C"));
        root.addView(sw("Anti-theft (charger निकले तो alarm)", Prefs.ANTITHEFT_ENABLED));

        root.addView(section("Alarm style"));
        root.addView(sw("Vibration", Prefs.VIBRATE_ENABLED));
        root.addView(sw("आवाज़ धीरे-धीरे बढ़े", Prefs.RISING_VOLUME));
        root.addView(sw("Flashlight blink", Prefs.FLASHLIGHT_ENABLED));
        root.addView(seek("Auto-stop (seconds)", Prefs.AUTO_STOP_SECONDS, 15, 300, "s"));
        root.addView(seek("Snooze (minutes)", Prefs.SNOOZE_MINUTES, 1, 30, "m"));

        root.addView(section("Actions"));
        Button start = new Button(this);
        start.setText("Monitoring अभी शुरू करें");
        start.setOnClickListener(v -> {
            Intent i = new Intent(this, BatteryMonitorService.class);
            i.setAction(BatteryMonitorService.ACTION_START);
            ContextCompat.startForegroundService(this, i);
        });
        root.addView(start);

        Button battOpt = new Button(this);
        battOpt.setText("Battery optimization बंद करें");
        battOpt.setOnClickListener(v -> openBatterySettings());
        root.addView(battOpt);

        Button notif = new Button(this);
        notif.setText("Notification settings");
        notif.setOnClickListener(v -> openNotificationSettings());
        root.addView(notif);

        root.addView(section("Charging history"));
        if (new ChargeHistoryStore(this).formatted().isEmpty()) {
            root.addView(para("अभी कोई history नहीं।"));
        } else {
            for (String s : new ChargeHistoryStore(this).formatted()) root.addView(para(s));
        }

        root.addView(para("\nनोट: Android 10+ में background से app अपने-आप पूरा नहीं खुलता, " +
                "इसलिए उन phones पर full-screen alarm notification आता है। Android 9 या पुराने में " +
                "screen सीधे खुल जाती है। सही से चलने के लिए ऊपर battery optimization बंद करें।"));

        setContentView(scroll);
    }

    @Override protected void onResume() {
        super.onResume();
        statsTicker = new Runnable() {
            @Override public void run() {
                refreshStats();
                handler.postDelayed(this, 2000);
            }
        };
        handler.post(statsTicker);
    }

    @Override protected void onPause() {
        super.onPause();
        handler.removeCallbacksAndMessages(null);
    }

    private void refreshStats() {
        BatteryInfo b = BatteryInfo.read(this);
        int eta = b.estimatedMinutesToTarget(prefs.getInt(Prefs.TARGET_PERCENT, 80));
        String etaText = eta > 0 ? "\nTarget तक: ~" + eta + " min" : "";
        statsView.setText(
                "Battery: " + b.percent + "%   " + (b.charging ? "(charging)" : "(not charging)") +
                "\nSource: " + b.plugText() +
                "\nTemp: " + b.temperatureC + "°C   Voltage: " + (b.voltageMv / 1000.0) + " V" +
                "\nCurrent: " + b.currentNowMa + " mA   Health: " + b.healthText() + etaText);
    }

    private TextView header(String t) {
        TextView v = new TextView(this);
        v.setText(t); v.setTextSize(28); v.setGravity(Gravity.CENTER);
        v.setPadding(0, 0, 0, 10);
        return v;
    }

    private TextView section(String t) {
        TextView v = new TextView(this);
        v.setText(t); v.setTextSize(19); v.setTextColor(0xFF2563EB);
        v.setPadding(0, 35, 0, 10);
        return v;
    }

    private TextView para(String t) {
        TextView v = new TextView(this);
        v.setText(t); v.setTextSize(15); v.setPadding(0, 6, 0, 6);
        return v;
    }

    private View sw(String label, String key) {
        Switch s = new Switch(this);
        s.setText(label); s.setTextSize(16);
        s.setPadding(0, 14, 0, 14);
        s.setChecked(prefs.getBoolean(key, false));
        s.setOnCheckedChangeListener((b, checked) ->
                prefs.edit().putBoolean(key, checked).apply());
        return s;
    }

    private View seek(String label, String key, int min, int max, String suffix) {
        LinearLayout box = new LinearLayout(this);
        box.setOrientation(LinearLayout.VERTICAL);
        box.setPadding(0, 14, 0, 14);

        int current = prefs.getInt(key, min);
        TextView tv = new TextView(this);
        tv.setTextSize(16);
        tv.setText(label + ": " + current + suffix);
        box.addView(tv);

        SeekBar bar = new SeekBar(this);
        bar.setMax(max - min);
        bar.setProgress(current - min);
        bar.setOnSeekBarChangeListener(new SeekBar.OnSeekBarChangeListener() {
            @Override public void onProgressChanged(SeekBar sb, int p, boolean u) {
                int value = p + min;
                tv.setText(label + ": " + value + suffix);
                prefs.edit().putInt(key, value).apply();
            }
            @Override public void onStartTrackingTouch(SeekBar sb) {}
            @Override public void onStopTrackingTouch(SeekBar sb) {}
        });
        box.addView(bar);
        return box;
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
EOF
