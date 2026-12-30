package com.chargealarm.app;

import android.app.job.JobInfo;
import android.app.job.JobParameters;
import android.app.job.JobScheduler;
import android.app.job.JobService;
import android.content.ComponentName;
import android.content.Context;
import android.content.Intent;

import androidx.core.content.ContextCompat;

/**
 * Reliable Android 14/15/16+ charger auto-start trigger with strict 0-RAM footprint.
 * Android OS keeps this job dormant (0 RAM) while unplugged and wakes the app immediately on plug-in.
 */
public class ChargerTriggerJobService extends JobService {

    private static final int JOB_ID = 7701;

    public static void schedule(Context context) {
        try {
            Context appCtx = context.getApplicationContext();
            JobScheduler js = (JobScheduler) appCtx.getSystemService(Context.JOB_SCHEDULER_SERVICE);
            if (js == null) return;
            ComponentName cn = new ComponentName(appCtx, ChargerTriggerJobService.class);
            JobInfo info = new JobInfo.Builder(JOB_ID, cn)
                    .setRequiresCharging(true)
                    .setPersisted(true)
                    .build();
            js.schedule(info);
        } catch (Exception ignored) {}
    }

    public static void cancel(Context context) {
        try {
            JobScheduler js = (JobScheduler) context.getApplicationContext()
                    .getSystemService(Context.JOB_SCHEDULER_SERVICE);
            if (js != null) js.cancel(JOB_ID);
        } catch (Exception ignored) {}
    }

    @Override
    public boolean onStartJob(JobParameters params) {
        try {
            Prefs.ensureDefaults(this);
            BatteryInfo b = BatteryInfo.read(this);
            if (!b.charging) {
                jobFinished(params, false);
                return false;
            }

            // Record Zero-RAM Idle Discharge if PowerReceiver was throttled
            long lastUnplugMs = Prefs.get(this).getLong(Prefs.LAST_UNPLUG_TIME, 0L);
            int lastUnplugPct = Prefs.get(this).getInt(Prefs.LAST_UNPLUG_PCT, -1);
            if (lastUnplugMs > 0L && lastUnplugPct >= 0) {
                long nowMs = System.currentTimeMillis();
                long durMs = nowMs - lastUnplugMs;
                if (durMs >= 5L * 60_000L && durMs <= 14L * 86_400_000L && lastUnplugPct >= b.percent) {
                    int drop = lastUnplugPct - b.percent;
                    double hrs = durMs / 3_600_000.0;
                    double rate = hrs > 0.0 ? (drop / hrs) : 0.0;
                    new ChargeHistoryStore(this).addIdleDischarge(lastUnplugMs, nowMs, lastUnplugPct, b.percent, rate);
                }
                Prefs.get(this).edit()
                        .putLong(Prefs.LAST_UNPLUG_TIME, 0L)
                        .putInt(Prefs.LAST_UNPLUG_PCT, -1)
                        .apply();
            }

            // Reset per-session flags (matches PowerReceiver so Auto-Disarm re-arms on plug-in)
            Prefs.get(this).edit()
                    .putBoolean(Prefs.LOW_BATTERY_ALERTED, false)
                    .putInt(Prefs.LAST_STANDBY_PCT, -1)
                    .putBoolean(Prefs.SECURITY_DISARMED_SESSION, false)
                    .putBoolean(Prefs.SESSION_MUTED, false)
                    .apply();

            // Start Foreground Monitoring Service immediately
            Intent s = new Intent(this, BatteryMonitorService.class);
            s.setAction(BatteryMonitorService.ACTION_START);
            try { ContextCompat.startForegroundService(this, s); } catch (Throwable ignored) {}

            // Auto-open UI if enabled & overlay permission granted
            if (Prefs.shouldAutoOpenNow(this) && PowerReceiver.canAutoLaunch(this)) {
                Intent ui = new Intent(this, MainActivity.class);
                ui.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK | Intent.FLAG_ACTIVITY_SINGLE_TOP);
                ui.putExtra("from_charger", true);
                startActivity(ui);
            }
        } catch (Exception ignored) {}
        jobFinished(params, false);
        return false;
    }

    @Override
    public boolean onStopJob(JobParameters params) {
        return false;
    }
}
