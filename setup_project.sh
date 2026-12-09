#!/usr/bin/env bash
set -euo pipefail

# 1. Create ChargerTriggerJobService.java (Android JobScheduler with setRequiresCharging(true) + Zero-RAM)
cat > app/src/main/java/com/chargealarm/app/ChargerTriggerJobService.java << 'EOF_JOB'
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

            // Start Foreground Monitoring Service immediately
            Intent s = new Intent(this, BatteryMonitorService.class);
            s.setAction(BatteryMonitorService.ACTION_START);
            ContextCompat.startForegroundService(this, s);

            // Auto-open UI if enabled & overlay permission granted
            if (Prefs.get(this).getBoolean(Prefs.AUTO_OPEN_ON_PLUG, true)
                    && PowerReceiver.canAutoLaunch(this)) {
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
EOF_JOB

# 2. Patch Manifest, Gradle, Receivers, Service, AlarmActivity, VoiceAnnouncer, MainActivity
python3 - << 'EOF_PATCH'
import pathlib, re

def patch_file(path_str, replacements):
    p = pathlib.Path(path_str)
    txt = p.read_text(encoding="utf-8")
    for idx, (old, new) in enumerate(replacements):
        if old not in txt:
            raise RuntimeError(f"Patch failed on {path_str} step {idx}: anchor not found:\n{old}")
        txt = txt.replace(old, new, 1)
    p.write_text(txt, encoding="utf-8")

# 2a. app/build.gradle: bump to v8.4 (versionCode 12)
patch_file("app/build.gradle", [
    ("versionCode 11", "versionCode 12"),
    ("versionName '8.3'", "versionName '8.4'")
])

# 2b. AndroidManifest.xml: register ChargerTriggerJobService
mf_p = pathlib.Path("app/src/main/AndroidManifest.xml")
mf_txt = mf_p.read_text(encoding="utf-8")
if 'ChargerTriggerJobService' not in mf_txt:
    mf_txt = mf_txt.replace(
        "</application>",
        '        <service\n'
        '            android:name=".ChargerTriggerJobService"\n'
        '            android:permission="android.permission.BIND_JOB_SERVICE"\n'
        '            android:exported="false" />\n'
        '    </application>',
        1
    )
    mf_p.write_text(mf_txt, encoding="utf-8")

# 2c. BootReceiver.java: arm ChargerTriggerJobService on boot
patch_file("app/src/main/java/com/chargealarm/app/BootReceiver.java", [
    (
        "BatteryCheckReceiver.syncSchedule(context);",
        "BatteryCheckReceiver.syncSchedule(context);\n        ChargerTriggerJobService.schedule(context);"
    )
])

# 2d. PowerReceiver.java: arm ChargerTriggerJobService on unplug
patch_file("app/src/main/java/com/chargealarm/app/PowerReceiver.java", [
    (
        "Prefs.get(context).edit().putInt(Prefs.LAST_UNPLUG_PCT, unplugBatt.percent).putLong(Prefs.LAST_UNPLUG_TIME, System.currentTimeMillis()).apply();",
        "Prefs.get(context).edit().putInt(Prefs.LAST_UNPLUG_PCT, unplugBatt.percent).putLong(Prefs.LAST_UNPLUG_TIME, System.currentTimeMillis()).apply();\n"
        "            ChargerTriggerJobService.schedule(context);"
    )
])


# 2e. BatteryMonitorService.java
bms_p = pathlib.Path("app/src/main/java/com/chargealarm/app/BatteryMonitorService.java")
bms_txt = bms_p.read_text(encoding="utf-8")

assert "private boolean registered = false;" in bms_txt, "registered field not found"
bms_txt = bms_txt.replace(
    "private boolean registered = false;",
    "private boolean registered = false;\n    private boolean monitoringActive = false;\n    private boolean theftFired = false;",
    1
)

bms_txt, n_ar = re.subn(
    r'boolean\s+alreadyRunning\s*=\s*[^;]+;',
    'boolean alreadyRunning = monitoringActive;\n        monitoringActive = true;\n        theftFired = false;',
    bms_txt,
    count=1
)
assert n_ar == 1, "alreadyRunning line not found in BatteryMonitorService.java"

assert "new IntentFilter(Intent.ACTION_BATTERY_CHANGED)," in bms_txt, "IntentFilter anchor not found"
bms_txt = bms_txt.replace(
    "new IntentFilter(Intent.ACTION_BATTERY_CHANGED),",
    "buildMonitorFilter(),",
    1
)

unplug_replacement = (
    '        if (unpluggedBroadcast || !b.charging) {\n'
    '            long nowMs = System.currentTimeMillis();\n'
    '            long prevUnplug = prefs.getLong(Prefs.LAST_UNPLUG_TIME, 0L);\n'
    '            if (nowMs - prevUnplug > 3000L) {\n'
    '                prefs.edit().putInt(Prefs.LAST_UNPLUG_PCT, b.percent).putLong(Prefs.LAST_UNPLUG_TIME, nowMs).apply();\n'
    '            }\n'
    '            ChargerTriggerJobService.schedule(this);\n'
    '            if (prefs.getBoolean(Prefs.ANTITHEFT_ENABLED, false)) {\n'
    '                if (!theftFired) {\n'
    '                    theftFired = true;\n'
    '                    IntruderSelfieManager.captureSilently(this, "चार्जर हटाया गया (एंटी-थेफ्ट)", "Charger unplugged (Anti-Theft)");\n'
    '                    fireAlarm(b.percent, "theft");\n'
    '                }\n'
    '                return;\n'
    '            }\n'
    '            if (prefs.getBoolean(Prefs.PLUG_VOICE_ENABLED, true) && !Prefs.isQuietNow(this)) {\n'
    '                VoiceAnnouncer.speakOnce(this, VoiceAnnouncer.disconnectedText(this));\n'
    '            }\n'
    '            if (prefs.getBoolean(Prefs.AUTO_CLOSE_ON_UNPLUG, true)) {\n'
    '                Intent closeI = new Intent(Prefs.ACTION_CLOSE_APP);\n'
    '                closeI.setPackage(getPackageName());\n'
    '                sendBroadcast(closeI);\n'
    '            }\n'
    '            stopMonitoring();\n'
    '            return;\n'
    '        }'
)
bms_txt = bms_txt.replace(
    "BatteryInfo b = BatteryInfo.from(this, intent);",
    "boolean unpluggedBroadcast = intent != null && Intent.ACTION_POWER_DISCONNECTED.equals(intent.getAction());\n"
"        BatteryInfo b = unpluggedBroadcast ? BatteryInfo.read(this) : BatteryInfo.from(this, intent);",
1
)
exact_unplug_old = (
    "        if (!b.charging) {\n"
    "            if (!prefs.getBoolean(Prefs.ANTITHEFT_ENABLED, false)) {\n"
    "                stopMonitoring();\n"
    "            }\n"
    "            return;\n"
    "        }"
)
assert exact_unplug_old in bms_txt, "exact unplug block not found"
bms_txt = bms_txt.replace(exact_unplug_old, "        " + unplug_replacement, 1)
assert "private void stopMonitoring() {" in bms_txt, "stopMonitoring not found"
bms_txt = bms_txt.replace(
    "private void stopMonitoring() {",
    "private IntentFilter buildMonitorFilter() {\n"
    "        IntentFilter f = new IntentFilter(Intent.ACTION_BATTERY_CHANGED);\n"
    "        f.addAction(Intent.ACTION_POWER_DISCONNECTED);\n"
    "        return f;\n"
    "    }\n\n"
    "    private void stopMonitoring() {\n"
    "        monitoringActive = false;\n"
    "        if (!BatteryInfo.read(this).charging) ChargerTriggerJobService.schedule(this);",
    1
)
bms_p.write_text(bms_txt, encoding="utf-8")

# 2f. AlarmActivity.java: strict charging guard for charging-only alarm types
alarm_p = pathlib.Path("app/src/main/java/com/chargealarm/app/AlarmActivity.java")
alarm_txt = alarm_p.read_text(encoding="utf-8")
alarm_anchor = 'String type = getIntent().getStringExtra("type");'
if alarm_anchor in alarm_txt:
    alarm_txt = alarm_txt.replace(
        alarm_anchor,
        alarm_anchor + "\n"
        "        boolean isChargingOnlyType = \"charge\".equals(type) || \"full\".equals(type)\n"
        "                || \"overcharge\".equals(type) || \"night_limit\".equals(type)\n"
        "                || \"slow\".equals(type) || \"milestone\".equals(type);\n"
        "        if (isChargingOnlyType && !BatteryInfo.read(this).charging) {\n"
        "            finish();\n"
        "            return;\n"
        "        }",
        1
    )
    alarm_p.write_text(alarm_txt, encoding="utf-8")

# 2g. VoiceAnnouncer.java: acquire safe auto-releasing Partial WakeLock (12s max) for screen-off TTS
va_p = pathlib.Path("app/src/main/java/com/chargealarm/app/VoiceAnnouncer.java")
va_txt = va_p.read_text(encoding="utf-8")
if "import android.os.PowerManager;" not in va_txt:
    va_txt = va_txt.replace("import android.os.Bundle;", "import android.os.Bundle;\nimport android.os.PowerManager;", 1)
if "public static void speakForce(Context context, String text) {" in va_txt:
    va_txt = va_txt.replace(
        "public static void speakForce(Context context, String text) {",
        "public static void speakForce(Context context, String text) {\n"
        "        try {\n"
        "            PowerManager pm = (PowerManager) context.getApplicationContext().getSystemService(Context.POWER_SERVICE);\n"
        "            if (pm != null) {\n"
        "                PowerManager.WakeLock wl = pm.newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, \"ChargeAlarm:TTSWakeLock\");\n"
        "                wl.setReferenceCounted(false);\n"
        "                wl.acquire(12_000L);\n"
        "            }\n"
        "        } catch (Exception ignored) {}",
        1
    )
    va_p.write_text(va_txt, encoding="utf-8")

# 2h. MainActivity.java:
#   - In syncServiceWithChargerState(): arm ChargerTriggerJobService when unplugged
#   - Call syncServiceWithChargerState() in onResume() too so manually opening app while charging keeps FGS alive
#   - In openBatterySettings(): toast if already ignoring optimizations
#   - Update version label v8.3 -> v8.4
patch_file("app/src/main/java/com/chargealarm/app/MainActivity.java", [
    (
        "stopService(new Intent(this, BatteryMonitorService.class));\n"
        "            prefs.edit().putBoolean(Prefs.SERVICE_RUNNING, false).apply();",
        "stopService(new Intent(this, BatteryMonitorService.class));\n"
        "            prefs.edit().putBoolean(Prefs.SERVICE_RUNNING, false).apply();\n"
        "            ChargerTriggerJobService.schedule(this);"
    ),
    (
        "updatePermissionButtons();\n        updateScheduleSummary();",
        "updatePermissionButtons();\n        try { syncServiceWithChargerState(); } catch (Throwable ignored) {}\n        updateScheduleSummary();"
    ),
    (
        "private void openBatterySettings() {\n        try {",
        "private void openBatterySettings() {\n"
        "        try {\n"
        "            PowerManager pm = (PowerManager) getSystemService(Context.POWER_SERVICE);\n"
        "            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M && pm != null && pm.isIgnoringBatteryOptimizations(getPackageName())) {\n"
        "                Toast.makeText(this, tr(\"बैटरी ऑप्टिमाइज़ेशन पहले से बंद है ✅\", \"Battery optimization is already disabled ✅\"), Toast.LENGTH_SHORT).show();\n"
        "                return;\n"
        "            }\n"
        "        } catch (Exception ignored) {}\n"
        "        try {"
    ),
    (
        "Material You v8.3",
        "Material You v8.4"
    )
])
print("All v8.4 reliable charging & strict Zero-RAM patches applied cleanly!")
EOF_PATCH
