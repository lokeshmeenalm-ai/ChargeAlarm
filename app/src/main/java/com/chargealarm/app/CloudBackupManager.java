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
