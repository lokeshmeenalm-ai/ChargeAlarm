package com.chargealarm.app;

import android.app.Application;
import android.content.Intent;
import android.os.Build;

import java.io.File;
import java.io.FileOutputStream;
import java.io.PrintWriter;
import java.io.StringWriter;
import java.nio.charset.StandardCharsets;
import java.text.SimpleDateFormat;
import java.util.Date;
import java.util.Locale;

public class ChargeAlarmApp extends Application {

    @Override
    public void onCreate() {
        super.onCreate();
        try {
            android.content.BroadcastReceiver screenOffReceiver = new android.content.BroadcastReceiver() {
                @Override
                public void onReceive(android.content.Context context, Intent intent) {
                    if (intent == null || intent.getAction() == null) return;
                    String act = intent.getAction();
                    if (Intent.ACTION_SCREEN_OFF.equals(act)) {
                        try {
                            Prefs.get(context).edit()
                                    .putBoolean(Prefs.APP_LOCK_UNLOCKED_UNTIL_SCREEN_OFF, false)
                                    .apply();
                            MainActivity.markScreenLocked();
                            VoiceAnnouncer.stopSpeaking();
                            VoiceGuideManager.stop();
                        } catch (Throwable ignored) {}
                    } else if (Intent.ACTION_USER_PRESENT.equals(act)) {
                        try {
                            VoiceAnnouncer.stopSpeaking();
                            VoiceGuideManager.stop();
                            AlarmActivity.dismissActiveIfAny();
                            BatteryMonitorService.stopActiveAlarmOnUnlock(context);
                        } catch (Throwable ignored) {}
                    }
                }
            };
            android.content.IntentFilter filter = new android.content.IntentFilter();
            filter.addAction(Intent.ACTION_SCREEN_OFF);
            filter.addAction(Intent.ACTION_USER_PRESENT);
            if (Build.VERSION.SDK_INT >= 33) {
                registerReceiver(screenOffReceiver, filter, android.content.Context.RECEIVER_NOT_EXPORTED);
            } else {
                registerReceiver(screenOffReceiver, filter);
            }
        } catch (Throwable ignored) {}
        final Thread.UncaughtExceptionHandler defaultHandler = Thread.getDefaultUncaughtExceptionHandler();
        Thread.setDefaultUncaughtExceptionHandler((thread, throwable) -> {
            try {
                String report = buildCrashReport(thread, throwable);
                saveCrashReport(report);
                Intent i = new Intent(this, CrashActivity.class);
                i.putExtra(CrashActivity.EXTRA_REPORT, report);
                i.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK | Intent.FLAG_ACTIVITY_CLEAR_TASK);
                startActivity(i);
                try { Thread.sleep(250); } catch (InterruptedException ignored) {}
                android.os.Process.killProcess(android.os.Process.myPid());
                System.exit(10);
            } catch (Throwable t) {
                if (defaultHandler != null) defaultHandler.uncaughtException(thread, throwable);
            }
        });
    }

    private String buildCrashReport(Thread thread, Throwable throwable) {
        StringWriter sw = new StringWriter();
        PrintWriter pw = new PrintWriter(sw);
        pw.println("ChargeAlarm v26.1 Crash Report");
        pw.println("Time: " + new SimpleDateFormat("yyyy-MM-dd HH:mm:ss", Locale.US).format(new Date()));
        pw.println("Device: " + Build.MANUFACTURER + " " + Build.MODEL + " (SDK " + Build.VERSION.SDK_INT + ")");
        pw.println("Thread: " + (thread != null ? thread.getName() : "unknown"));
        pw.println("----------------------------------------");
        if (throwable != null) throwable.printStackTrace(pw);
        pw.flush();
        return sw.toString();
    }

    private void saveCrashReport(String report) {
        try {
            File f = new File(getFilesDir(), "last_crash.txt");
            try (FileOutputStream fos = new FileOutputStream(f)) {
                fos.write(report.getBytes(StandardCharsets.UTF_8));
            }
        } catch (Exception ignored) {}
    }
}
