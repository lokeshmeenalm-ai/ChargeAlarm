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
