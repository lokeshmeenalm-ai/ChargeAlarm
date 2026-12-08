package com.chargealarm.app;

import android.app.AlarmManager;
import android.app.Notification;
import android.app.NotificationChannel;
import android.app.NotificationManager;
import android.app.PendingIntent;
import android.content.BroadcastReceiver;
import android.content.Context;
import android.content.Intent;
import android.content.SharedPreferences;
import android.os.Build;
import android.os.PowerManager;

import androidx.core.app.NotificationCompat;

public class BatteryCheckReceiver extends BroadcastReceiver {

    private static final String CH_ALERTS = "charging_alarm";
    private static final int N_LOW = 2010;
    private static final int N_DRAIN = 2011;
    private static final int REQ_CODE = 9001;

    public static void syncSchedule(Context ctx) {
        Prefs.ensureDefaults(ctx);
        SharedPreferences p = Prefs.get(ctx);
        boolean needed = p.getBoolean(Prefs.LOW_BATTERY_ENABLED, true)
                || p.getBoolean(Prefs.STANDBY_DRAIN_ENABLED, true);

        AlarmManager am = (AlarmManager) ctx.getSystemService(Context.ALARM_SERVICE);
        if (am == null) return;
        PendingIntent pi = pendingIntent(ctx);
        am.cancel(pi);
        if (needed) {
            long firstAt = System.currentTimeMillis() + AlarmManager.INTERVAL_FIFTEEN_MINUTES;
            am.setInexactRepeating(AlarmManager.RTC_WAKEUP, firstAt,
                    AlarmManager.INTERVAL_FIFTEEN_MINUTES, pi);
        }
    }

    private static PendingIntent pendingIntent(Context ctx) {
        Intent i = new Intent(ctx, BatteryCheckReceiver.class);
        return PendingIntent.getBroadcast(ctx, REQ_CODE, i,
                PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE);
    }

    @Override
    public void onReceive(Context context, Intent intent) {
        Prefs.ensureDefaults(context);
        SharedPreferences p = Prefs.get(context);
        BatteryInfo b = BatteryInfo.read(context);
        if (b.charging) {
            p.edit().putBoolean(Prefs.LOW_BATTERY_ALERTED, false)
                    .putInt(Prefs.LAST_STANDBY_PCT, -1).apply();
            return;
        }

        ensureChannel(context);
        boolean hi = Prefs.isHindi(context);

        // 1. Low Battery Alert
        if (p.getBoolean(Prefs.LOW_BATTERY_ENABLED, true)) {
            int lowLimit = p.getInt(Prefs.LOW_BATTERY_PERCENT, 15);
            boolean already = p.getBoolean(Prefs.LOW_BATTERY_ALERTED, false);
            if (b.percent <= lowLimit && !already) {
                p.edit().putBoolean(Prefs.LOW_BATTERY_ALERTED, true).apply();
                String title = hi ? ("लो बैटरी अलर्ट (" + b.percent + "%)") : ("Low Battery Alert (" + b.percent + "%)");
                String msg = VoiceAnnouncer.lowBatteryText(context, b.percent);
                postAlert(context, N_LOW, title, msg);
                if (!Prefs.isQuietNow(context)) VoiceAnnouncer.speakOnce(context, msg);
            } else if (b.percent > lowLimit + 3 && already) {
                p.edit().putBoolean(Prefs.LOW_BATTERY_ALERTED, false).apply();
            }
        }

        // 2. Standby Drain Alert (when screen is OFF)
        if (p.getBoolean(Prefs.STANDBY_DRAIN_ENABLED, true)) {
            PowerManager pm = (PowerManager) context.getSystemService(Context.POWER_SERVICE);
            boolean screenOff = pm != null && !pm.isInteractive();
            long now = System.currentTimeMillis();
            if (screenOff) {
                int lastPct = p.getInt(Prefs.LAST_STANDBY_PCT, -1);
                long lastTime = p.getLong(Prefs.LAST_STANDBY_TIME, 0);
                if (lastPct > 0 && lastTime > 0) {
                    long elapsedMin = (now - lastTime) / 60000;
                    int drop = lastPct - b.percent;
                    if (elapsedMin >= 10 && elapsedMin <= 35 && drop >= 5) {
                        String title = hi ? ("स्टैंडबाय ड्रेन अलर्ट (-" + drop + "%)") : ("Standby Drain Alert (-" + drop + "%)");
                        String msg = VoiceAnnouncer.standbyDrainText(context, drop);
                        postAlert(context, N_DRAIN, title, msg);
                        if (!Prefs.isQuietNow(context)) VoiceAnnouncer.speakOnce(context, msg);
                    }
                }
                p.edit().putInt(Prefs.LAST_STANDBY_PCT, b.percent)
                        .putLong(Prefs.LAST_STANDBY_TIME, now).apply();
            } else {
                p.edit().putInt(Prefs.LAST_STANDBY_PCT, -1).apply();
            }
        }
    }

    private void postAlert(Context ctx, int id, String title, String msg) {
        PendingIntent pi = PendingIntent.getActivity(ctx, id,
                new Intent(ctx, MainActivity.class),
                PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE);
        Notification n = new NotificationCompat.Builder(ctx, CH_ALERTS)
                .setSmallIcon(R.drawable.ic_notification)
                .setContentTitle(title)
                .setContentText(msg)
                .setStyle(new NotificationCompat.BigTextStyle().bigText(msg))
                .setPriority(NotificationCompat.PRIORITY_HIGH)
                .setContentIntent(pi)
                .setAutoCancel(true)
                .build();
        ctx.getSystemService(NotificationManager.class).notify(id, n);
    }

    private void ensureChannel(Context ctx) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            NotificationManager m = ctx.getSystemService(NotificationManager.class);
            if (m.getNotificationChannel(CH_ALERTS) == null) {
                NotificationChannel ch = new NotificationChannel(
                        CH_ALERTS, "Charge Alarm", NotificationManager.IMPORTANCE_HIGH);
                ch.enableVibration(true);
                m.createNotificationChannel(ch);
            }
        }
    }
}
