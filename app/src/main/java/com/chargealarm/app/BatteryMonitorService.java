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
