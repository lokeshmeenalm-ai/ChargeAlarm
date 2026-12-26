package com.chargealarm.app;

import android.content.BroadcastReceiver;
import android.content.Context;
import android.content.Intent;

import androidx.core.content.ContextCompat;

public class BootReceiver extends BroadcastReceiver {
    @Override
    public void onReceive(Context context, Intent intent) {
        if (!Intent.ACTION_BOOT_COMPLETED.equals(intent.getAction())) return;
        Prefs.ensureDefaults(context);
        BatteryCheckReceiver.syncSchedule(context);
        ChargerTriggerJobService.schedule(context);
        if (BatteryInfo.read(context).charging) {
            Intent s = new Intent(context, BatteryMonitorService.class);
            s.setAction(BatteryMonitorService.ACTION_START);
            try { ContextCompat.startForegroundService(context, s); } catch (Throwable ignored) {}
        }
    }
}
