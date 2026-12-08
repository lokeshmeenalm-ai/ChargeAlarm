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
            Prefs.get(context).edit()
                    .putBoolean(Prefs.LOW_BATTERY_ALERTED, false)
                    .putInt(Prefs.LAST_STANDBY_PCT, -1)
                    .apply();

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
                context.stopService(new Intent(context, BatteryMonitorService.class));
                Prefs.get(context).edit().putBoolean(Prefs.SERVICE_RUNNING, false).apply();

                if (Prefs.get(context).getBoolean(Prefs.PLUG_VOICE_ENABLED, true)
                        && !Prefs.isQuietNow(context)) {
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
