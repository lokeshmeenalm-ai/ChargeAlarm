#!/usr/bin/env bash
set -euo pipefail

# 1. Create Android Auto Backup XML rules (Google Account / Google Drive Auto-Sync)
mkdir -p app/src/main/res/xml

cat << 'EOF_BACKUP_RULES' > app/src/main/res/xml/backup_rules.xml
<?xml version="1.0" encoding="utf-8"?>
<full-backup-content>
    <include domain="sharedpref" path="settings.xml" />
    <include domain="sharedpref" path="charge_history.xml" />
</full-backup-content>
EOF_BACKUP_RULES

cat << 'EOF_DATA_RULES' > app/src/main/res/xml/data_extraction_rules.xml
<?xml version="1.0" encoding="utf-8"?>
<data-extraction-rules>
    <cloud-backup>
        <include domain="sharedpref" path="settings.xml" />
        <include domain="sharedpref" path="charge_history.xml" />
    </cloud-backup>
    <device-transfer>
        <include domain="sharedpref" path="settings.xml" />
        <include domain="sharedpref" path="charge_history.xml" />
    </device-transfer>
</data-extraction-rules>
EOF_DATA_RULES

# 2. Create CloudBackupManager.java (Google Auto Backup + Google Drive / Cloud SAF JSON Backup & Restore)
cat << 'EOF_CLOUD_MGR' > app/src/main/java/com/chargealarm/app/CloudBackupManager.java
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
EOF_CLOUD_MGR

# 3. Apply v18.0 patches to build.gradle, AndroidManifest.xml, Prefs.java, and MainActivity.java
python3 - << 'EOF_V18'
import pathlib, re

def patch_file(path_str, replacements):
    p = pathlib.Path(path_str)
    txt = p.read_text(encoding="utf-8")
    for idx, (old, new) in enumerate(replacements):
        if old not in txt:
            raise RuntimeError(f"Patch failed on {path_str} step {idx}: anchor not found:\n{old[:240]}")
        txt = txt.replace(old, new, 1)
    p.write_text(txt, encoding="utf-8")

# 3a. app/build.gradle: versionCode 23 -> 24, versionName '17.1' -> '18.0'
patch_file("app/build.gradle", [
    ("versionCode 23", "versionCode 24"),
    ("versionName '17.1'", "versionName '18.0'")
])

# 3b. AndroidManifest.xml: wire backup_rules & data_extraction_rules
patch_file("app/src/main/AndroidManifest.xml", [
    (
        'android:allowBackup="true"',
        'android:allowBackup="true"\n        android:fullBackupContent="@xml/backup_rules"\n        android:dataExtractionRules="@xml/data_extraction_rules"'
    )
])

# 3c. Prefs.java: add Cloud Backup & Sync keys
patch_file("app/src/main/java/com/chargealarm/app/Prefs.java", [
    (
        'public static final String CUSTOM_PLUG_GREETING = "custom_plug_greeting";',
        'public static final String CUSTOM_PLUG_GREETING = "custom_plug_greeting";\n'
        '    public static final String AUTO_CLOUD_SYNC = "auto_cloud_sync";\n'
        '    public static final String LAST_CLOUD_BACKUP_TIME = "last_cloud_backup_time";\n'
        '    public static final String LAST_CLOUD_SYNC_TIME = "last_cloud_sync_time";'
    )
])

# 3d. MainActivity.java:
ma_p = pathlib.Path("app/src/main/java/com/chargealarm/app/MainActivity.java")
ma_txt = ma_p.read_text(encoding="utf-8")

# Version string bump
ma_txt = ma_txt.replace("Material You v17.1", "Material You v18.0")

# Add cloudBackupStatusLabel field + ActivityResultLaunchers for Google Drive / Cloud Backup & Restore
assert "private TextView profileSummaryLabel, profileNameHeading;" in ma_txt, "profileNameHeading field not found"
ma_txt = ma_txt.replace(
    "private TextView profileSummaryLabel, profileNameHeading;",
    "private TextView profileSummaryLabel, profileNameHeading, cloudBackupStatusLabel;",
    1
)

ringtone_launcher_anchor = """    private final ActivityResultLauncher<Intent> ringtoneLauncher =
            registerForActivityResult(new ActivityResultContracts.StartActivityForResult(), res -> {
                if (res.getResultCode() == RESULT_OK && res.getData() != null) {
                    Uri uri = res.getData().getParcelableExtra(RingtoneManager.EXTRA_RINGTONE_PICKED_URI);
                    String val = uri != null ? uri.toString() : "";
                    prefs.edit().putString(Prefs.ALARM_RINGTONE_URI, val).apply();
                    updateRingtoneLabel();
                }
            });"""
assert ringtone_launcher_anchor in ma_txt, "ringtoneLauncher anchor not found"

cloud_launchers = ringtone_launcher_anchor + """

    private final ActivityResultLauncher<Intent> cloudBackupCreateLauncher =
            registerForActivityResult(new ActivityResultContracts.StartActivityForResult(), res -> {
                if (res.getResultCode() == RESULT_OK && res.getData() != null && res.getData().getData() != null) {
                    try {
                        int count = CloudBackupManager.exportToUri(this, res.getData().getData());
                        updateCloudBackupStatusLabel();
                        Toast.makeText(this,
                                tr("☁️ क्लाउड बैकअप सफलतापूर्वक सेव हुआ (" + count + " सेटिंग्स व रिकॉर्ड)",
                                   "☁️ Cloud backup saved successfully (" + count + " items)"),
                                Toast.LENGTH_LONG).show();
                    } catch (Exception e) {
                        Toast.makeText(this,
                                tr("बैकअप सेव करने में त्रुटि: " + e.getMessage(),
                                   "Backup failed: " + e.getMessage()),
                                Toast.LENGTH_LONG).show();
                    }
                }
            });

    private final ActivityResultLauncher<Intent> cloudBackupRestoreLauncher =
            registerForActivityResult(new ActivityResultContracts.StartActivityForResult(), res -> {
                if (res.getResultCode() == RESULT_OK && res.getData() != null && res.getData().getData() != null) {
                    try {
                        int count = CloudBackupManager.importFromUri(this, res.getData().getData());
                        Toast.makeText(this,
                                tr("🔄 क्लाउड बैकअप रीस्टोर हुआ (" + count + " आइटम) — ऐप अपडेट हो रहा है",
                                   "🔄 Cloud backup restored (" + count + " items) — refreshing app"),
                                Toast.LENGTH_LONG).show();
                        recreate();
                    } catch (Exception e) {
                        Toast.makeText(this,
                                tr("बैकअप रीस्टोर नहीं हो सका: मान्य ChargeAlarm बैकअप फ़ाइल चुनें",
                                   "Restore failed: please choose a valid ChargeAlarm backup file"),
                                Toast.LENGTH_LONG).show();
                    }
                }
            });"""

ma_txt = ma_txt.replace(ringtone_launcher_anchor, cloud_launchers, 1)

# 1 & 5. Alarms Tab: Remove 'सभी खोलें' (Expand All) button & polish header/card spacing
old_alarms_hdr = """        LinearLayout alarmHeaderRow = new LinearLayout(this);
        alarmHeaderRow.setOrientation(LinearLayout.HORIZONTAL);
        alarmHeaderRow.setGravity(Gravity.CENTER_VERTICAL);
        LinearLayout.LayoutParams ahrLp = new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT);
        ahrLp.bottomMargin = dp(6);
        TextView alarmSecTitle = new TextView(this);
        alarmSecTitle.setText(tr("अलार्म नियंत्रण", "Alarm Controls"));
        alarmSecTitle.setTextSize(12.5f);
        alarmSecTitle.setTypeface(Typeface.DEFAULT_BOLD);
        alarmSecTitle.setTextColor(textSub);
        alarmHeaderRow.addView(alarmSecTitle, new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f));
        alarmHeaderRow.addView(makeExpandToggleChip(col));
        col.addView(alarmHeaderRow, ahrLp);"""
assert old_alarms_hdr in ma_txt, "old_alarms_hdr not found"

new_alarms_hdr = """        TextView alarmSecTitle = new TextView(this);
        alarmSecTitle.setText(tr("अलार्म और नोटिफिकेशन नियंत्रण", "Alarm & Notification Controls"));
        alarmSecTitle.setTextSize(14f);
        alarmSecTitle.setTypeface(Typeface.DEFAULT_BOLD);
        alarmSecTitle.setTextColor(textPrimary);
        alarmSecTitle.setPadding(dp(4), dp(2), dp(4), dp(8));
        col.addView(alarmSecTitle);"""

ma_txt = ma_txt.replace(old_alarms_hdr, new_alarms_hdr, 1)

# 1. Safety Tab: Remove 'सभी खोलें' (Expand All) button
old_safety_expand = "        safetyQuickBar.addView(makeExpandToggleChip(col));\n"
assert old_safety_expand in ma_txt, "old_safety_expand not found"
ma_txt = ma_txt.replace(old_safety_expand, "", 1)

# 1 & 4. History Tab: Fix ScrollView clipping, remove 'सभी खोलें', fix 'विश्लेषण और सेशन रिपोर्ट' overlap, polish cards & session rows
old_hist_sv = """    private View buildHistoryTab() {
        ScrollView sv = new ScrollView(this);
        sv.setClipToPadding(false);
        LinearLayout col = new LinearLayout(this);
        col.setOrientation(LinearLayout.VERTICAL);
        col.setPadding(dp(16), dp(6), dp(16), dp(56));
        sv.addView(col);"""
assert old_hist_sv in ma_txt, "old_hist_sv not found"

new_hist_sv = """    private View buildHistoryTab() {
        ScrollView sv = new ScrollView(this);
        sv.setClipToPadding(true);
        sv.setClipChildren(true);
        sv.setOverScrollMode(View.OVER_SCROLL_IF_CONTENT_SCROLLS);
        LinearLayout col = new LinearLayout(this);
        col.setOrientation(LinearLayout.VERTICAL);
        col.setPadding(dp(14), dp(6), dp(14), dp(28));
        sv.addView(col);"""
ma_txt = ma_txt.replace(old_hist_sv, new_hist_sv, 1)

old_hist_quick = """        LinearLayout histQuickRow = new LinearLayout(this);
        histQuickRow.setOrientation(LinearLayout.HORIZONTAL);
        histQuickRow.setGravity(Gravity.END | Gravity.CENTER_VERTICAL);
        LinearLayout.LayoutParams hqrLp = new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT);
        hqrLp.bottomMargin = dp(6);
        TextView histSecLabel = new TextView(this);
        histSecLabel.setText(tr("विश्लेषण और सेशन रिपोर्ट", "Analytics & Session Reports"));
        histSecLabel.setTextSize(12f);
        histSecLabel.setTypeface(Typeface.DEFAULT_BOLD);
        histSecLabel.setTextColor(textSub);
        histQuickRow.addView(histSecLabel, new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f));
        histQuickRow.addView(makeExpandToggleChip(histChargingContainer));
        histChargingContainer.addView(histQuickRow, hqrLp);"""
assert old_hist_quick in ma_txt, "old_hist_quick not found"

new_hist_header = """        TextView histSecLabel = new TextView(this);
        histSecLabel.setText(tr("विश्लेषण और सेशन रिपोर्ट", "Analytics & Session Reports"));
        histSecLabel.setTextSize(14f);
        histSecLabel.setTypeface(Typeface.DEFAULT_BOLD);
        histSecLabel.setTextColor(textPrimary);
        histSecLabel.setGravity(Gravity.START | Gravity.CENTER_VERTICAL);
        histSecLabel.setPadding(dp(4), dp(4), dp(4), dp(8));
        LinearLayout.LayoutParams hslLp = new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT);
        hslLp.topMargin = dp(2);
        hslLp.bottomMargin = dp(6);
        histChargingContainer.addView(histSecLabel, hslLp);"""
ma_txt = ma_txt.replace(old_hist_quick, new_hist_header, 1)

# Polish History chart spacing so HealthChartView never collides with header text
old_chart_add = """        healthChartView = new HealthChartView(this);
        healthChartView.setDarkTheme(isDark);
        chartCard.addView(healthChartView);"""
assert old_chart_add in ma_txt, "old_chart_add not found"
new_chart_add = """        healthChartView = new HealthChartView(this);
        healthChartView.setDarkTheme(isDark);
        LinearLayout.LayoutParams hcvLp = new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT);
        hcvLp.topMargin = dp(8);
        hcvLp.bottomMargin = dp(4);
        chartCard.addView(healthChartView, hcvLp);"""
ma_txt = ma_txt.replace(old_chart_add, new_chart_add, 1)

# Polish History session list cards in renderHistory()
old_hist_row = """            row.setTextSize(12.5f);
            row.setTextColor(textPrimary);
            row.setPadding(dp(14), dp(11), dp(14), dp(11));
            GradientDrawable bg = new GradientDrawable();
            bg.setColor(bgTile);
            bg.setCornerRadius(dp(16));
            row.setBackground(bg);
            LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(
                    LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT);
            lp.bottomMargin = dp(6);"""
assert old_hist_row in ma_txt, "old_hist_row not found"
new_hist_row = """            row.setTextSize(12.5f);
            row.setTextColor(textPrimary);
            row.setLineSpacing(dp(2), 1f);
            row.setPadding(dp(14), dp(12), dp(14), dp(12));
            GradientDrawable bg = new GradientDrawable();
            bg.setColor(bgTile);
            bg.setCornerRadius(dp(16));
            bg.setStroke(dp(1), strokeClr);
            row.setBackground(bg);
            LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(
                    LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT);
            lp.topMargin = dp(2);
            lp.bottomMargin = dp(6);"""
ma_txt = ma_txt.replace(old_hist_row, new_hist_row, 1)

# 1, 2 & 3. Settings & Profile Tab:
#   - Clean Material 3 Google-Apps header (remove 'सभी खोलें')
#   - Modern Google-Apps Profile & Settings spacing + smooth slide-fade openSettingsTab()
#   - Add full '☁️ क्लाउड बैकअप और डेटा सिंक' (Cloud Backup & Data Sync) card!
old_set_hdr = """        LinearLayout setTopRow = new LinearLayout(this);
        setTopRow.setOrientation(LinearLayout.HORIZONTAL);
        setTopRow.setGravity(Gravity.CENTER_VERTICAL);
        LinearLayout.LayoutParams strLp = new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT);
        strLp.bottomMargin = dp(8);

        setTopRow.addView(makeQuickChip(tr("← वापस", "← Back"), v -> returnFromSettingsTab()));
        TextView setTitle = new TextView(this);
        setTitle.setText(tr("प्रोफ़ाइल और सभी सेटिंग्स", "Profile & All Settings"));
        setTitle.setTextSize(14f);
        setTitle.setTypeface(Typeface.DEFAULT_BOLD);
        setTitle.setTextColor(textPrimary);
        setTitle.setPadding(dp(6), 0, dp(6), 0);
        setTopRow.addView(setTitle, new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f));
        setTopRow.addView(makeExpandToggleChip(col));
        col.addView(setTopRow, strLp);"""
assert old_set_hdr in ma_txt, "old_set_hdr not found"

new_set_hdr = """        LinearLayout setTopRow = new LinearLayout(this);
        setTopRow.setOrientation(LinearLayout.HORIZONTAL);
        setTopRow.setGravity(Gravity.CENTER_VERTICAL);
        setTopRow.setPadding(dp(2), dp(2), dp(2), dp(4));
        LinearLayout.LayoutParams strLp = new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT);
        strLp.bottomMargin = dp(10);

        setTopRow.addView(makeQuickChip(tr("← वापस", "← Back"), v -> returnFromSettingsTab()));
        TextView setTitle = new TextView(this);
        setTitle.setText(tr("प्रोफ़ाइल और सेटिंग्स", "Profile & Settings"));
        setTitle.setTextSize(17f);
        setTitle.setTypeface(Typeface.DEFAULT_BOLD);
        setTitle.setTextColor(textPrimary);
        setTitle.setPadding(dp(8), 0, dp(4), 0);
        setTopRow.addView(setTitle, new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f));
        col.addView(setTopRow, strLp);"""
ma_txt = ma_txt.replace(old_set_hdr, new_set_hdr, 1)

# Add Cloud Backup & Data Sync card right after updateProfileAvatarViews() inside buildSettingsTab()
prof_end_anchor = """        updateProfileSummaryLabel();
        updateProfileAvatarViews();"""
assert prof_end_anchor in ma_txt, "prof_end_anchor not found"

cloud_backup_card = prof_end_anchor + """

        // 0a. Cloud Backup & Data Sync Card (Google Auto-Sync + Google Drive Backup & Restore)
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
ma_txt = ma_txt.replace(prof_end_anchor, cloud_backup_card, 1)

# Upgrade openSettingsTab() with smooth Material 3 Google-Apps slide + fade transition
old_open_settings = """        if (tabSettings != null) {
            tabSettings.setVisibility(View.VISIBLE);
            int animMs = DeviceCompat.tabAnimDurationMs(this);
            if (animMs > 0) {
                tabSettings.setAlpha(0f);
                tabSettings.animate().alpha(1f).setDuration(animMs).start();
            } else {
                tabSettings.setAlpha(1f);
            }
        }"""
assert old_open_settings in ma_txt, "old_open_settings not found"

new_open_settings = """        if (tabSettings != null) {
            tabSettings.setVisibility(View.VISIBLE);
            if (tabSettings instanceof ScrollView) {
                tabSettings.scrollTo(0, 0);
            }
            int animMs = DeviceCompat.tabAnimDurationMs(this);
            if (animMs > 0) {
                tabSettings.setAlpha(0f);
                tabSettings.setTranslationY(dp(16));
                tabSettings.animate()
                        .alpha(1f)
                        .translationY(0f)
                        .setDuration(animMs)
                        .setInterpolator(new android.view.animation.DecelerateInterpolator())
                        .start();
            } else {
                tabSettings.setAlpha(1f);
                tabSettings.setTranslationY(0f);
            }
        }"""
ma_txt = ma_txt.replace(old_open_settings, new_open_settings, 1)

# Remove unused makeExpandToggleChip and setAllCollapsibleExpanded, and add Cloud Backup helper methods in their place
m_exp = re.search(
    r'    private TextView makeExpandToggleChip\(LinearLayout container\) \{.*?    private void addPercentSliderRow\(',
    ma_txt,
    re.S
)
assert m_exp is not None, "makeExpandToggleChip block not found"

cloud_helpers = """    private void updateCloudBackupStatusLabel() {
        if (cloudBackupStatusLabel != null) {
            cloudBackupStatusLabel.setText(CloudBackupManager.formatStatus(this, isHi));
        }
    }

    private void startCloudBackupExport() {
        try {
            Intent intent = new Intent(Intent.ACTION_CREATE_DOCUMENT);
            intent.addCategory(Intent.CATEGORY_OPENABLE);
            intent.setType("application/json");
            intent.putExtra(Intent.EXTRA_TITLE, CloudBackupManager.suggestedFileName());
            cloudBackupCreateLauncher.launch(intent);
        } catch (Exception e) {
            Toast.makeText(this,
                    tr("क्लाउड पिकर खुल नहीं सका", "Could not open cloud document picker"),
                    Toast.LENGTH_SHORT).show();
        }
    }

    private void startCloudBackupRestore() {
        try {
            Intent intent = new Intent(Intent.ACTION_OPEN_DOCUMENT);
            intent.addCategory(Intent.CATEGORY_OPENABLE);
            intent.setType("*/*");
            intent.putExtra(Intent.EXTRA_MIME_TYPES, new String[]{"application/json", "text/plain"});
            cloudBackupRestoreLauncher.launch(intent);
        } catch (Exception e) {
            Toast.makeText(this,
                    tr("बैकअप फ़ाइल पिकर खुल नहीं सका", "Could not open backup file picker"),
                    Toast.LENGTH_SHORT).show();
        }
    }

    private void addPercentSliderRow("""

ma_txt = ma_txt[:m_exp.start()] + cloud_helpers + ma_txt[m_exp.end():]

# Ensure zero remaining references to 'सभी खोलें' or 'makeExpandToggleChip'
assert "सभी खोलें" not in ma_txt, "Remaining 'सभी खोलें' found!"
assert "makeExpandToggleChip" not in ma_txt, "Remaining 'makeExpandToggleChip' found!"

ma_p.write_text(ma_txt, encoding="utf-8")
print("All v18.0 UI, Cloud Backup & History Overlap Fix patches applied cleanly!")
EOF_V18
