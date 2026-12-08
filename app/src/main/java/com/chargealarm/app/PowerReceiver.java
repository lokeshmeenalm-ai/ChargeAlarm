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
