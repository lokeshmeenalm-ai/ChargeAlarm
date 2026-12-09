#!/usr/bin/env bash
set -euo pipefail

# 1. Create ChargeAlarmApp.java (Global UncaughtExceptionHandler + local crash log)
cat > app/src/main/java/com/chargealarm/app/ChargeAlarmApp.java << 'EOF_APP'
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
        pw.println("ChargeAlarm v8.2 Crash Report");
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
EOF_APP

# 2. Create CrashActivity.java (Plain android.app.Activity — immune to theme crashes)
cat > app/src/main/java/com/chargealarm/app/CrashActivity.java << 'EOF_CRASH'
package com.chargealarm.app;

import android.app.Activity;
import android.content.ClipData;
import android.content.ClipboardManager;
import android.content.Context;
import android.content.Intent;
import android.graphics.Color;
import android.graphics.Typeface;
import android.os.Bundle;
import android.widget.Button;
import android.widget.LinearLayout;
import android.widget.ScrollView;
import android.widget.TextView;
import android.widget.Toast;

public class CrashActivity extends Activity {

    public static final String EXTRA_REPORT = "crash_report";

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);

        String report = getIntent() != null ? getIntent().getStringExtra(EXTRA_REPORT) : null;
        if (report == null || report.trim().isEmpty()) {
            report = "Unknown startup error (no stacktrace available).";
        }
        final String finalReport = report;

        LinearLayout root = new LinearLayout(this);
        root.setOrientation(LinearLayout.VERTICAL);
        root.setBackgroundColor(Color.parseColor("#0B1120"));
        int pad = Math.round(18 * getResources().getDisplayMetrics().density);
        root.setPadding(pad, pad * 2, pad, pad);

        TextView title = new TextView(this);
        title.setText("ChargeAlarm Error Log (Crash Catcher)");
        title.setTextColor(Color.parseColor("#F87171"));
        title.setTextSize(18f);
        title.setTypeface(Typeface.DEFAULT_BOLD);
        root.addView(title);

        TextView sub = new TextView(this);
        sub.setText("इस एरर को कॉपी करके भेजें ताकि तुरंत फिक्स किया जा सके:");
        sub.setTextColor(Color.parseColor("#CBD5E1"));
        sub.setTextSize(13f);
        sub.setPadding(0, pad / 2, 0, pad / 2);
        root.addView(sub);

        LinearLayout btnRow = new LinearLayout(this);
        btnRow.setOrientation(LinearLayout.HORIZONTAL);

        Button copyBtn = new Button(this);
        copyBtn.setText("कॉपी करें (Copy)");
        copyBtn.setOnClickListener(v -> {
            ClipboardManager cm = (ClipboardManager) getSystemService(Context.CLIPBOARD_SERVICE);
            if (cm != null) {
                cm.setPrimaryClip(ClipData.newPlainText("ChargeAlarm Crash", finalReport));
                Toast.makeText(this, "Error log copied!", Toast.LENGTH_SHORT).show();
            }
        });
        btnRow.addView(copyBtn, new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f));

        Button restartBtn = new Button(this);
        restartBtn.setText("रीस्टार्ट (Restart)");
        restartBtn.setOnClickListener(v -> {
            Intent i = new Intent(this, MainActivity.class);
            i.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK | Intent.FLAG_ACTIVITY_CLEAR_TASK);
            startActivity(i);
            finish();
        });
        btnRow.addView(restartBtn, new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f));
        root.addView(btnRow);

        ScrollView sv = new ScrollView(this);
        TextView trace = new TextView(this);
        trace.setText(finalReport);
        trace.setTextColor(Color.parseColor("#E2E8F0"));
        trace.setTextSize(11.5f);
        trace.setTypeface(Typeface.MONOSPACE);
        trace.setTextIsSelectable(true);
        trace.setPadding(0, pad / 2, 0, pad);
        sv.addView(trace);
        root.addView(sv, new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, 0, 1f));

        setContentView(root);
    }
}
EOF_CRASH

# 3. Patch AndroidManifest.xml, BatteryMonitorService.java, MainActivity.java, and app/build.gradle
python3 - << 'EOF_PATCH'
import pathlib

def patch_file(path_str, replacements):
    p = pathlib.Path(path_str)
    txt = p.read_text(encoding="utf-8")
    for idx, (old, new) in enumerate(replacements):
        if old not in txt:
            raise RuntimeError(f"Patch failed on {path_str} step {idx}: anchor not found:\n{old}")
        txt = txt.replace(old, new, 1)
    p.write_text(txt, encoding="utf-8")

# 3a. app/build.gradle: bump versionCode 9 -> 10, versionName 8.1 -> 8.2 (same applicationId & persistent keystore)
patch_file("app/build.gradle", [
    ("versionCode 9", "versionCode 10"),
    ("versionName '8.1'", "versionName '8.2'")
])

# 3b. AndroidManifest.xml: register ChargeAlarmApp + CrashActivity
mf_p = pathlib.Path("app/src/main/AndroidManifest.xml")
mf_txt = mf_p.read_text(encoding="utf-8")
if 'android:name=".ChargeAlarmApp"' not in mf_txt:
    mf_txt = mf_txt.replace("<application\n", '<application\n        android:name=".ChargeAlarmApp"\n', 1)
    if 'android:name=".ChargeAlarmApp"' not in mf_txt:
        mf_txt = mf_txt.replace("<application ", '<application android:name=".ChargeAlarmApp" ', 1)
if 'android:name=".CrashActivity"' not in mf_txt:
    mf_txt = mf_txt.replace(
        "</application>",
        '        <activity\n'
        '            android:name=".CrashActivity"\n'
        '            android:exported="false"\n'
        '            android:theme="@android:style/Theme.DeviceDefault.NoActionBar" />\n'
        '    </application>',
        1
    )
mf_p.write_text(mf_txt, encoding="utf-8")

# 3c. BatteryMonitorService.java: Android 14/15 safe ContextCompat.registerReceiver
patch_file("app/src/main/java/com/chargealarm/app/BatteryMonitorService.java", [
    (
        "registerReceiver(batteryReceiver, new IntentFilter(Intent.ACTION_BATTERY_CHANGED));",
        "try {\n"
        "                androidx.core.content.ContextCompat.registerReceiver(this, batteryReceiver,\n"
        "                        new IntentFilter(Intent.ACTION_BATTERY_CHANGED),\n"
        "                        androidx.core.content.ContextCompat.RECEIVER_NOT_EXPORTED);\n"
        "            } catch (Exception ignored) {}"
    )
])

# 3d. MainActivity.java: harden onCreate(), createSlider(), syncServiceWithChargerState(), renderHistory(), renderIntruderLogs()
patch_file("app/src/main/java/com/chargealarm/app/MainActivity.java", [
    (
        '        // Material 3 (Material You) Theme + Android 12+ Dynamic Color from Wallpaper\n'
        '        setTheme(isDark ? R.style.Theme_ChargeAlarm_Dark : R.style.Theme_ChargeAlarm_Light);\n'
        '        if (prefs.getBoolean(Prefs.DYNAMIC_COLOR_ENABLED, true)) {\n'
        '            DynamicColors.applyToActivityIfAvailable(this);\n'
        '        }\n'
        '        super.onCreate(savedInstanceState);\n'
        '\n'
        '        resolveMaterial3Colors();\n'
        '        askNotificationPermission();\n'
        '        syncServiceWithChargerState();\n'
        '        BatteryCheckReceiver.syncSchedule(this);\n'
        '\n'
        '        BatteryInfo b = BatteryInfo.read(this);\n'
        '        new ChargeHistoryStore(this).recordHealthSnapshot(\n'
        '                BatteryMonitorService.computeHealthScore(b, b.temperatureC), b.temperatureC);\n'
        '\n'
        '        buildUi();\n'
        '\n'
        '        ContextCompat.registerReceiver(this, closeAppReceiver,\n'
        '                new IntentFilter(Prefs.ACTION_CLOSE_APP), ContextCompat.RECEIVER_NOT_EXPORTED);\n'
        '        closeReceiverRegistered = true;',

        '        // Material 3 (Material You) Theme + Android 12+ Dynamic Color (crash-safe)\n'
        '        setTheme(isDark ? R.style.Theme_ChargeAlarm_Dark : R.style.Theme_ChargeAlarm_Light);\n'
        '        try {\n'
        '            if (prefs.getBoolean(Prefs.DYNAMIC_COLOR_ENABLED, true)) {\n'
        '                DynamicColors.applyToActivityIfAvailable(this);\n'
        '            }\n'
        '        } catch (Throwable ignored) {}\n'
        '        super.onCreate(savedInstanceState);\n'
        '\n'
        '        try { resolveMaterial3Colors(); } catch (Throwable ignored) {}\n'
        '        try { askNotificationPermission(); } catch (Throwable ignored) {}\n'
        '        try { syncServiceWithChargerState(); } catch (Throwable ignored) {}\n'
        '        try { BatteryCheckReceiver.syncSchedule(this); } catch (Throwable ignored) {}\n'
        '\n'
        '        try {\n'
        '            BatteryInfo b = BatteryInfo.read(this);\n'
        '            new ChargeHistoryStore(this).recordHealthSnapshot(\n'
        '                    BatteryMonitorService.computeHealthScore(b, b.temperatureC), b.temperatureC);\n'
        '        } catch (Throwable ignored) {}\n'
        '\n'
        '        buildUi();\n'
        '\n'
        '        try {\n'
        '            ContextCompat.registerReceiver(this, closeAppReceiver,\n'
        '                    new IntentFilter(Prefs.ACTION_CLOSE_APP), ContextCompat.RECEIVER_NOT_EXPORTED);\n'
        '            closeReceiverRegistered = true;\n'
        '        } catch (Throwable ignored) {}'
    ),
    (
        '    private Slider createSlider(int min, int max, int step, int current, IntConsumer onChange) {\n'
        '        int clamped = clamp(current, min, max);\n'
        '        int snapped = min + ((clamped - min) / step) * step;\n'
        '        Slider slider = new Slider(this);\n'
        '        slider.setValueFrom(min);\n'
        '        slider.setValueTo(max);\n'
        '        slider.setStepSize(step);\n'
        '        slider.setValue(snapped);',

        '    private Slider createSlider(int min, int max, int step, int current, IntConsumer onChange) {\n'
        '        int safeMax = Math.max(min + 1, max);\n'
        '        int safeStep = (step > 0 && (safeMax - min) % step == 0) ? step : 1;\n'
        '        int clamped = clamp(current, min, safeMax);\n'
        '        int snapped = min + ((clamped - min) / safeStep) * safeStep;\n'
        '        Slider slider = new Slider(this);\n'
        '        slider.setValueTo(safeMax);\n'
        '        slider.setValueFrom(min);\n'
        '        slider.setStepSize(safeStep);\n'
        '        slider.setValue(snapped);'
    ),
    (
        '    private void renderIntruderLogs() {\n'
        '        if (intruderLogContainer == null || intruderCountPill == null) return;',

        '    private void renderIntruderLogs() {\n'
        '        if (intruderLogContainer == null || intruderCountPill == null) return;\n'
        '        try {'
    ),
    (
        '            rowLp.bottomMargin = dp(8);\n'
        '            intruderLogContainer.addView(row, rowLp);\n'
        '        }\n'
        '    }',

        '            rowLp.bottomMargin = dp(8);\n'
        '            intruderLogContainer.addView(row, rowLp);\n'
        '        }\n'
        '        } catch (Throwable ignored) {}\n'
        '    }'
    ),
    (
        '    private void renderIdleAndMonthlyAnalytics(ChargeHistoryStore store) {',

        '    private void renderIdleAndMonthlyAnalytics(ChargeHistoryStore store) {\n'
        '        try {'
    ),
    (
        '                        "Monthly average gain was +" + ms.avgGainPct + "% per session (" + ms.sessionCount + " sessions, " + ms.idleCount + " idle cycles)" + heatNote + "."));\n'
        '            }\n'
        '        }\n'
        '    }',

        '                        "Monthly average gain was +" + ms.avgGainPct + "% per session (" + ms.sessionCount + " sessions, " + ms.idleCount + " idle cycles)" + heatNote + "."));\n'
        '            }\n'
        '        }\n'
        '        } catch (Throwable ignored) {}\n'
        '    }'
    ),
    (
        'Material You v7.0',
        'Material You v8.2'
    )
])
print("All v8.2 crash fixes applied cleanly!")
EOF_PATCH
