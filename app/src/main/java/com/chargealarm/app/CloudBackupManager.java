package com.chargealarm.app;

import android.app.backup.BackupManager;
import android.content.Context;
import android.content.SharedPreferences;
import android.net.Uri;

import org.json.JSONObject;

import java.io.BufferedReader;
import java.io.InputStream;
import java.io.InputStreamReader;
import java.io.OutputStream;
import java.nio.charset.StandardCharsets;
import java.text.SimpleDateFormat;
import java.util.Date;
import java.util.Iterator;
import java.util.Locale;
import java.util.Map;

public class CloudBackupManager {

    public static String suggestedFileName() {
        String date = new SimpleDateFormat("yyyyMMdd_HHmm", Locale.US).format(new Date());
        return "ChargeAlarm_CloudBackup_" + date + ".json";
    }

    public static void triggerGoogleAutoBackup(Context ctx) {
        try {
            if (Prefs.get(ctx).getBoolean(Prefs.AUTO_CLOUD_SYNC, true)) {
                new BackupManager(ctx).dataChanged();
                Prefs.get(ctx).edit().putLong(Prefs.LAST_CLOUD_SYNC_TIME, System.currentTimeMillis()).apply();
            }
        } catch (Exception ignored) {}
    }

    private static JSONObject serializePrefs(SharedPreferences sp) throws Exception {
        JSONObject out = new JSONObject();
        Map<String, ?> all = sp.getAll();
        for (Map.Entry<String, ?> entry : all.entrySet()) {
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
            out.put(entry.getKey(), item);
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

    public static int exportToUri(Context ctx, Uri uri) throws Exception {
        SharedPreferences settings = Prefs.get(ctx);
        SharedPreferences history = ctx.getSharedPreferences("charge_history", Context.MODE_PRIVATE);

        JSONObject root = new JSONObject();
        root.put("app", "ChargeAlarm");
        root.put("schema", 1);
        root.put("version", "18.0");
        root.put("exportedAt", System.currentTimeMillis());

        JSONObject settingsJson = serializePrefs(settings);
        JSONObject historyJson = serializePrefs(history);
        root.put("settings", settingsJson);
        root.put("history", historyJson);

        byte[] data = root.toString(2).getBytes(StandardCharsets.UTF_8);
        try (OutputStream os = ctx.getContentResolver().openOutputStream(uri, "wt")) {
            if (os == null) throw new IllegalStateException("Cannot open output stream");
            os.write(data);
            os.flush();
        }
        settings.edit().putLong(Prefs.LAST_CLOUD_BACKUP_TIME, System.currentTimeMillis()).apply();
        triggerGoogleAutoBackup(ctx);
        return settingsJson.length() + historyJson.length();
    }

    public static int importFromUri(Context ctx, Uri uri) throws Exception {
        StringBuilder sb = new StringBuilder();
        try (InputStream is = ctx.getContentResolver().openInputStream(uri)) {
            if (is == null) throw new IllegalStateException("Cannot open input stream");
            try (BufferedReader br = new BufferedReader(new InputStreamReader(is, StandardCharsets.UTF_8))) {
                String line;
                while ((line = br.readLine()) != null) {
                    sb.append(line).append('\n');
                }
            }
        }
        JSONObject root = new JSONObject(sb.toString());
        if (!"ChargeAlarm".equals(root.optString("app", ""))) {
            throw new IllegalArgumentException("Invalid ChargeAlarm backup file");
        }
        SharedPreferences settings = Prefs.get(ctx);
        SharedPreferences history = ctx.getSharedPreferences("charge_history", Context.MODE_PRIVATE);

        int restored = 0;
        restored += restorePrefs(settings, root.optJSONObject("settings"));
        restored += restorePrefs(history, root.optJSONObject("history"));
        settings.edit().putLong(Prefs.LAST_CLOUD_BACKUP_TIME, System.currentTimeMillis()).apply();
        triggerGoogleAutoBackup(ctx);
        return restored;
    }

    public static String formatStatus(Context ctx, boolean isHi) {
        SharedPreferences sp = Prefs.get(ctx);
        boolean autoSync = sp.getBoolean(Prefs.AUTO_CLOUD_SYNC, true);
        long lastBackup = sp.getLong(Prefs.LAST_CLOUD_BACKUP_TIME, 0L);
        long lastSync = sp.getLong(Prefs.LAST_CLOUD_SYNC_TIME, 0L);
        SimpleDateFormat fmt = new SimpleDateFormat("dd MMM, hh:mm a", Locale.getDefault());

        String syncState = autoSync
                ? (isHi ? "Google ऑटो-सिंक: चालू ✓" : "Google Auto-Sync: ON ✓")
                : (isHi ? "Google ऑटो-सिंक: बंद" : "Google Auto-Sync: OFF");
        if (lastBackup > 0L) {
            return syncState + "  •  " + (isHi ? "अंतिम क्लाउड बैकअप: " : "Last Cloud Backup: ") + fmt.format(new Date(lastBackup));
        } else if (lastSync > 0L) {
            return syncState + "  •  " + (isHi ? "अंतिम सिंक: " : "Last Sync: ") + fmt.format(new Date(lastSync));
        }
        return syncState + "  •  " + (isHi ? "अभी तक कोई मैनुअल बैकअप नहीं" : "No manual cloud backup yet");
    }
}
