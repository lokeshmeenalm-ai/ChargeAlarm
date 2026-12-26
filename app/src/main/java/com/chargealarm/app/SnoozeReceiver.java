package com.chargealarm.app;

import android.content.BroadcastReceiver;
import android.content.Context;
import android.content.Intent;

public class SnoozeReceiver extends BroadcastReceiver {
    @Override
    public void onReceive(Context context, Intent intent) {
        if (context == null || intent == null) return;
        try {
            Prefs.ensureDefaults(context);
            String type = intent.getStringExtra("type");
            if (type == null) type = "charge";
            int pct = intent.getIntExtra("percent", 100);

            if (!"test".equals(type) && Prefs.shouldSilenceForCall(context)) return;

            boolean isChargeType = "charge".equals(type) || "full".equals(type)
                    || "over".equals(type) || "milestone".equals(type) || "night_limit".equals(type);
            if (isChargeType && !BatteryInfo.read(context).charging) return;

            Intent a = new Intent(context, AlarmActivity.class);
            a.putExtra("percent", pct);
            a.putExtra("type", type);
            a.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK);
            try {
                context.startActivity(a);
            } catch (Exception e) {
                VoiceAnnouncer.speakOnce(context, VoiceAnnouncer.alarmSpokenText(context, type, pct));
            }
        } catch (Throwable ignored) {}
    }
}
