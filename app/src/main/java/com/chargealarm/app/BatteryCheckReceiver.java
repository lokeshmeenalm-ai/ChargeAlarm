package com.chargealarm.app;

import android.app.AlarmManager;
import android.app.PendingIntent;
import android.content.BroadcastReceiver;
import android.content.Context;
import android.content.Intent;

public class BatteryCheckReceiver extends BroadcastReceiver {

    private static final int REQ_CODE = 9001;

    public static void syncSchedule(Context ctx) {
        AlarmManager am = (AlarmManager) ctx.getSystemService(Context.ALARM_SERVICE);
        if (am == null) return;
        PendingIntent pi = pendingIntent(ctx);
        am.cancel(pi);
        pi.cancel();
    }

    private static PendingIntent pendingIntent(Context ctx) {
        Intent i = new Intent(ctx, BatteryCheckReceiver.class);
        return PendingIntent.getBroadcast(ctx, REQ_CODE, i,
                PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE);
    }

    @Override
    public void onReceive(Context context, Intent intent) {
        syncSchedule(context);
    }
}
