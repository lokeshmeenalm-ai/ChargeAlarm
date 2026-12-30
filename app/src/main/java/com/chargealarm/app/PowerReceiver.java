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
            long lastUnplugMs = Prefs.get(context).getLong(Prefs.LAST_UNPLUG_TIME, 0L);
            int lastUnplugPct = Prefs.get(context).getInt(Prefs.LAST_UNPLUG_PCT, -1);
            if (lastUnplugMs > 0L && lastUnplugPct >= 0) {
                long nowMs = System.currentTimeMillis();
                long durMs = nowMs - lastUnplugMs;
                BatteryInfo nowBatt = BatteryInfo.read(context);
                if (durMs >= 5L * 60_000L && durMs <= 14L * 86_400_000L && lastUnplugPct >= nowBatt.percent) {
                    int drop = lastUnplugPct - nowBatt.percent;
                    double hrs = durMs / 3_600_000.0;
                    double rate = hrs > 0.0 ? (drop / hrs) : 0.0;
                    new ChargeHistoryStore(context).addIdleDischarge(lastUnplugMs, nowMs, lastUnplugPct, nowBatt.percent, rate);
                }
                Prefs.get(context).edit().putLong(Prefs.LAST_UNPLUG_TIME, 0L).putInt(Prefs.LAST_UNPLUG_PCT, -1).apply();
            }
            Prefs.get(context).edit()
                    .putBoolean(Prefs.LOW_BATTERY_ALERTED, false)
                    .putInt(Prefs.LAST_STANDBY_PCT, -1)
                    .putBoolean(Prefs.SECURITY_DISARMED_SESSION, false)
                    .putBoolean(Prefs.SESSION_MUTED, false)
                    .apply();

            Intent s = new Intent(context, BatteryMonitorService.class);
            s.setAction(BatteryMonitorService.ACTION_START);
            try { ContextCompat.startForegroundService(context, s); } catch (Throwable ignored) {}

            if (Prefs.shouldAutoOpenNow(context) && canAutoLaunch(context)) {
                Intent open = new Intent(context, MainActivity.class);
                open.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK | Intent.FLAG_ACTIVITY_SINGLE_TOP);
                open.putExtra("from_charger", true);
                try {
                    context.startActivity(open);
                } catch (Exception ignored) {}
            }
        } else if (Intent.ACTION_POWER_DISCONNECTED.equals(action)) {
            BatteryInfo unplugBatt = BatteryInfo.read(context);
            Prefs.get(context).edit().putInt(Prefs.LAST_UNPLUG_PCT, unplugBatt.percent).putLong(Prefs.LAST_UNPLUG_TIME, System.currentTimeMillis()).apply();
            ChargerTriggerJobService.schedule(context);
            boolean antitheft = Prefs.get(context).getBoolean(Prefs.ANTITHEFT_ENABLED, false)
                    && Prefs.isDeviceLocked(context)
                    && !Prefs.shouldSuppressSecurityAfterTarget(context);
            if (antitheft) {
                Intent s = new Intent(context, BatteryMonitorService.class);
                s.setAction(BatteryMonitorService.ACTION_THEFT);
                try { ContextCompat.startForegroundService(context, s); } catch (Throwable ignored) {}
            } else {
                context.stopService(new Intent(context, BatteryMonitorService.class));
                Prefs.get(context).edit().putBoolean(Prefs.SERVICE_RUNNING, false).apply();

                if (Prefs.get(context).getBoolean(Prefs.PLUG_VOICE_ENABLED, true)
                        && !Prefs.isQuietNow(context)
                        && !Prefs.get(context).getBoolean(Prefs.SESSION_MUTED, false)
                        && !Prefs.isGeneralAlertSilencedByRinger(context)) {
                    VoiceAnnouncer.speakOnce(context, VoiceAnnouncer.disconnectedText(context));
                }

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
