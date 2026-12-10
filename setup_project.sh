#!/usr/bin/env bash
set -euo pipefail

# 1. Create FileProvider paths XML for direct Google Drive upload & local backup sharing
mkdir -p app/src/main/res/xml

cat << 'EOF_FILE_PATHS' > app/src/main/res/xml/file_paths.xml
<?xml version="1.0" encoding="utf-8"?>
<paths>
    <files-path name="backups" path="backups/" />
</paths>
EOF_FILE_PATHS

# 2. Upgrade CloudBackupManager.java (Dedicated Google Drive Direct Upload + Local Storage Archive + File Manager + Scheduled Zero-RAM Backup + Backup Scope)
cat << 'EOF_CLOUD_V19' > app/src/main/java/com/chargealarm/app/CloudBackupManager.java
package com.chargealarm.app;

import android.app.backup.BackupManager;
import android.content.Context;
import android.content.SharedPreferences;
import android.net.Uri;

import org.json.JSONObject;

import java.io.BufferedReader;
import java.io.File;
import java.io.FileInputStream;
import java.io.FileOutputStream;
import java.io.InputStream;
import java.io.InputStreamReader;
import java.io.OutputStream;
import java.nio.charset.StandardCharsets;
import java.text.SimpleDateFormat;
import java.util.Arrays;
import java.util.Date;
import java.util.Iterator;
import java.util.Locale;
import java.util.Map;

public class CloudBackupManager {

    public static class BackupResult {
        public final File file;
        public final int itemCount;
        public final long bytes;

        public BackupResult(File file, int itemCount, long bytes) {
            this.file = file;
            this.itemCount = itemCount;
            this.bytes = bytes;
        }
    }

    public static String suggestedFileName() {
        String date = new SimpleDateFormat("yyyyMMdd_HHmm", Locale.US).format(new Date());
        return "ChargeAlarm_Backup_" + date + ".json";
    }

    public static File getLocalBackupDir(Context ctx) {
        File dir = new File(ctx.getFilesDir(), "backups");
        if (!dir.exists()) dir.mkdirs();
        return dir;
    }

    public static File[] listLocalBackups(Context ctx) {
        File dir = getLocalBackupDir(ctx);
        File[] files = dir.listFiles((d, name) -> name.endsWith(".json"));
        if (files == null) return new File[0];
        Arrays.sort(files, (a, b) -> Long.compare(b.lastModified(), a.lastModified()));
        return files;
    }

    public static void triggerGoogleAutoBackup(Context ctx) {
        try {
            if (Prefs.get(ctx).getBoolean(Prefs.AUTO_CLOUD_SYNC, true)) {
                new BackupManager(ctx).dataChanged();
                Prefs.get(ctx).edit().putLong(Prefs.LAST_CLOUD_SYNC_TIME, System.currentTimeMillis()).apply();
            }
        } catch (Exception ignored) {}
    }

    private static JSONObject serializePrefs(SharedPreferences sp, boolean skipGreetings) throws Exception {
        JSONObject out = new JSONObject();
        Map<String, ?> all = sp.getAll();
        for (Map.Entry<String, ?> entry : all.entrySet()) {
            String k = entry.getKey();
            if (skipGreetings && (Prefs.CUSTOM_PLUG_GREETING.equals(k) || Prefs.CUSTOM_UNPLUG_GREETING.equals(k))) {
                continue;
            }
            Object v = entry.getValue();
            if (v == null) continue;
            JSONObject item = new JSONObject();
            if (v instanceof Boolean) {
                item.put("t", "b");
                item.put("v", (Boolean) v);
            } else if (v instanceof Integer) {
                item.put("t", "i");
                item.put("v", (Integer) v);
            } else if (v instanceof Long) {
                item.put("t", "l");
                item.put("v", (Long) v);
            } else if (v instanceof Float) {
                item.put("t", "f");
                item.put("v", ((Float) v).doubleValue());
            } else if (v instanceof String) {
                item.put("t", "s");
                item.put("v", (String) v);
            } else {
                continue;
            }
            out.put(k, item);
        }
        return out;
    }

    private static int restorePrefs(SharedPreferences sp, JSONObject obj) {
        if (obj == null) return 0;
        SharedPreferences.Editor ed = sp.edit();
        int count = 0;
        Iterator<String> keys = obj.keys();
        while (keys.hasNext()) {
            String key = keys.next();
            try {
                JSONObject item = obj.optJSONObject(key);
                if (item == null) continue;
                String t = item.optString("t", "");
                if ("b".equals(t)) {
                    ed.putBoolean(key, item.getBoolean("v"));
                    count++;
                } else if ("i".equals(t)) {
                    ed.putInt(key, item.getInt("v"));
                    count++;
                } else if ("l".equals(t)) {
                    ed.putLong(key, item.getLong("v"));
                    count++;
                } else if ("f".equals(t)) {
                    ed.putFloat(key, (float) item.getDouble("v"));
                    count++;
                } else if ("s".equals(t)) {
                    ed.putString(key, item.getString("v"));
                    count++;
                }
            } catch (Exception ignored) {}
        }
        ed.apply();
        return count;
    }

    private static byte[] buildBackupBytes(Context ctx, int[] outCount) throws Exception {
        SharedPreferences settings = Prefs.get(ctx);
        SharedPreferences history = ctx.getSharedPreferences("charge_history", Context.MODE_PRIVATE);
        boolean includeHistory = settings.getBoolean(Prefs.BACKUP_INCLUDE_HISTORY, true);
        boolean includeGreetings = settings.getBoolean(Prefs.BACKUP_INCLUDE_GREETINGS, true);

        JSONObject root = new JSONObject();
        root.put("app", "ChargeAlarm");
        root.put("schema", 2);
        root.put("version", "19.0");
        root.put("exportedAt", System.currentTimeMillis());

        JSONObject settingsJson = serializePrefs(settings, !includeGreetings);
        JSONObject historyJson = includeHistory ? serializePrefs(history, false) : new JSONObject();
        root.put("settings", settingsJson);
        root.put("history", historyJson);

        if (outCount != null && outCount.length > 0) {
            outCount[0] = settingsJson.length() + historyJson.length();
        }
        return root.toString(2).getBytes(StandardCharsets.UTF_8);
    }

    private static void recordLastBackupMeta(Context ctx, String dest, int count, long bytes) {
        Prefs.get(ctx).edit()
                .putLong(Prefs.LAST_CLOUD_BACKUP_TIME, System.currentTimeMillis())
                .putString(Prefs.LAST_BACKUP_DEST, dest)
                .putInt(Prefs.LAST_BACKUP_ITEMS, count)
                .putLong(Prefs.LAST_BACKUP_BYTES, bytes)
                .apply();
    }

    public static BackupResult createLocalBackupFile(Context ctx, String destTag) throws Exception {
        int[] cnt = new int[1];
        byte[] data = buildBackupBytes(ctx, cnt);
        File dir = getLocalBackupDir(ctx);
        File target = new File(dir, suggestedFileName());
        try (FileOutputStream fos = new FileOutputStream(target)) {
            fos.write(data);
            fos.flush();
        }
        // Keep latest 10 managed local backups for storage hygiene
        File[] all = listLocalBackups(ctx);
        for (int i = 10; i < all.length; i++) {
            try { all[i].delete(); } catch (Exception ignored) {}
        }
        recordLastBackupMeta(ctx, destTag, cnt[0], data.length);
        triggerGoogleAutoBackup(ctx);
        return new BackupResult(target, cnt[0], data.length);
    }

    public static int exportToUri(Context ctx, Uri uri, String destTag) throws Exception {
        int[] cnt = new int[1];
        byte[] data = buildBackupBytes(ctx, cnt);
        try (OutputStream os = ctx.getContentResolver().openOutputStream(uri, "wt")) {
            if (os == null) throw new IllegalStateException("Cannot open output stream");
            os.write(data);
            os.flush();
        }
        recordLastBackupMeta(ctx, destTag, cnt[0], data.length);
        triggerGoogleAutoBackup(ctx);
        return cnt[0];
    }

    public static int importFromFile(Context ctx, File file) throws Exception {
        StringBuilder sb = new StringBuilder();
        try (InputStream is = new FileInputStream(file);
             BufferedReader br = new BufferedReader(new InputStreamReader(is, StandardCharsets.UTF_8))) {
            String line;
            while ((line = br.readLine()) != null) sb.append(line).append('\n');
        }
        return applyBackupJson(ctx, sb.toString(), "Local");
    }

    public static int importFromUri(Context ctx, Uri uri, String srcTag) throws Exception {
        StringBuilder sb = new StringBuilder();
        try (InputStream is = ctx.getContentResolver().openInputStream(uri)) {
            if (is == null) throw new IllegalStateException("Cannot open input stream");
            try (BufferedReader br = new BufferedReader(new InputStreamReader(is, StandardCharsets.UTF_8))) {
                String line;
                while ((line = br.readLine()) != null) sb.append(line).append('\n');
            }
        }
        return applyBackupJson(ctx, sb.toString(), srcTag);
    }

    private static int applyBackupJson(Context ctx, String rawJson, String srcTag) throws Exception {
        JSONObject root = new JSONObject(rawJson);
        if (!"ChargeAlarm".equals(root.optString("app", ""))) {
            throw new IllegalArgumentException("Invalid ChargeAlarm backup file");
        }
        SharedPreferences settings = Prefs.get(ctx);
        SharedPreferences history = ctx.getSharedPreferences("charge_history", Context.MODE_PRIVATE);

        int restored = 0;
        restored += restorePrefs(settings, root.optJSONObject("settings"));
        restored += restorePrefs(history, root.optJSONObject("history"));
        recordLastBackupMeta(ctx, srcTag, restored, rawJson.length());
        triggerGoogleAutoBackup(ctx);
        return restored;
    }

    // Zero-RAM Scheduled Auto-Backup: runs ONLY once on charger unplug right before service stops!
    public static void runScheduledBackupOnUnplug(Context ctx) {
        try {
            SharedPreferences sp = Prefs.get(ctx);
            int mode = sp.getInt(Prefs.BACKUP_SCHEDULE_MODE, 0);
            if (mode == 0) {
                triggerGoogleAutoBackup(ctx);
                return;
            }
            long last = sp.getLong(Prefs.LAST_CLOUD_BACKUP_TIME, 0L);
            long now = System.currentTimeMillis();
            long intervalMs = 0L;
            if (mode == 2) intervalMs = 24L * 60L * 60L * 1000L;      // Daily
            else if (mode == 3) intervalMs = 7L * 24L * 60L * 60L * 1000L; // Weekly
            if (mode == 1 || (now - last) >= intervalMs) {
                createLocalBackupFile(ctx, "Auto");
            }
        } catch (Exception ignored) {}
    }

    public static String scheduleLabel(int mode, boolean isHi) {
        if (mode == 1) return isHi ? "हर चार्जिंग के बाद (Zero-RAM)" : "After Every Charge (Zero-RAM)";
        if (mode == 2) return isHi ? "दैनिक (चार्जर हटने पर)" : "Daily (On Unplug)";
        if (mode == 3) return isHi ? "साप्ताहिक (चार्जर हटने पर)" : "Weekly (On Unplug)";
        return isHi ? "मैनुअल (Manual)" : "Manual Only";
    }

    public static String formatStatus(Context ctx, boolean isHi) {
        SharedPreferences sp = Prefs.get(ctx);
        boolean autoSync = sp.getBoolean(Prefs.AUTO_CLOUD_SYNC, true);
        long lastBackup = sp.getLong(Prefs.LAST_CLOUD_BACKUP_TIME, 0L);
        String dest = sp.getString(Prefs.LAST_BACKUP_DEST, "");
        int items = sp.getInt(Prefs.LAST_BACKUP_ITEMS, 0);
        long bytes = sp.getLong(Prefs.LAST_BACKUP_BYTES, 0L);
        int localCount = listLocalBackups(ctx).length;
        SimpleDateFormat fmt = new SimpleDateFormat("dd MMM, hh:mm a", Locale.getDefault());

        String syncState = autoSync
                ? (isHi ? "Google ऑटो-सिंक: चालू ✓" : "Google Auto-Sync: ON ✓")
                : (isHi ? "Google ऑटो-सिंक: बंद" : "Google Auto-Sync: OFF");
        String sched = scheduleLabel(sp.getInt(Prefs.BACKUP_SCHEDULE_MODE, 0), isHi);
        if (lastBackup > 0L) {
            String kb = String.format(Locale.US, "%.1f KB", Math.max(0.1, bytes / 1024.0));
            String destTxt = dest.isEmpty() ? "" : (" (" + dest + ", " + items + " आइटम, " + kb + ")");
            if (!isHi) destTxt = dest.isEmpty() ? "" : (" (" + dest + ", " + items + " items, " + kb + ")");
            return syncState + "\n"
                    + (isHi ? "अंतिम बैकअप: " : "Last Backup: ") + fmt.format(new Date(lastBackup)) + destTxt + "\n"
                    + (isHi ? "शेड्यूल: " : "Schedule: ") + sched + "  •  "
                    + (isHi ? "लोकल फ़ाइलें: " : "Local Files: ") + localCount;
        }
        return syncState + "\n"
                + (isHi ? "शेड्यूल: " : "Schedule: ") + sched + "  •  "
                + (isHi ? "लोकल फ़ाइलें: " : "Local Files: ") + localCount;
    }
}
EOF_CLOUD_V19

# 3. Apply v19.0 patches across build.gradle, AndroidManifest.xml, Prefs.java, DeviceCompat.java,
#    ChargeHistoryStore.java, BatteryMonitorService.java, AlarmActivity.java, and MainActivity.java
python3 - << 'EOF_V19'
import pathlib

def patch_file(path_str, replacements):
    p = pathlib.Path(path_str)
    txt = p.read_text(encoding="utf-8")
    for idx, (old, new) in enumerate(replacements):
        if old not in txt:
            raise RuntimeError(f"Patch failed on {path_str} step {idx}: anchor not found:\n{old[:240]}")
        txt = txt.replace(old, new, 1)
    p.write_text(txt, encoding="utf-8")

# 3a. app/build.gradle: versionCode 24 -> 25, versionName '18.0' -> '19.0'
patch_file("app/build.gradle", [
    ("versionCode 24", "versionCode 25"),
    ("versionName '18.0'", "versionName '19.0'")
])

# 3b. AndroidManifest.xml: register FileProvider for direct Google Drive backup sharing
patch_file("app/src/main/AndroidManifest.xml", [
    (
        "    </application>",
        """        <provider
            android:name="androidx.core.content.FileProvider"
            android:authorities="${applicationId}.fileprovider"
            android:exported="false"
            android:grantUriPermissions="true">
            <meta-data
                android:name="android.support.FILE_PROVIDER_PATHS"
                android:resource="@xml/file_paths" />
        </provider>
    </application>"""
    )
])

# 3c. Prefs.java: Add all real v19.0 Backup & Advanced Settings keys + Weekday Scheduler logic
patch_file("app/src/main/java/com/chargealarm/app/Prefs.java", [
    (
        'public static final String LAST_CLOUD_SYNC_TIME = "last_cloud_sync_time";',
        'public static final String LAST_CLOUD_SYNC_TIME = "last_cloud_sync_time";\n'
        '    public static final String LAST_BACKUP_DEST = "last_backup_dest";\n'
        '    public static final String LAST_BACKUP_ITEMS = "last_backup_items";\n'
        '    public static final String LAST_BACKUP_BYTES = "last_backup_bytes";\n'
        '    public static final String BACKUP_SCHEDULE_MODE = "backup_schedule_mode";\n'
        '    public static final String BACKUP_INCLUDE_HISTORY = "backup_include_history";\n'
        '    public static final String BACKUP_INCLUDE_GREETINGS = "backup_include_greetings";\n'
        '    // v19.0 Section-level Advanced Settings (100% Zero-RAM & wired)\n'
        '    public static final String MONITOR_SHOW_MV = "monitor_show_mv";\n'
        '    public static final String TEMP_UNIT_FAHRENHEIT = "temp_unit_fahrenheit";\n'
        '    public static final String LOCKSCREEN_WIDGET_ENABLED = "lockscreen_widget_enabled";\n'
        '    public static final String PRE_TARGET_NOTIFY = "pre_target_notify";\n'
        '    public static final String OVERCHARGE_STEP_PCT = "overcharge_step_pct";\n'
        '    public static final String SLOW_CHARGER_MA_LIMIT = "slow_charger_ma_limit";\n'
        '    public static final String COOLDOWN_DROP_C = "cooldown_drop_c";\n'
        '    public static final String NIGHT_LIMIT_PERCENT = "night_limit_percent";\n'
        '    public static final String ALARM_WAKE_SCREEN = "alarm_wake_screen";\n'
        '    public static final String LOW_BATT_VOICE_ONLY = "low_batt_voice_only";\n'
        '    public static final String MILESTONE_VIBRATE = "milestone_vibrate";\n'
        '    public static final String SECURITY_TTS_REPEAT_SEC = "security_tts_repeat_sec";\n'
        '    public static final String AUTO_DISMISS_ON_UNPLUG = "auto_dismiss_on_unplug";\n'
        '    public static final String UNPLUG_STOP_DELAY_SEC = "unplug_stop_delay_sec";\n'
        '    public static final String SCHED_WEEKDAYS_ONLY = "sched_weekdays_only";\n'
        '    public static final String WRONG_PIN_ALERT_COUNT = "wrong_pin_alert_count";\n'
        '    public static final String THERMAL_FORCE_MAX_VOL = "thermal_force_max_vol";\n'
        '    public static final String MAX_INTRUDER_PHOTOS = "max_intruder_photos";\n'
        '    public static final String CUSTOM_DESIGN_MAH = "custom_design_mah";\n'
        '    public static final String HEALTH_TARGET_SCORE = "health_target_score";\n'
        '    public static final String IDLE_MIN_MINUTES = "idle_min_minutes";\n'
        '    public static final String HISTORY_MAX_SESSIONS = "history_max_sessions";\n'
        '    public static final String MIN_SESSION_MINUTES = "min_session_minutes";\n'
        '    public static final String LOG_SLOW_CHARGER_ALERTS = "log_slow_charger_alerts";\n'
        '    public static final String APP_LOCK_RELOCK_SEC = "app_lock_relock_sec";\n'
        '    public static final String COMPACT_UI_MODE = "compact_ui_mode";\n'
        '    public static final String REDUCE_ANIMATIONS = "reduce_animations";\n'
        '    public static final String TTS_AUDIO_DUCKING = "tts_audio_ducking";\n'
        '    public static final String TTS_USE_ALARM_STREAM = "tts_use_alarm_stream";'
    ),
    (
        "    public static int effectiveTargetPercent(Context c) {\n"
        "        SharedPreferences p = get(c);\n"
        "        if (isInScheduleWindow(c)) return p.getInt(SCHED_TARGET_PERCENT, 80);\n"
        "        return p.getInt(TARGET_PERCENT, 80);\n"
        "    }",
        "    public static int effectiveTargetPercent(Context c) {\n"
        "        SharedPreferences p = get(c);\n"
        "        if (isInScheduleWindow(c)) {\n"
        "            if (p.getBoolean(SCHED_WEEKDAYS_ONLY, false)) {\n"
        "                int dow = Calendar.getInstance().get(Calendar.DAY_OF_WEEK);\n"
        "                if (dow == Calendar.SATURDAY || dow == Calendar.SUNDAY) {\n"
        "                    return p.getInt(TARGET_PERCENT, 80);\n"
        "                }\n"
        "            }\n"
        "            return p.getInt(SCHED_TARGET_PERCENT, 80);\n"
        "        }\n"
        "        return p.getInt(TARGET_PERCENT, 80);\n"
        "    }"
    )
])

# 3d. DeviceCompat.java: Wire REDUCE_ANIMATIONS preference
patch_file("app/src/main/java/com/chargealarm/app/DeviceCompat.java", [
    (
        "    public static boolean isSafeForTransitions(Context ctx) {\n"
        "        return !isLowSpecDevice(ctx) && Build.VERSION.SDK_INT >= Build.VERSION_CODES.O;\n"
        "    }\n\n"
        "    public static int tabAnimDurationMs(Context ctx) {\n"
        "        return isLowSpecDevice(ctx) ? 0 : 160;\n"
        "    }",
        "    public static boolean isSafeForTransitions(Context ctx) {\n"
        "        if (Prefs.get(ctx).getBoolean(Prefs.REDUCE_ANIMATIONS, false)) return false;\n"
        "        return !isLowSpecDevice(ctx) && Build.VERSION.SDK_INT >= Build.VERSION_CODES.O;\n"
        "    }\n\n"
        "    public static int tabAnimDurationMs(Context ctx) {\n"
        "        if (Prefs.get(ctx).getBoolean(Prefs.REDUCE_ANIMATIONS, false)) return 0;\n"
        "        return isLowSpecDevice(ctx) ? 0 : 160;\n"
        "    }"
    )
])

# 3e. ChargeHistoryStore.java: Wire HISTORY_MAX_SESSIONS retention limit
patch_file("app/src/main/java/com/chargealarm/app/ChargeHistoryStore.java", [
    (
        "            for (int i = 0; i < arr.length() && i < 49; i++) out.put(arr.get(i));",
        "            int maxKeep = Math.max(20, Math.min(100, prefs.getInt(\"history_max_sessions\", 50))) - 1;\n"
        "            for (int i = 0; i < arr.length() && i < maxKeep; i++) out.put(arr.get(i));"
    )
])

# 3f. BatteryMonitorService.java: Wire Zero-RAM scheduled backup on unplug + fine-grained alarm/thermal/slow-charger thresholds
patch_file("app/src/main/java/com/chargealarm/app/BatteryMonitorService.java", [
    (
        "            stopMonitoring();\n            return;",
        "            CloudBackupManager.runScheduledBackupOnUnplug(this);\n"
        "            stopMonitoring();\n            return;"
    ),
    (
        "        if (prefs.getBoolean(Prefs.SMART_NIGHT_LIMIT, false) && Prefs.isNightNow()) {\n"
        "            if (!nightFired && b.percent >= 80) {",
        "        int nightTarget = Math.max(70, Math.min(95, prefs.getInt(Prefs.NIGHT_LIMIT_PERCENT, 80)));\n"
        "        if (prefs.getBoolean(Prefs.SMART_NIGHT_LIMIT, false) && Prefs.isNightNow()) {\n"
        "            if (!nightFired && b.percent >= nightTarget) {"
    ),
    (
        "        if (prefs.getBoolean(Prefs.OVERCHARGE_REMINDER, true) && targetFired && !overFired\n"
        "                && b.percent >= Math.min(100, target + 5)) {",
        "        int overStep = Math.max(2, Math.min(15, prefs.getInt(Prefs.OVERCHARGE_STEP_PCT, 5)));\n"
        "        if (prefs.getBoolean(Prefs.OVERCHARGE_REMINDER, true) && targetFired && !overFired\n"
        "                && b.percent >= Math.min(100, target + overStep)) {"
    ),
    (
        "        } else if (tempFired && b.temperatureC <= (tempLimit - 4)) {",
        "        } else if (tempFired && b.temperatureC <= (tempLimit - Math.max(2, Math.min(8, prefs.getInt(Prefs.COOLDOWN_DROP_C, 4))))) {"
    ),
    (
        "        if (prefs.getBoolean(Prefs.SLOW_CHARGER_ALERT, true) && !slowFired\n"
        "                && (System.currentTimeMillis() - sessionStart) > 30000\n"
        "                && b.percent < 90 && b.currentNowMa > 0 && b.currentNowMa < 450) {",
        "        int slowMa = Math.max(200, Math.min(900, prefs.getInt(Prefs.SLOW_CHARGER_MA_LIMIT, 450)));\n"
        "        if (prefs.getBoolean(Prefs.SLOW_CHARGER_ALERT, true) && !slowFired\n"
        "                && (System.currentTimeMillis() - sessionStart) > 30000\n"
        "                && b.percent < 90 && b.currentNowMa > 0 && b.currentNowMa < slowMa) {"
    )
])

# 3g. AlarmActivity.java: Wire SECURITY_TTS_REPEAT_SEC + THERMAL_FORCE_MAX_VOL
patch_file("app/src/main/java/com/chargealarm/app/AlarmActivity.java", [
    (
        "                                handler.postDelayed(this, 7000L);\n"
        "                            }\n"
        "                        }\n"
        "                    };\n"
        "                    handler.postDelayed(repeatTts, 7000L);",
        "                                long repMs = Math.max(4, Math.min(20, Prefs.get(AlarmActivity.this).getInt(Prefs.SECURITY_TTS_REPEAT_SEC, 7))) * 1000L;\n"
        "                                handler.postDelayed(this, repMs);\n"
        "                            }\n"
        "                        }\n"
        "                    };\n"
        "                    long initRepMs = Math.max(4, Math.min(20, Prefs.get(AlarmActivity.this).getInt(Prefs.SECURITY_TTS_REPEAT_SEC, 7))) * 1000L;\n"
        "                    handler.postDelayed(repeatTts, initRepMs);"
    ),
    (
        "            if (am != null && Prefs.get(this).getBoolean(Prefs.OVERRIDE_SILENT_MODE, true)) {",
        "            boolean thermalBoost = \"temp\".equals(type) && Prefs.get(this).getBoolean(Prefs.THERMAL_FORCE_MAX_VOL, true);\n"
        "            if (am != null && (thermalBoost || Prefs.get(this).getBoolean(Prefs.OVERRIDE_SILENT_MODE, true))) {"
    )
])

# 3h. MainActivity.java:
ma_p = pathlib.Path("app/src/main/java/com/chargealarm/app/MainActivity.java")
ma_txt = ma_p.read_text(encoding="utf-8")

ma_txt = ma_txt.replace("Material You v18.0", "Material You v19.0")

old_cb_create = "int count = CloudBackupManager.exportToUri(this, res.getData().getData());"
assert old_cb_create in ma_txt, "old_cb_create not found"
ma_txt = ma_txt.replace(old_cb_create, 'int count = CloudBackupManager.exportToUri(this, res.getData().getData(), "Local");', 1)

old_cb_restore = "int count = CloudBackupManager.importFromUri(this, res.getData().getData());"
assert old_cb_restore in ma_txt, "old_cb_restore not found"
ma_txt = ma_txt.replace(old_cb_restore, 'int count = CloudBackupManager.importFromUri(this, res.getData().getData(), "Cloud/Local");', 1)

# --- MONITOR TAB Advanced Settings ---
mon_row2_anchor = "        col.addView(row2);"
assert mon_row2_anchor in ma_txt, "mon_row2_anchor not found"
mon_dash_adv = """        col.addView(row2);
        LinearLayout monAdv = addAdvancedDrawer(dashCard);
        addSwitchRow(monAdv, tr("वोल्टेज mV में दिखाएँ", "Show Voltage in mV"),
                tr("4.20 V की बजाय सटीक 4200 mV रीडिंग दिखाएँ", "Display precise millivolt reading instead of Volts"),
                Prefs.MONITOR_SHOW_MV, this::refreshStats);
        addSwitchRow(monAdv, tr("तापमान °F (फ़ारेनहाइट) में", "Temperature in °F"),
                tr("सेल्सियस (°C) की बजाय फ़ारेनहाइट (°F) में तापमान दिखाएँ", "Show battery temperature in Fahrenheit"),
                Prefs.TEMP_UNIT_FAHRENHEIT, this::refreshStats);
        addSwitchRow(monAdv, tr("लॉक स्क्रीन स्मार्ट विजेट", "Lock Screen Smart Widget"),
                tr("चार्जिंग के दौरान लॉक स्क्रीन पर लाइव ग्राफ़ व स्टेटस दिखाएँ", "Show live charging graph & status on Lock Screen"),
                Prefs.LOCKSCREEN_WIDGET_ENABLED, null);"""
ma_txt = ma_txt.replace(mon_row2_anchor, mon_dash_adv, 1)

tgt_anchor = "        targetCard.addView(targetSlider);"
assert tgt_anchor in ma_txt, "tgt_anchor not found"
tgt_adv = """        targetCard.addView(targetSlider);
        LinearLayout tgtAdv = addAdvancedDrawer(targetCard);
        LinearLayout fineRow = new LinearLayout(this);
        fineRow.setOrientation(LinearLayout.HORIZONTAL);
        fineRow.setGravity(Gravity.CENTER_VERTICAL);
        MaterialButton minus1 = makePillOutlinedButton("-1%");
        minus1.setOnClickListener(v -> {
            int cur = Math.max(50, prefs.getInt(Prefs.TARGET_PERCENT, 80) - 1);
            prefs.edit().putInt(Prefs.TARGET_PERCENT, cur).apply();
            targetLabel.setText(tr("टारगेट: " + cur + "%", "Target: " + cur + "%"));
            refreshStats();
        });
        MaterialButton plus1 = makePillOutlinedButton("+1%");
        plus1.setOnClickListener(v -> {
            int cur = Math.min(100, prefs.getInt(Prefs.TARGET_PERCENT, 80) + 1);
            prefs.edit().putInt(Prefs.TARGET_PERCENT, cur).apply();
            targetLabel.setText(tr("टारगेट: " + cur + "%", "Target: " + cur + "%"));
            refreshStats();
        });
        LinearLayout.LayoutParams f1 = new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f);
        f1.rightMargin = dp(6);
        LinearLayout.LayoutParams f2 = new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f);
        f2.leftMargin = dp(6);
        fineRow.addView(minus1, f1);
        fineRow.addView(plus1, f2);
        tgtAdv.addView(fineRow);
        addSwitchRow(tgtAdv, tr("प्री-टारगेट सॉफ्ट चेतावनी (-5%)", "Pre-Target Soft Notice (-5%)"),
                tr("टारगेट से 5% पहले शांत सूचना दें कि बैटरी तैयार होने वाली है", "Send a gentle heads-up 5% before target"),
                Prefs.PRE_TARGET_NOTIFY, null);"""
ma_txt = ma_txt.replace(tgt_anchor, tgt_adv, 1)

# --- ALARMS TAB Advanced Settings ---
rules_anchor = "        rulesCard.addView(dndLiveHint);"
assert rules_anchor in ma_txt, "rules_anchor not found"
rules_adv = """        rulesCard.addView(dndLiveHint);
        LinearLayout rulesAdv = addAdvancedDrawer(rulesCard);
        addRangePercentSliderRow(rulesAdv, tr("ओवरचार्ज रिमाइंडर गैप (+%)", "Overcharge Gap (+%)"),
                Prefs.OVERCHARGE_STEP_PCT, 2, 15, 1, 5);
        addIntStepSliderRow(rulesAdv, tr("स्लो चार्जर सीमा (mA)", "Slow Charger Threshold (mA)"),
                Prefs.SLOW_CHARGER_MA_LIMIT, 200, 900, 50, 450, " mA");
        addIntStepSliderRow(rulesAdv, tr("कूल-डाउन ड्रॉप (°C)", "Cool-Down Drop (°C)"),
                Prefs.COOLDOWN_DROP_C, 2, 8, 1, 4, "°C");"""
ma_txt = ma_txt.replace(rules_anchor, rules_adv, 1)

lowcard_anchor = "        LinearLayout lowCard = addCard(col, dp(18), dp(16), dp(14));"
assert lowcard_anchor in ma_txt, "lowcard_anchor not found"
smart_adv = """        LinearLayout smartAdv = addAdvancedDrawer(smartCard);
        addRangePercentSliderRow(smartAdv, tr("स्मार्ट नाइट लिमिट टारगेट", "Smart Night Limit Target"),
                Prefs.NIGHT_LIMIT_PERCENT, 70, 95, 5, 80);
        addSwitchRow(smartAdv, tr("अलार्म पर लॉक स्क्रीन तुरंत जगाएँ", "Instant Wake Lock Screen on Alarm"),
                tr("स्क्रीन बंद रहने पर भी फुल-स्क्रीन अलार्म डिस्प्ले ऑन करें", "Turn screen on immediately for lock-screen alarms"),
                Prefs.ALARM_WAKE_SCREEN, null);

        LinearLayout lowCard = addCard(col, dp(18), dp(16), dp(14));"""
ma_txt = ma_txt.replace(lowcard_anchor, smart_adv, 1)

customcard_anchor = "        LinearLayout customCard = addCard(col, dp(18), dp(16), dp(14));"
assert customcard_anchor in ma_txt, "customcard_anchor not found"
low_adv = """        LinearLayout lowAdv = addAdvancedDrawer(lowCard);
        addSwitchRow(lowAdv, tr("केवल वॉइस लो-बैटरी अलर्ट", "Voice-Only Low Battery Alert"),
                tr("फुल-स्क्रीन अलार्म की बजाय केवल स्पष्ट वॉइस रिमाइंडर बोलें", "Speak a clean voice alert instead of full-screen alarm"),
                Prefs.LOW_BATT_VOICE_ONLY, null);

        LinearLayout customCard = addCard(col, dp(18), dp(16), dp(14));"""
ma_txt = ma_txt.replace(customcard_anchor, low_adv, 1)

custom_end_anchor = "        customCard.addView(customModeBtn);"
assert custom_end_anchor in ma_txt, "custom_end_anchor not found"
custom_adv = """        customCard.addView(customModeBtn);
        LinearLayout customAdv = addAdvancedDrawer(customCard);
        addSwitchRow(customAdv, tr("माइलस्टोन पर हल्की वाइब्रेशन", "Gentle Pulse Vibration on Milestones"),
                tr("कस्टम % पूरा होने पर छोटा वाइब्रेशन पल्स दें", "Add a subtle vibration pulse at custom % milestones"),
                Prefs.MILESTONE_VIBRATE, null);"""
ma_txt = ma_txt.replace(custom_end_anchor, custom_adv, 1)

exp_end_anchor = "        applyCollapsibleLayout(col, 1);\n        return sv;\n    }\n\n    // TAB 3"
assert exp_end_anchor in ma_txt, "exp_end_anchor not found"
exp_adv = """        LinearLayout expAdv = addAdvancedDrawer(expCard);
        addIntStepSliderRow(expAdv, tr("सुरक्षा वॉइस रिपीट अंतराल", "Security Voice Repeat Interval"),
                Prefs.SECURITY_TTS_REPEAT_SEC, 4, 20, 1, 7, "s");
        addSwitchRow(expAdv, tr("अनप्लग पर अलार्म ऑटो-डिसमिस", "Auto-Dismiss Charge Alarm on Unplug"),
                tr("चार्ज अलार्म बजते समय चार्जर निकालते ही अलार्म बंद हो जाए", "Automatically stop charge alarm when charger is unplugged"),
                Prefs.AUTO_DISMISS_ON_UNPLUG, null);

        applyCollapsibleLayout(col, 1);
        return sv;
    }

    // TAB 3"""
ma_txt = ma_txt.replace(exp_end_anchor, exp_adv, 1)

# --- SAFETY TAB Advanced Settings ---
auto_end_anchor = "        autoCard.addView(battOptBtn);"
assert auto_end_anchor in ma_txt, "auto_end_anchor not found"
auto_adv = """        autoCard.addView(battOptBtn);
        LinearLayout autoAdv = addAdvancedDrawer(autoCard);
        addIntStepSliderRow(autoAdv, tr("अनप्लग शटडाउन डिले (0 RAM)", "Unplug Shutdown Delay (0 RAM)"),
                Prefs.UNPLUG_STOP_DELAY_SEC, 0, 10, 1, 0, "s");"""
ma_txt = ma_txt.replace(auto_end_anchor, auto_adv, 1)

sched_end_anchor = "        schedCard.addView(editSchedBtn);"
assert sched_end_anchor in ma_txt, "sched_end_anchor not found"
sched_adv = """        schedCard.addView(editSchedBtn);
        LinearLayout schedAdv = addAdvancedDrawer(schedCard);
        addSwitchRow(schedAdv, tr("केवल कार्यदिवस (सोम–शुक्र) शेड्यूल", "Weekdays Only (Mon–Fri) Schedule"),
                tr("शनिवार-रविवार को सामान्य टारगेट लागू रखें", "Keep regular target on weekends"),
                Prefs.SCHED_WEEKDAYS_ONLY, null);"""
ma_txt = ma_txt.replace(sched_end_anchor, sched_adv, 1)

safe_end_anchor = "        safeCard.addView(pinBtn);"
assert safe_end_anchor in ma_txt, "safe_end_anchor not found"
safe_adv = """        safeCard.addView(pinBtn);
        LinearLayout safeAdv = addAdvancedDrawer(safeCard);
        addIntStepSliderRow(safeAdv, tr("गलत PIN लॉग थ्रेशोल्ड", "Wrong PIN Alert Threshold"),
                Prefs.WRONG_PIN_ALERT_COUNT, 1, 5, 1, 2, "x");
        addSwitchRow(safeAdv, tr("ओवरहीट पर अधिकतम वॉल्यूम बूस्ट", "Thermal Critical Max-Volume Boost"),
                tr("बैटरी ज़्यादा गर्म होने पर DND में भी तेज़ अलार्म बजाएँ", "Override DND cap if battery hits overheat limit"),
                Prefs.THERMAL_FORCE_MAX_VOL, null);"""
ma_txt = ma_txt.replace(safe_end_anchor, safe_adv, 1)

intruder_end_anchor = "        intruderCard.addView(intBtnRow);\n        renderIntruderLogs();"
assert intruder_end_anchor in ma_txt, "intruder_end_anchor not found"
intruder_adv = """        intruderCard.addView(intBtnRow);
        renderIntruderLogs();
        LinearLayout intruderAdv = addAdvancedDrawer(intruderCard);
        addIntStepSliderRow(intruderAdv, tr("अधिकतम सेल्फी स्टोरेज सीमा", "Max Intruder Selfie Retention"),
                Prefs.MAX_INTRUDER_PHOTOS, 5, 30, 5, 15, "");"""
ma_txt = ma_txt.replace(intruder_end_anchor, intruder_adv, 1)

cap_end_anchor = "        capCard.addView(capacityText);"
assert cap_end_anchor in ma_txt, "cap_end_anchor not found"
cap_adv = """        capCard.addView(capacityText);
        LinearLayout capAdv = addAdvancedDrawer(capCard);
        MaterialButton mahBtn = makePillOutlinedButton(tr("⚡ बैटरी डिज़ाइन क्षमता (mAh) सेट करें", "⚡ Set Design Capacity (mAh)"));
        mahBtn.setOnClickListener(v -> showDesignCapacityDialog());
        capAdv.addView(mahBtn);"""
ma_txt = ma_txt.replace(cap_end_anchor, cap_adv, 1)

# --- HISTORY TAB Advanced Settings ---
alerts_end_anchor = "        alertsCard.addView(clearAlertsBtn, caLp);"
assert alerts_end_anchor in ma_txt, "alerts_end_anchor not found"
alerts_adv = """        alertsCard.addView(clearAlertsBtn, caLp);
        LinearLayout alertsAdv = addAdvancedDrawer(alertsCard);
        addSwitchRow(alertsAdv, tr("स्लो चार्जर को अलर्ट लॉग में सहेजें", "Log Slow Charger Events in Alerts"),
                tr("धीमे चार्जर की चेतावनियाँ डिटेक्शन अलर्ट में रिकॉर्ड करें", "Include slow charger warnings in security alert log"),
                Prefs.LOG_SLOW_CHARGER_ALERTS, null);"""
ma_txt = ma_txt.replace(alerts_end_anchor, alerts_adv, 1)

chart_end_anchor = "        chartCard.addView(healthChartView, hcvLp);"
assert chart_end_anchor in ma_txt, "chart_end_anchor not found"
chart_adv = """        chartCard.addView(healthChartView, hcvLp);
        LinearLayout chartAdv = addAdvancedDrawer(chartCard);
        addRangePercentSliderRow(chartAdv, tr("हेल्थ स्कोर लक्ष्य", "Target Health Score"),
                Prefs.HEALTH_TARGET_SCORE, 70, 95, 5, 85);"""
ma_txt = ma_txt.replace(chart_end_anchor, chart_adv, 1)

idle_end_anchor = "        idleCard.addView(idleLogContainer);"
assert idle_end_anchor in ma_txt, "idle_end_anchor not found"
idle_adv = """        idleCard.addView(idleLogContainer);
        LinearLayout idleAdv = addAdvancedDrawer(idleCard);
        addIntStepSliderRow(idleAdv, tr("न्यूनतम आइडल गणना अवधि", "Min Idle Window Duration"),
                Prefs.IDLE_MIN_MINUTES, 15, 120, 15, 30, "m");"""
ma_txt = ma_txt.replace(idle_end_anchor, idle_adv, 1)

monthly_end_anchor = "        monthlyCard.addView(monthlyInsightText);"
assert monthly_end_anchor in ma_txt, "monthly_end_anchor not found"
monthly_adv = """        monthlyCard.addView(monthlyInsightText);
        LinearLayout monthlyAdv = addAdvancedDrawer(monthlyCard);
        MaterialButton copyMonthlyBtn = makePillOutlinedButton(tr("📋 मासिक रिपोर्ट कॉपी करें", "📋 Copy 30-Day Report"));
        copyMonthlyBtn.setOnClickListener(v -> {
            android.content.ClipboardManager cm = (android.content.ClipboardManager) getSystemService(Context.CLIPBOARD_SERVICE);
            if (cm != null && monthlyInsightText != null) {
                cm.setPrimaryClip(android.content.ClipData.newPlainText("ChargeAlarm Report", monthlyInsightText.getText()));
                Toast.makeText(this, tr("मासिक रिपोर्ट क्लिपबोर्ड पर कॉपी हुई", "Monthly report copied to clipboard"), Toast.LENGTH_SHORT).show();
            }
        });
        monthlyAdv.addView(copyMonthlyBtn);"""
ma_txt = ma_txt.replace(monthly_end_anchor, monthly_adv, 1)

hist_end_anchor = "        histCard.addView(historyContainer);"
assert hist_end_anchor in ma_txt, "hist_end_anchor not found"
hist_adv = """        histCard.addView(historyContainer);
        LinearLayout histAdv = addAdvancedDrawer(histCard);
        addIntStepSliderRow(histAdv, tr("अधिकतम सेशन रिकॉर्ड सीमा", "Max Stored Charging Sessions"),
                Prefs.HISTORY_MAX_SESSIONS, 20, 100, 10, 50, "");
        addIntStepSliderRow(histAdv, tr("न्यूनतम सेशन अवधि फ़िल्टर", "Min Session Duration Filter"),
                Prefs.MIN_SESSION_MINUTES, 1, 10, 1, 1, "m");"""
ma_txt = ma_txt.replace(hist_end_anchor, hist_adv, 1)

# --- PROFILE & SETTINGS TAB ---
prof_adv_anchor = "        updateProfileSummaryLabel();\n        updateProfileAvatarViews();"
assert prof_adv_anchor in ma_txt, "prof_adv_anchor not found"
prof_adv = """        LinearLayout profAdv = addAdvancedDrawer(profileCard);
        addIntStepSliderRow(profAdv, tr("ऐप लॉक री-लॉक टाइमर", "App Lock Re-Lock Delay"),
                Prefs.APP_LOCK_RELOCK_SEC, 0, 300, 30, 0, "s");

        updateProfileSummaryLabel();
        updateProfileAvatarViews();"""
ma_txt = ma_txt.replace(prof_adv_anchor, prof_adv, 1)

old_cloud_card = """        // 0a. Cloud Backup & Data Sync Card (Google Auto-Sync + Google Drive Backup & Restore)
        LinearLayout cloudCard = addCard(col, dp(18), dp(16), dp(14));
        addCardHeader(cloudCard,
                tr("☁️ क्लाउड बैकअप और डेटा सिंक", "☁️ Cloud Backup & Data Sync"),
                tr("Google Drive और Google अकाउंट सिंक से अपनी सेटिंग्स, वॉइस अलर्ट व हिस्ट्री सुरक्षित रखें",
                   "Keep settings, voice alerts & history safe across devices with Google Drive & Auto-Sync"));

        cloudBackupStatusLabel = new TextView(this);
        cloudBackupStatusLabel.setTextSize(12f);
        cloudBackupStatusLabel.setTypeface(Typeface.DEFAULT_BOLD);
        cloudBackupStatusLabel.setTextColor(accentPrimary);
        cloudBackupStatusLabel.setPadding(dp(12), dp(9), dp(12), dp(9));
        GradientDrawable cbBg = new GradientDrawable();
        cbBg.setColor(primaryContainer);
        cbBg.setCornerRadius(dp(14));
        cloudBackupStatusLabel.setBackground(cbBg);
        LinearLayout.LayoutParams cbsLp = new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT);
        cbsLp.topMargin = dp(4);
        cbsLp.bottomMargin = dp(8);
        cloudCard.addView(cloudBackupStatusLabel, cbsLp);
        updateCloudBackupStatusLabel();

        addSwitchRow(cloudCard,
                tr("Google अकाउंट ऑटो-सिंक", "Google Account Auto-Sync"),
                tr("बदलाव होने पर सेटिंग्स अपने-आप Google क्लाउड बैकअप में सिंक हों",
                   "Automatically sync settings to Android Google Auto Backup"),
                Prefs.AUTO_CLOUD_SYNC, () -> {
                    CloudBackupManager.triggerGoogleAutoBackup(this);
                    updateCloudBackupStatusLabel();
                });

        LinearLayout cloudBtns = new LinearLayout(this);
        cloudBtns.setOrientation(LinearLayout.HORIZONTAL);
        LinearLayout.LayoutParams cbrLp = new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT);
        cbrLp.topMargin = dp(6);

        MaterialButton driveBackupBtn = makePillOutlinedButton(tr("☁️ Drive बैकअप सेव", "☁️ Save to Drive"));
        driveBackupBtn.setOnClickListener(v -> startCloudBackupExport());
        LinearLayout.LayoutParams cb1Lp = new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f);
        cb1Lp.rightMargin = dp(6);
        cloudBtns.addView(driveBackupBtn, cb1Lp);

        MaterialButton driveRestoreBtn = makePillOutlinedButton(tr("🔄 क्लाउड रीस्टोर", "🔄 Cloud Restore"));
        driveRestoreBtn.setOnClickListener(v -> startCloudBackupRestore());
        LinearLayout.LayoutParams cb2Lp = new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f);
        cb2Lp.leftMargin = dp(6);
        cloudBtns.addView(driveRestoreBtn, cb2Lp);
        cloudCard.addView(cloudBtns, cbrLp);

        MaterialButton syncNowBtn = makePillOutlinedButton(tr("✨ अभी Google क्लाउड सिंक करें", "✨ Sync Now to Google Cloud"));
        syncNowBtn.setOnClickListener(v -> {
            CloudBackupManager.triggerGoogleAutoBackup(this);
            updateCloudBackupStatusLabel();
            Toast.makeText(this,
                    tr("☁️ डेटा Google क्लाउड सिंक के लिए अपडेट हो गया",
                       "☁️ Settings queued for Google Cloud Auto-Sync"),
                    Toast.LENGTH_SHORT).show();
        });
        cloudCard.addView(syncNowBtn);"""
assert old_cloud_card in ma_txt, "old_cloud_card not found"

new_cloud_card = """        // 0a. Upgraded Cloud & Local Backup + Google Auto-Sync Card
        LinearLayout cloudCard = addCard(col, dp(18), dp(16), dp(14));
        addCardHeader(cloudCard,
                tr("☁️ क्लाउड बैकअप और डेटा सिंक", "☁️ Cloud Backup & Data Sync"),
                tr("Google Drive, लोकल स्टोरेज और Google ऑटो-सिंक से अपना पूरा डेटा सुरक्षित रखें",
                   "Back up & restore across devices via Google Drive, Local Storage & Google Auto-Sync"));

        cloudBackupStatusLabel = new TextView(this);
        cloudBackupStatusLabel.setTextSize(12f);
        cloudBackupStatusLabel.setLineSpacing(dp(2), 1f);
        cloudBackupStatusLabel.setTypeface(Typeface.DEFAULT_BOLD);
        cloudBackupStatusLabel.setTextColor(accentPrimary);
        cloudBackupStatusLabel.setPadding(dp(12), dp(10), dp(12), dp(10));
        GradientDrawable cbBg = new GradientDrawable();
        cbBg.setColor(primaryContainer);
        cbBg.setCornerRadius(dp(14));
        cloudBackupStatusLabel.setBackground(cbBg);
        LinearLayout.LayoutParams cbsLp = new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT);
        cbsLp.topMargin = dp(4);
        cbsLp.bottomMargin = dp(8);
        cloudCard.addView(cloudBackupStatusLabel, cbsLp);
        updateCloudBackupStatusLabel();

        addSwitchRow(cloudCard,
                tr("Google अकाउंट ऑटो-सिंक", "Google Account Auto-Sync"),
                tr("बदलाव होने पर सेटिंग्स अपने-आप Google क्लाउड बैकअप में सिंक हों",
                   "Automatically sync settings to Android Google Auto Backup"),
                Prefs.AUTO_CLOUD_SYNC, () -> {
                    CloudBackupManager.triggerGoogleAutoBackup(this);
                    updateCloudBackupStatusLabel();
                });

        LinearLayout backupRow = new LinearLayout(this);
        backupRow.setOrientation(LinearLayout.HORIZONTAL);
        LinearLayout.LayoutParams bkrLp = new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT);
        bkrLp.topMargin = dp(6);

        MaterialButton gDriveSaveBtn = makePillOutlinedButton(tr("☁️ Google Drive बैकअप", "☁️ Google Drive Backup"));
        gDriveSaveBtn.setOnClickListener(v -> startDirectGoogleDriveBackup());
        LinearLayout.LayoutParams bk1Lp = new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f);
        bk1Lp.rightMargin = dp(6);
        backupRow.addView(gDriveSaveBtn, bk1Lp);

        MaterialButton localSaveBtn = makePillOutlinedButton(tr("📁 लोकल स्टोरेज बैकअप", "📁 Local Storage Backup"));
        localSaveBtn.setOnClickListener(v -> startLocalStorageBackupDialog());
        LinearLayout.LayoutParams bk2Lp = new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f);
        bk2Lp.leftMargin = dp(6);
        backupRow.addView(localSaveBtn, bk2Lp);
        cloudCard.addView(backupRow, bkrLp);

        LinearLayout restoreRow = new LinearLayout(this);
        restoreRow.setOrientation(LinearLayout.HORIZONTAL);
        LinearLayout.LayoutParams rsrLp = new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT);
        rsrLp.topMargin = dp(6);

        MaterialButton smartRestoreBtn = makePillOutlinedButton(tr("🔄 बैकअप रीस्टोर करें", "🔄 Restore Backup"));
        smartRestoreBtn.setOnClickListener(v -> showSmartRestoreChooserDialog());
        LinearLayout.LayoutParams rs1Lp = new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f);
        rs1Lp.rightMargin = dp(6);
        restoreRow.addView(smartRestoreBtn, rs1Lp);

        MaterialButton manageFilesBtn = makePillOutlinedButton(tr("📂 बैकअप फ़ाइल मैनेजर", "📂 Manage Backups"));
        manageFilesBtn.setOnClickListener(v -> showLocalBackupManagerDialog());
        LinearLayout.LayoutParams rs2Lp = new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f);
        rs2Lp.leftMargin = dp(6);
        restoreRow.addView(manageFilesBtn, rs2Lp);
        cloudCard.addView(restoreRow, rsrLp);

        LinearLayout cloudAdv = addAdvancedDrawer(cloudCard);
        MaterialButton schedBackupBtn = makePillOutlinedButton(tr("🕒 ऑटो-बैकअप शेड्यूल चुनें", "🕒 Backup Schedule"));
        schedBackupBtn.setOnClickListener(v -> showBackupScheduleDialog());
        cloudAdv.addView(schedBackupBtn);

        addSwitchRow(cloudAdv,
                tr("चार्जिंग हिस्ट्री बैकअप में शामिल करें", "Include Charging History in Backup"),
                tr("सेशन रिकॉर्ड और हेल्थ डेटा भी बैकअप फ़ाइल में सहेजें", "Include charging sessions & health stats"),
                Prefs.BACKUP_INCLUDE_HISTORY, null);
        addSwitchRow(cloudAdv,
                tr("कस्टम वॉइस संदेश शामिल करें", "Include Custom Voice Greetings"),
                tr("आपका नाम और प्लग-इन/अनप्लग संदेश भी बैकअप हों", "Include personalized plug-in/unplug greetings"),
                Prefs.BACKUP_INCLUDE_GREETINGS, null);

        MaterialButton syncNowBtn = makePillOutlinedButton(tr("✨ अभी Google क्लाउड सिंक करें", "✨ Sync Now to Google Cloud"));
        syncNowBtn.setOnClickListener(v -> {
            CloudBackupManager.triggerGoogleAutoBackup(this);
            updateCloudBackupStatusLabel();
            Toast.makeText(this,
                    tr("☁️ डेटा Google क्लाउड सिंक के लिए अपडेट हो गया",
                       "☁️ Settings queued for Google Cloud Auto-Sync"),
                    Toast.LENGTH_SHORT).show();
        });
        cloudAdv.addView(syncNowBtn);"""
ma_txt = ma_txt.replace(old_cloud_card, new_cloud_card, 1)

appear_end_anchor = "        appearCard.addView(palActiveHint);"
assert appear_end_anchor in ma_txt, "appear_end_anchor not found"
appear_adv = """        appearCard.addView(palActiveHint);
        LinearLayout appearAdv = addAdvancedDrawer(appearCard);
        addSwitchRow(appearAdv, tr("कॉम्पैक्ट UI लेआउट मोड", "Compact UI Layout Mode"),
                tr("छोटी स्क्रीन के लिए कार्ड्स के बीच और कम जगह रखें", "Tighter card spacing for compact screens"),
                Prefs.COMPACT_UI_MODE, this::recreate);
        addSwitchRow(appearAdv, tr("एनीमेशन कम करें (लो-RAM बूस्ट)", "Reduce Animations (Low-RAM Boost)"),
                tr("पुराने या कम-RAM फोन पर स्मूथ स्पीड के लिए ट्रांज़िशन बंद करें", "Disable screen transitions for instant response"),
                Prefs.REDUCE_ANIMATIONS, null);"""
ma_txt = ma_txt.replace(appear_end_anchor, appear_adv, 1)

tts_end_anchor = "        ttsCard.addView(testVoiceBtn, tvlp);"
assert tts_end_anchor in ma_txt, "tts_end_anchor not found"
tts_adv = """        ttsCard.addView(testVoiceBtn, tvlp);
        LinearLayout ttsAdv = addAdvancedDrawer(ttsCard);
        addSwitchRow(ttsAdv, tr("ऑडियो डकिंग (अन्य आवाज़ धीमी करें)", "Audio Ducking While Speaking"),
                tr("वॉइस अलर्ट बोलते समय म्यूज़िक/वीडियो की आवाज़ हल्की करें", "Lower music/video volume during voice alerts"),
                Prefs.TTS_AUDIO_DUCKING, null);
        addSwitchRow(ttsAdv, tr("अलार्म ऑडियो स्ट्रीम उपयोग करें", "Use Alarm Audio Stream for TTS"),
                tr("साइलेंट मोड में भी वॉइस अलर्ट स्पष्ट सुनाई दे", "Speak voice alerts via Alarm stream"),
                Prefs.TTS_USE_ALARM_STREAM, null);"""
ma_txt = ma_txt.replace(tts_end_anchor, tts_adv, 1)

cust_end_anchor = "        custCard.addView(notifBtn);"
assert cust_end_anchor in ma_txt, "cust_end_anchor not found"
cust_adv = """        custCard.addView(notifBtn);
        LinearLayout custAdv = addAdvancedDrawer(custCard);
        MaterialButton resetDefaultsBtn = makePillOutlinedButton(tr("♻️ सेटिंग्स डिफ़ॉल्ट पर रीसेट करें", "♻️ Reset Settings to Defaults"));
        resetDefaultsBtn.setOnClickListener(v -> new AlertDialog.Builder(this)
                .setTitle(tr("सेटिंग्स रीसेट करें?", "Reset Settings?"))
                .setMessage(tr("सभी अलार्म व UI सेटिंग्स डिफ़ॉल्ट पर आ जाएँगी। आपकी चार्जिंग हिस्ट्री सुरक्षित रहेगी।",
                        "All alarm & UI settings will reset to defaults. Charging history will stay safe."))
                .setPositiveButton(tr("रीसेट करें", "Reset"), (d, w) -> {
                    prefs.edit().clear().apply();
                    Prefs.ensureDefaults(this);
                    recreate();
                })
                .setNegativeButton(tr("रद्द करें", "Cancel"), null)
                .show());
        custAdv.addView(resetDefaultsBtn);"""
ma_txt = ma_txt.replace(cust_end_anchor, cust_adv, 1)

old_temp_line = 'tempVal.setText(String.format(Locale.US, "%.1f°C", b.temperatureExactC));'
assert old_temp_line in ma_txt, "old_temp_line not found"
new_temp_line = 'tempVal.setText(prefs.getBoolean(Prefs.TEMP_UNIT_FAHRENHEIT, false) ? String.format(Locale.US, "%.1f°F", (b.temperatureExactC * 9.0 / 5.0) + 32.0) : String.format(Locale.US, "%.1f°C", b.temperatureExactC));'
ma_txt = ma_txt.replace(old_temp_line, new_temp_line, 1)

old_volt_line = 'voltVal.setText(String.format(Locale.US, "%.2f V", b.voltageMv / 1000.0));'
assert old_volt_line in ma_txt, "old_volt_line not found"
new_volt_line = 'voltVal.setText(prefs.getBoolean(Prefs.MONITOR_SHOW_MV, false) ? (b.voltageMv + " mV") : String.format(Locale.US, "%.2f V", b.voltageMv / 1000.0));'
ma_txt = ma_txt.replace(old_volt_line, new_volt_line, 1)

helper_anchor = "    private void addPercentSliderRow("
assert helper_anchor in ma_txt, "helper_anchor not found"

new_helpers = """    private LinearLayout addAdvancedDrawer(LinearLayout parentCard) {
        LinearLayout wrap = new LinearLayout(this);
        wrap.setOrientation(LinearLayout.VERTICAL);
        LinearLayout.LayoutParams wlp = new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT);
        wlp.topMargin = dp(8);

        TextView toggle = new TextView(this);
        toggle.setText(tr("⚙️ एडवांस सेटिंग्स  ▾", "⚙️ Advanced Settings  ▾"));
        toggle.setTextSize(12f);
        toggle.setTypeface(Typeface.DEFAULT_BOLD);
        toggle.setTextColor(accentPrimary);
        toggle.setGravity(Gravity.CENTER_VERTICAL);
        toggle.setPadding(dp(12), dp(8), dp(12), dp(8));
        GradientDrawable tbg = new GradientDrawable();
        tbg.setColor(bgTile);
        tbg.setCornerRadius(dp(14));
        tbg.setStroke(dp(1), strokeClr);
        toggle.setBackground(tbg);

        LinearLayout content = new LinearLayout(this);
        content.setOrientation(LinearLayout.VERTICAL);
        content.setVisibility(View.GONE);
        content.setPadding(dp(10), dp(10), dp(10), dp(8));
        GradientDrawable cbg = new GradientDrawable();
        cbg.setColor(bgTile);
        cbg.setCornerRadius(dp(16));
        content.setBackground(cbg);
        LinearLayout.LayoutParams clp = new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT);
        clp.topMargin = dp(6);

        toggle.setOnClickListener(v -> {
            try {
                if (DeviceCompat.isSafeForTransitions(this)) {
                    android.transition.TransitionManager.beginDelayedTransition(wrap);
                }
            } catch (Exception ignored) {}
            boolean open = content.getVisibility() != View.VISIBLE;
            content.setVisibility(open ? View.VISIBLE : View.GONE);
            toggle.setText(open
                    ? tr("⚙️ एडवांस सेटिंग्स  ▴", "⚙️ Advanced Settings  ▴")
                    : tr("⚙️ एडवांस सेटिंग्स  ▾", "⚙️ Advanced Settings  ▾"));
        });

        wrap.addView(toggle, new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT));
        wrap.addView(content, clp);
        parentCard.addView(wrap, wlp);
        return content;
    }

    private void addIntStepSliderRow(LinearLayout parent, String title, String prefKey, int minVal, int maxVal, int step, int defaultVal, String suffix) {
        LinearLayout row = new LinearLayout(this);
        row.setOrientation(LinearLayout.HORIZONTAL);
        row.setGravity(Gravity.CENTER_VERTICAL);
        row.setPadding(0, dp(6), 0, dp(2));

        TextView label = new TextView(this);
        label.setText(title);
        label.setTextSize(12.5f);
        label.setTypeface(Typeface.DEFAULT_BOLD);
        label.setTextColor(textPrimary);
        row.addView(label, new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f));

        int raw = prefs.getInt(prefKey, defaultVal);
        int snapped = Math.max(minVal, Math.min(maxVal, minVal + Math.round((raw - minVal) / (float) step) * step));
        TextView valTv = new TextView(this);
        valTv.setText(snapped + suffix);
        valTv.setTextSize(12.5f);
        valTv.setTypeface(Typeface.DEFAULT_BOLD);
        valTv.setTextColor(accentPrimary);
        row.addView(valTv);
        parent.addView(row);

        Slider slider = new Slider(this);
        slider.setValueFrom(minVal);
        slider.setValueTo(maxVal);
        slider.setStepSize(step);
        slider.setValue(snapped);
        slider.addOnChangeListener((s, v, fromUser) -> {
            int iv = Math.round(v);
            valTv.setText(iv + suffix);
            if (fromUser) {
                prefs.edit().putInt(prefKey, iv).apply();
                if (Prefs.HISTORY_MAX_SESSIONS.equals(prefKey)) {
                    getSharedPreferences("charge_history", Context.MODE_PRIVATE).edit().putInt("history_max_sessions", iv).apply();
                }
            }
        });
        parent.addView(slider);
    }

    private void startDirectGoogleDriveBackup() {
        try {
            CloudBackupManager.BackupResult res = CloudBackupManager.createLocalBackupFile(this, "Google Drive");
            updateCloudBackupStatusLabel();
            Uri contentUri = androidx.core.content.FileProvider.getUriForFile(
                    this, getPackageName() + ".fileprovider", res.file);
            Intent driveIntent = new Intent(Intent.ACTION_SEND);
            driveIntent.setType("application/json");
            driveIntent.putExtra(Intent.EXTRA_STREAM, contentUri);
            driveIntent.putExtra(Intent.EXTRA_SUBJECT, res.file.getName());
            driveIntent.addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION);
            driveIntent.setPackage("com.google.android.apps.docs");
            if (driveIntent.resolveActivity(getPackageManager()) != null) {
                startActivity(driveIntent);
                Toast.makeText(this,
                        tr("☁️ Google Drive खुल रहा है — 'Save' पर टैप करके बैकअप अपलोड करें",
                           "☁️ Opening Google Drive — tap Save to upload your backup"),
                        Toast.LENGTH_LONG).show();
            } else {
                Toast.makeText(this,
                        tr("Google Drive ऐप नहीं मिला — क्लाउड फ़ाइल पिकर खुल रहा है",
                           "Google Drive app not found — opening Cloud File Picker"),
                        Toast.LENGTH_SHORT).show();
                startCloudBackupExport();
            }
        } catch (Exception e) {
            Toast.makeText(this,
                    tr("Google Drive बैकअप में त्रुटि: " + e.getMessage(),
                       "Google Drive backup error: " + e.getMessage()),
                    Toast.LENGTH_LONG).show();
        }
    }

    private void startLocalStorageBackupDialog() {
        String[] opts = new String[]{
                tr("⚡ त्वरित लोकल बैकअप (ऐप फ़ाइल मैनेजर में सेव करें)", "⚡ Quick Local Backup (Save in App Manager)"),
                tr("📁 फोन के किसी भी फ़ोल्डर में सेव करें (Download / Documents)", "📁 Save to Phone Folder (Downloads / Documents)")
        };
        new AlertDialog.Builder(this)
                .setTitle(tr("लोकल स्टोरेज बैकअप", "Local Storage Backup"))
                .setItems(opts, (d, which) -> {
                    if (which == 0) {
                        try {
                            CloudBackupManager.BackupResult res = CloudBackupManager.createLocalBackupFile(this, "Local");
                            updateCloudBackupStatusLabel();
                            Toast.makeText(this,
                                    tr("✅ लोकल बैकअप सेव हुआ: " + res.file.getName() + " (" + res.itemCount + " आइटम)",
                                       "✅ Local backup saved: " + res.file.getName() + " (" + res.itemCount + " items)"),
                                    Toast.LENGTH_LONG).show();
                        } catch (Exception e) {
                            Toast.makeText(this, tr("बैकअप विफल: " + e.getMessage(), "Backup failed: " + e.getMessage()), Toast.LENGTH_LONG).show();
                        }
                    } else {
                        startCloudBackupExport();
                    }
                })
                .setNegativeButton(tr("रद्द करें", "Cancel"), null)
                .show();
    }

    private void showSmartRestoreChooserDialog() {
        String[] opts = new String[]{
                tr("☁️ Google Drive से रीस्टोर करें (Drive फ़ाइल चुनें)", "☁️ Restore from Google Drive"),
                tr("📁 लोकल स्टोरेज से रीस्टोर करें (फ़ोन फ़ोल्डर से चुनें)", "📁 Restore from Local Storage"),
                tr("📂 सेव किए गए लोकल बैकअप से 1-टैप रीस्टोर", "📂 1-Tap Restore from Managed Local Backups")
        };
        new AlertDialog.Builder(this)
                .setTitle(tr("कहाँ से डेटा रीस्टोर करें?", "Choose Restore Source"))
                .setItems(opts, (d, which) -> {
                    if (which == 0) {
                        Toast.makeText(this,
                                tr("साइड मेनू (☰) से Google Drive चुनें और अपनी ChargeAlarm बैकअप फ़ाइल पर टैप करें",
                                   "Select Google Drive from the sidebar (☰) and pick your ChargeAlarm backup JSON"),
                                Toast.LENGTH_LONG).show();
                        startCloudBackupRestore();
                    } else if (which == 1) {
                        startCloudBackupRestore();
                    } else {
                        showLocalBackupManagerDialog();
                    }
                })
                .setNegativeButton(tr("रद्द करें", "Cancel"), null)
                .show();
    }

    private void showLocalBackupManagerDialog() {
        File[] files = CloudBackupManager.listLocalBackups(this);
        if (files.length == 0) {
            Toast.makeText(this,
                    tr("अभी कोई लोकल बैकअप फ़ाइल नहीं है — पहले बैकअप बनाएँ",
                       "No local backup files yet — create a backup first"),
                    Toast.LENGTH_SHORT).show();
            return;
        }
        String[] labels = new String[files.length];
        java.text.SimpleDateFormat fmt = new java.text.SimpleDateFormat("dd MMM yyyy, hh:mm a", java.util.Locale.getDefault());
        for (int i = 0; i < files.length; i++) {
            String kb = String.format(java.util.Locale.US, "%.1f KB", Math.max(0.1, files[i].length() / 1024.0));
            labels[i] = files[i].getName() + "\n" + fmt.format(new java.util.Date(files[i].lastModified())) + " • " + kb;
        }
        new AlertDialog.Builder(this)
                .setTitle(tr("लोकल बैकअप फ़ाइल मैनेजर (" + files.length + ")", "Local Backup Manager (" + files.length + ")"))
                .setItems(labels, (d, idx) -> {
                    File chosen = files[idx];
                    String[] actions = new String[]{
                            tr("🔄 इस बैकअप से रीस्टोर करें", "🔄 Restore This Backup"),
                            tr("☁️ Google Drive पर अपलोड करें", "☁️ Upload to Google Drive"),
                            tr("🗑️ यह फ़ाइल डिलीट करें", "🗑️ Delete This File")
                    };
                    new AlertDialog.Builder(this)
                            .setTitle(chosen.getName())
                            .setItems(actions, (d2, act) -> {
                                if (act == 0) {
                                    try {
                                        int c = CloudBackupManager.importFromFile(this, chosen);
                                        Toast.makeText(this,
                                                tr("🔄 रीस्टोर सफल (" + c + " आइटम) — ऐप अपडेट हो रहा है",
                                                   "🔄 Restored (" + c + " items) — refreshing"),
                                                Toast.LENGTH_LONG).show();
                                        recreate();
                                    } catch (Exception e) {
                                        Toast.makeText(this, tr("रीस्टोर विफल", "Restore failed"), Toast.LENGTH_SHORT).show();
                                    }
                                } else if (act == 1) {
                                    try {
                                        Uri u = androidx.core.content.FileProvider.getUriForFile(
                                                this, getPackageName() + ".fileprovider", chosen);
                                        Intent share = new Intent(Intent.ACTION_SEND);
                                        share.setType("application/json");
                                        share.putExtra(Intent.EXTRA_STREAM, u);
                                        share.addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION);
                                        share.setPackage("com.google.android.apps.docs");
                                        if (share.resolveActivity(getPackageManager()) != null) {
                                            startActivity(share);
                                        } else {
                                            startActivity(Intent.createChooser(share.setPackage(null), tr("क्लाउड पर भेजें", "Send to Cloud")));
                                        }
                                    } catch (Exception ignored) {}
                                } else if (act == 2) {
                                    if (chosen.delete()) {
                                        updateCloudBackupStatusLabel();
                                        Toast.makeText(this, tr("बैकअप फ़ाइल डिलीट की गई", "Backup file deleted"), Toast.LENGTH_SHORT).show();
                                    }
                                }
                            }).show();
                })
                .setNegativeButton(tr("बंद करें", "Close"), null)
                .show();
    }

    private void showBackupScheduleDialog() {
        String[] modes = new String[]{
                CloudBackupManager.scheduleLabel(0, isHi),
                CloudBackupManager.scheduleLabel(1, isHi),
                CloudBackupManager.scheduleLabel(2, isHi),
                CloudBackupManager.scheduleLabel(3, isHi)
        };
        int cur = prefs.getInt(Prefs.BACKUP_SCHEDULE_MODE, 0);
        new AlertDialog.Builder(this)
                .setTitle(tr("ऑटो-बैकअप शेड्यूल (Zero-RAM)", "Auto-Backup Schedule (Zero-RAM)"))
                .setSingleChoiceItems(modes, cur, (d, which) -> {
                    prefs.edit().putInt(Prefs.BACKUP_SCHEDULE_MODE, which).apply();
                    updateCloudBackupStatusLabel();
                    d.dismiss();
                })
                .setNegativeButton(tr("रद्द करें", "Cancel"), null)
                .show();
    }

    private void showDesignCapacityDialog() {
        EditText et = new EditText(this);
        et.setInputType(InputType.TYPE_CLASS_NUMBER);
        int cur = prefs.getInt(Prefs.CUSTOM_DESIGN_MAH, 0);
        if (cur > 0) et.setText(String.valueOf(cur));
        et.setHint(tr("जैसे: 5000 (0 = ऑटो डिटेक्ट)", "e.g. 5000 (0 = Auto Detect)"));
        new AlertDialog.Builder(this)
                .setTitle(tr("डिज़ाइन बैटरी क्षमता (mAh)", "Design Battery Capacity (mAh)"))
                .setView(et)
                .setPositiveButton(tr("सेव करें", "Save"), (d, w) -> {
                    try {
                        int val = Integer.parseInt(et.getText().toString().trim());
                        prefs.edit().putInt(Prefs.CUSTOM_DESIGN_MAH, Math.max(0, Math.min(20000, val))).apply();
                        refreshStats();
                    } catch (Exception ignored) {
                        prefs.edit().putInt(Prefs.CUSTOM_DESIGN_MAH, 0).apply();
                    }
                })
                .setNegativeButton(tr("रद्द करें", "Cancel"), null)
                .show();
    }

    private void addPercentSliderRow("""

ma_txt = ma_txt.replace(helper_anchor, new_helpers, 1)

ma_p.write_text(ma_txt, encoding="utf-8")
print("All v19.0 Backup/Restore + Universal Advanced Settings patches applied cleanly!")
EOF_V19
