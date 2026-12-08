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
