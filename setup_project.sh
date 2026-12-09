#!/usr/bin/env bash
set -euo pipefail

mkdir -p app/src/main/res/values
cat > app/src/main/res/values/ids.xml << 'EOF_IDS'
<?xml version="1.0" encoding="utf-8"?>
<resources>
    <item name="nav_settings" type="id" />
</resources>
EOF_IDS

cat > app/src/main/res/menu/bottom_nav_menu.xml << 'EOF_MENU'
<?xml version="1.0" encoding="utf-8"?>
<menu xmlns:android="http://schemas.android.com/apk/res/android">
    <item
        android:id="@+id/nav_monitor"
        android:icon="@drawable/ic_tab_monitor"
        android:title="Monitor" />
    <item
        android:id="@+id/nav_alarms"
        android:icon="@drawable/ic_tab_alarms"
        android:title="Alarms" />
    <item
        android:id="@+id/nav_safety"
        android:icon="@drawable/ic_tab_safety"
        android:title="Safety" />
    <item
        android:id="@+id/nav_history"
        android:icon="@drawable/ic_tab_history"
        android:title="History" />
</menu>
EOF_MENU

cat > app/src/main/java/com/chargealarm/app/LockScreenChartRenderer.java << 'EOF_CHART'
package com.chargealarm.app;

import android.content.Context;
import android.graphics.Bitmap;
import android.graphics.Canvas;
import android.graphics.Color;
import android.graphics.LinearGradient;
import android.graphics.Paint;
import android.graphics.Path;
import android.graphics.RectF;
import android.graphics.Shader;

import java.util.ArrayList;
import java.util.List;

public final class LockScreenChartRenderer {

    private static final int MAX_POINTS = 24;
    private static final List<Float> tempHistory = new ArrayList<>();
    private static final List<Integer> etaHistory = new ArrayList<>();

    private LockScreenChartRenderer() {}

    public static synchronized void recordPoint(float tempC, int etaMinutes) {
        if (tempHistory.size() >= MAX_POINTS) tempHistory.remove(0);
        if (etaHistory.size() >= MAX_POINTS) etaHistory.remove(0);
        tempHistory.add(Math.max(15f, Math.min(60f, tempC)));
        etaHistory.add(Math.max(0, Math.min(360, etaMinutes)));
    }

    public static synchronized void clear() {
        tempHistory.clear();
        etaHistory.clear();
    }

    public static synchronized Bitmap render(Context ctx, int percent, float tempC, int etaTargetMin, int etaFullMin) {
        try {
            int w = DeviceCompat.lockScreenChartWidth(ctx);
            int h = DeviceCompat.lockScreenChartHeight(ctx);
            Bitmap bmp = Bitmap.createBitmap(w, h, DeviceCompat.preferredBitmapConfig(ctx));
            Canvas canvas = new Canvas(bmp);

            Paint bgPaint = new Paint(Paint.ANTI_ALIAS_FLAG);
            bgPaint.setShader(new LinearGradient(0, 0, w, h, 0xFF0B1220, 0xFF111B2E, Shader.TileMode.CLAMP));
            canvas.drawRoundRect(new RectF(0, 0, w, h), 18f, 18f, bgPaint);

            boolean hi = Prefs.isHindi(ctx);
            float scale = w / 720f;

            Paint titlePaint = new Paint(Paint.ANTI_ALIAS_FLAG);
            titlePaint.setColor(Color.WHITE);
            titlePaint.setTextSize(22f * scale);
            titlePaint.setFakeBoldText(true);
            String title = "⚡ " + percent + "%  •  🌡️ " + String.format(java.util.Locale.US, "%.1f°C", tempC);
            canvas.drawText(title, 20f * scale, 34f * scale, titlePaint);

            Paint etaPaint = new Paint(Paint.ANTI_ALIAS_FLAG);
            etaPaint.setColor(0xFF7DD3FC);
            etaPaint.setTextSize(19f * scale);
            etaPaint.setFakeBoldText(true);
            String etaStr = etaFullMin > 0
                    ? (hi ? ("फुल: ~" + etaFullMin + " मि.") : ("Full: ~" + etaFullMin + "m"))
                    : (hi ? "लगभग फुल" : "Almost Full");
            float etaW = etaPaint.measureText(etaStr);
            canvas.drawText(etaStr, w - etaW - 20f * scale, 34f * scale, etaPaint);

            float left = 22f * scale;
            float top = 54f * scale;
            float right = w - 22f * scale;
            float bottom = h - 34f * scale;
            float gw = right - left;
            float gh = bottom - top;

            Paint gridPaint = new Paint(Paint.ANTI_ALIAS_FLAG);
            gridPaint.setColor(0x26FFFFFF);
            gridPaint.setStrokeWidth(1.2f * scale);
            for (int g = 0; g <= 3; g++) {
                float y = top + (gh * g / 3f);
                canvas.drawLine(left, y, right, y, gridPaint);
            }

            int n = Math.max(2, tempHistory.size());
            float stepX = gw / Math.max(1, n - 1);

            Path tempPath = new Path();
            for (int i = 0; i < n; i++) {
                float tVal = i < tempHistory.size() ? tempHistory.get(i) : tempC;
                float normT = Math.max(0f, Math.min(1f, (tVal - 20f) / 30f));
                float x = left + i * stepX;
                float y = bottom - (normT * gh);
                if (i == 0) tempPath.moveTo(x, y);
                else tempPath.lineTo(x, y);
            }
            Paint tempLine = new Paint(Paint.ANTI_ALIAS_FLAG);
            tempLine.setStyle(Paint.Style.STROKE);
            tempLine.setStrokeWidth(4f * scale);
            tempLine.setStrokeCap(Paint.Cap.ROUND);
            tempLine.setColor(tempC >= 41f ? 0xFFF87171 : 0xFFFBBF24);
            canvas.drawPath(tempPath, tempLine);

            int maxEta = Math.max(30, etaFullMin);
            for (int e : etaHistory) if (e > maxEta) maxEta = e;
            Path etaPath = new Path();
            Path etaFill = new Path();
            for (int i = 0; i < n; i++) {
                int eVal = i < etaHistory.size() ? etaHistory.get(i) : etaFullMin;
                float normE = Math.max(0f, Math.min(1f, eVal / (float) maxEta));
                float x = left + i * stepX;
                float y = bottom - (normE * gh);
                if (i == 0) {
                    etaPath.moveTo(x, y);
                    etaFill.moveTo(x, bottom);
                    etaFill.lineTo(x, y);
                } else {
                    etaPath.lineTo(x, y);
                    etaFill.lineTo(x, y);
                }
            }
            etaFill.lineTo(right, bottom);
            etaFill.close();

            Paint fillPaint = new Paint(Paint.ANTI_ALIAS_FLAG);
            fillPaint.setStyle(Paint.Style.FILL);
            fillPaint.setShader(new LinearGradient(0, top, 0, bottom, 0x4438BDF8, 0x0538BDF8, Shader.TileMode.CLAMP));
            canvas.drawPath(etaFill, fillPaint);

            Paint etaLine = new Paint(Paint.ANTI_ALIAS_FLAG);
            etaLine.setStyle(Paint.Style.STROKE);
            etaLine.setStrokeWidth(4f * scale);
            etaLine.setStrokeCap(Paint.Cap.ROUND);
            etaLine.setColor(0xFF38BDF8);
            canvas.drawPath(etaPath, etaLine);

            Paint legPaint = new Paint(Paint.ANTI_ALIAS_FLAG);
            legPaint.setTextSize(15f * scale);
            legPaint.setColor(0xFFFBBF24);
            canvas.drawText(hi ? "● तापमान (°C)" : "● Temp (°C)", left, h - 10f * scale, legPaint);

            legPaint.setColor(0xFF38BDF8);
            canvas.drawText(hi ? "● शेष समय (ETA)" : "● Time Left (ETA)", left + 160f * scale, h - 10f * scale, legPaint);

            legPaint.setColor(0xFF94A3B8);
            String tTarget = etaTargetMin > 0
                    ? (hi ? ("टारगेट: ~" + etaTargetMin + " मि.") : ("Target: ~" + etaTargetMin + "m"))
                    : (hi ? "टारगेट पूर्ण" : "Target Done");
            float tw = legPaint.measureText(tTarget);
            canvas.drawText(tTarget, right - tw, h - 10f * scale, legPaint);

            return bmp;
        } catch (Throwable t) {
            return null;
        }
    }
}
EOF_CHART

cat > app/src/main/java/com/chargealarm/app/DeviceCompat.java << 'EOF_DEV'
package com.chargealarm.app;

import android.app.ActivityManager;
import android.content.Context;
import android.graphics.Bitmap;
import android.hardware.SensorManager;
import android.os.Build;

public final class DeviceCompat {

    private static Boolean cachedLowSpec = null;

    private DeviceCompat() {}

    public static boolean isLowSpecDevice(Context ctx) {
        if (cachedLowSpec != null) return cachedLowSpec;
        boolean low = false;
        try {
            ActivityManager am = (ActivityManager) ctx.getApplicationContext()
                    .getSystemService(Context.ACTIVITY_SERVICE);
            if (am != null) {
                if (am.isLowRamDevice()) low = true;
                ActivityManager.MemoryInfo mi = new ActivityManager.MemoryInfo();
                am.getMemoryInfo(mi);
                if (mi.totalMem > 0 && mi.totalMem <= 3221225472L) {
                    low = true;
                }
            }
            if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) {
                low = true;
            }
        } catch (Exception ignored) {}
        cachedLowSpec = low;
        return low;
    }

    public static boolean isSafeForTransitions(Context ctx) {
        return !isLowSpecDevice(ctx) && Build.VERSION.SDK_INT >= Build.VERSION_CODES.O;
    }

    public static int tabAnimDurationMs(Context ctx) {
        return isLowSpecDevice(ctx) ? 0 : 160;
    }

    public static long statsRefreshIntervalMs(Context ctx) {
        return isLowSpecDevice(ctx) ? 3500L : 2000L;
    }

    public static int maxSelfieBitmapDim(Context ctx, int normalDim) {
        return isLowSpecDevice(ctx) ? Math.min(normalDim, 400) : normalDim;
    }

    public static int lockScreenChartWidth(Context ctx) {
        return isLowSpecDevice(ctx) ? 480 : 720;
    }

    public static int lockScreenChartHeight(Context ctx) {
        return isLowSpecDevice(ctx) ? 168 : 230;
    }

    public static Bitmap.Config preferredBitmapConfig(Context ctx) {
        return isLowSpecDevice(ctx) ? Bitmap.Config.RGB_565 : Bitmap.Config.ARGB_8888;
    }

    public static int sensorSamplingDelay(Context ctx) {
        return isLowSpecDevice(ctx) ? SensorManager.SENSOR_DELAY_NORMAL : SensorManager.SENSOR_DELAY_UI;
    }
}
EOF_DEV

python3 - << 'EOF_V14'
import pathlib, re

def patch_file(path_str, replacements):
    p = pathlib.Path(path_str)
    txt = p.read_text(encoding="utf-8")
    for idx, (old, new) in enumerate(replacements):
        if old not in txt:
            raise RuntimeError(f"Patch failed on {path_str} step {idx}: anchor not found:\n{old[:200]}")
        txt = txt.replace(old, new, 1)
    p.write_text(txt, encoding="utf-8")

def ensure_import(path_str, imp_line):
    p = pathlib.Path(path_str)
    txt = p.read_text(encoding="utf-8")
    if imp_line not in txt:
        anchor = "import android.content.Context;"
        if anchor not in txt:
            anchor = "import android.os.Bundle;"
        txt = txt.replace(anchor, anchor + "\n" + imp_line, 1)
        p.write_text(txt, encoding="utf-8")

patch_file("app/build.gradle", [
    ("versionCode 18", "versionCode 19"),
    ("versionName '13.0'", "versionName '14.0'")
])

ensure_import("app/src/main/java/com/chargealarm/app/Prefs.java", "import android.app.NotificationManager;")
ensure_import("app/src/main/java/com/chargealarm/app/Prefs.java", "import android.os.Build;")

patch_file("app/src/main/java/com/chargealarm/app/Prefs.java", [
    (
        'public static final String VOICE_VOLUME = "voice_volume";',
        'public static final String VOICE_VOLUME = "voice_volume";\n'
        '    public static final String QUIET_AUTO_SYNC_DND = "quiet_auto_sync_dnd";\n'
        '    public static final String LOCKSCREEN_WIDGET_ENABLED = "lockscreen_widget_enabled";'
    ),
    (
        'if (!p.contains(VOICE_VOLUME)) e.putInt(VOICE_VOLUME, 100);',
        'if (!p.contains(VOICE_VOLUME)) e.putInt(VOICE_VOLUME, 100);\n'
        '        if (!p.contains(QUIET_AUTO_SYNC_DND)) e.putBoolean(QUIET_AUTO_SYNC_DND, true);\n'
        '        if (!p.contains(LOCKSCREEN_WIDGET_ENABLED)) e.putBoolean(LOCKSCREEN_WIDGET_ENABLED, true);'
    ),
    (
        '    public static boolean isQuietNow(Context c) {\n'
        '        SharedPreferences p = get(c);\n'
        '        if (!p.getBoolean(QUIET_HOURS_ENABLED, false)) return false;\n'
        '        return isHourInRange(p.getInt(QUIET_START_HOUR, 23), p.getInt(QUIET_END_HOUR, 7));\n'
        '    }',
        '    public static boolean isSystemDndOrSleepActive(Context c) {\n'
        '        try {\n'
        '            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {\n'
        '                NotificationManager nm = (NotificationManager) c.getApplicationContext()\n'
        '                        .getSystemService(Context.NOTIFICATION_SERVICE);\n'
        '                if (nm != null) {\n'
        '                    int filter = nm.getCurrentInterruptionFilter();\n'
        '                    if (filter == NotificationManager.INTERRUPTION_FILTER_PRIORITY\n'
        '                            || filter == NotificationManager.INTERRUPTION_FILTER_NONE\n'
        '                            || filter == NotificationManager.INTERRUPTION_FILTER_ALARMS) {\n'
        '                        return true;\n'
        '                    }\n'
        '                }\n'
        '            }\n'
        '        } catch (Throwable ignored) {}\n'
        '        return false;\n'
        '    }\n\n'
        '    public static boolean isQuietNow(Context c) {\n'
        '        SharedPreferences p = get(c);\n'
        '        if (p.getBoolean(QUIET_AUTO_SYNC_DND, true) && isSystemDndOrSleepActive(c)) {\n'
        '            return true;\n'
        '        }\n'
        '        if (!p.getBoolean(QUIET_HOURS_ENABLED, false)) return false;\n'
        '        return isHourInRange(p.getInt(QUIET_START_HOUR, 23), p.getInt(QUIET_END_HOUR, 7));\n'
        '    }'
    )
])

bms_p = pathlib.Path("app/src/main/java/com/chargealarm/app/BatteryMonitorService.java")
ensure_import("app/src/main/java/com/chargealarm/app/BatteryMonitorService.java", "import android.graphics.Bitmap;")
bms_txt = bms_p.read_text(encoding="utf-8")

bms_txt = bms_txt.replace(
    "        stopServiceAlarmPlayback();\n        releaseMotionWakeLock();",
    "        stopServiceAlarmPlayback();\n        releaseMotionWakeLock();\n        LockScreenChartRenderer.clear();"
)

bms_txt = bms_txt.replace("SensorManager.SENSOR_DELAY_UI", "DeviceCompat.sensorSamplingDelay(this)")

m_notif = re.search(r'(NotificationCompat\.Builder\s+(\w+)\s*=\s*new\s+NotificationCompat\.Builder\([^;]+;)', bms_txt)
if m_notif:
    bvar = m_notif.group(2)
    ret_b = f"return {bvar}.build();"
    r_idx = bms_txt.find(ret_b, m_notif.end())
    if r_idx != -1:
        widget_hook = (
            f"        {bvar}.setVisibility(NotificationCompat.VISIBILITY_PUBLIC);\n"
            f"        try {{\n"
            f"            BatteryInfo _bi = BatteryInfo.read(this);\n"
            f"            if (_bi.charging && prefs != null && prefs.getBoolean(Prefs.LOCKSCREEN_WIDGET_ENABLED, true)) {{\n"
            f"                int _tgt = Prefs.effectiveTargetPercent(this);\n"
            f"                float _tempVal = (float) _bi.temperatureC;\n"
            f"                double _minPerPct = (_bi.currentNowMa >= 200) ? Math.max(0.4, Math.min(3.5, 2400.0 / _bi.currentNowMa)) : 1.2;\n"
            f"                int _etaT = Math.max(0, (int) Math.round(Math.max(0, _tgt - _bi.percent) * _minPerPct));\n"
            f"                int _etaF = Math.max(0, (int) Math.round(Math.max(0, 100 - _bi.percent) * _minPerPct));\n"
            f"                LockScreenChartRenderer.recordPoint(_tempVal, _etaF);\n"
            f"                Bitmap _chart = LockScreenChartRenderer.render(this, _bi.percent, _tempVal, _etaT, _etaF);\n"
            f"                if (_chart != null) {{\n"
            f"                    {bvar}.setStyle(new NotificationCompat.BigPictureStyle()\n"
            f"                            .bigPicture(_chart)\n"
            f"                            .setBigContentTitle(Prefs.isHindi(this)\n"
            f"                                    ? (\"⚡ स्मार्ट चार्जिंग विजेट • \" + _bi.percent + \"%\")\n"
            f"                                    : (\"⚡ Smart Charging Widget • \" + _bi.percent + \"%\"))\n"
            f"                            .setSummaryText(Prefs.isHindi(this)\n"
            f"                                    ? (\"तापमान व शेष समय ग्राफ (केवल चार्जिंग पर सक्रिय)\")\n"
            f"                                    : (\"Live Temperature & ETA Graph (Active while charging)\")));\n"
            f"                }}\n"
            f"            }}\n"
            f"        }} catch (Throwable ignored) {{}}\n"
            f"        "
        )
        bms_txt = bms_txt[:r_idx] + widget_hook + bms_txt[r_idx:]

bms_p.write_text(bms_txt, encoding="utf-8")

ma_p = pathlib.Path("app/src/main/java/com/chargealarm/app/MainActivity.java")
ma_txt = ma_p.read_text(encoding="utf-8")

ma_txt = ma_txt.replace("Material You v13.0", "Material You v14.0")

patch_file("app/src/main/java/com/chargealarm/app/MainActivity.java", [
    (
        "private ImageView profileAvatarView, monitorAvatarView;",
        "private ImageView profileAvatarView, monitorAvatarView, topProfileAvatar;\n"
        "    private MaterialButton settingsTopBtn;\n"
        "    private BottomNavigationView bottomNavView;"
    )
])
ma_txt = ma_p.read_text(encoding="utf-8")

old_topbar_right = """        statusPill = new TextView(this);
        statusPill.setTextSize(11);
        statusPill.setTypeface(Typeface.DEFAULT_BOLD);
        statusPill.setPadding(dp(11), dp(5), dp(11), dp(5));
        topBar.addView(statusPill);

        MaterialButton testTopBtn = new MaterialButton(this);"""

new_topbar_right = """        statusPill = new TextView(this);
        statusPill.setTextSize(10f);
        statusPill.setTypeface(Typeface.DEFAULT_BOLD);
        statusPill.setGravity(Gravity.CENTER);
        statusPill.setPadding(dp(6), dp(3), dp(6), dp(3));
        LinearLayout.LayoutParams spLp = new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.WRAP_CONTENT, LinearLayout.LayoutParams.WRAP_CONTENT);
        spLp.rightMargin = dp(6);
        topBar.addView(statusPill, spLp);

        topProfileAvatar = createCircularAvatarView(dp(32));
        topProfileAvatar.setOnClickListener(v -> openSettingsTab());
        LinearLayout.LayoutParams tpaLp = new LinearLayout.LayoutParams(dp(32), dp(32));
        tpaLp.rightMargin = dp(6);
        topBar.addView(topProfileAvatar, tpaLp);

        MaterialButton testTopBtn = new MaterialButton(this);"""

assert old_topbar_right in ma_txt, "old_topbar_right anchor not found"
ma_txt = ma_txt.replace(old_topbar_right, new_topbar_right, 1)

old_add_test = "        topBar.addView(testTopBtn, tlp);\n        shell.addView(topBar);"
new_add_test = """        topBar.addView(testTopBtn, tlp);

        settingsTopBtn = new MaterialButton(this);
        settingsTopBtn.setText("⚙");
        settingsTopBtn.setTextSize(15f);
        settingsTopBtn.setBackgroundTintList(ColorStateList.valueOf(bgTile));
        settingsTopBtn.setTextColor(textPrimary);
        settingsTopBtn.setCornerRadius(dp(20));
        settingsTopBtn.setMinWidth(0);
        settingsTopBtn.setMinimumWidth(0);
        settingsTopBtn.setPadding(dp(10), dp(2), dp(10), dp(2));
        settingsTopBtn.setContentDescription(tr("सेटिंग्स", "Settings"));
        LinearLayout.LayoutParams slp = new LinearLayout.LayoutParams(dp(38), dp(36));
        slp.leftMargin = dp(6);
        settingsTopBtn.setOnClickListener(v -> openSettingsTab());
        topBar.addView(settingsTopBtn, slp);
        shell.addView(topBar);"""
assert old_add_test in ma_txt, "old_add_test anchor not found"
ma_txt = ma_txt.replace(old_add_test, new_add_test, 1)

ma_txt = ma_txt.replace(
    "        BottomNavigationView nav = new BottomNavigationView(this);",
    "        BottomNavigationView nav = new BottomNavigationView(this);\n        bottomNavView = nav;",
    1
)
ma_txt = re.sub(
    r'        nav\.getMenu\(\)\.findItem\(R\.id\.nav_settings\)\.setTitle\([^\n]+\);\n',
    '',
    ma_txt,
    count=1
)

ma_txt = ma_txt.replace(
    "            tabSettings.setVisibility(next == tabSettings ? View.VISIBLE : View.GONE);",
    "            tabSettings.setVisibility(next == tabSettings ? View.VISIBLE : View.GONE);\n"
    "            updateSettingsTopBtnStyle(false);",
    1
)

ma_txt = ma_txt.replace(
    "        nav.setSelectedItemId(currentTabId);",
    "        if (currentTabId == R.id.nav_settings) {\n"
    "            openSettingsTab();\n"
    "        } else {\n"
    "            nav.setSelectedItemId(currentTabId);\n"
    "        }",
    1
)

old_pill_block = re.search(
    r'        statusPill\.setText\(devModePill\s*\n\s*\? \([^\n]+\)\s*\n\s*: \([^\n]+\)\);',
    ma_txt
)
assert old_pill_block is not None, "statusPill.setText block not found"
new_pill_block = """        if (devModePill) {
            statusPill.setText(active ? "⚡" : "0R");
            statusPill.setTextColor(active ? ACCENT_GREEN : textSub);
        } else {
            statusPill.setText(active ? "⚡" : "●");
            statusPill.setTextColor(active ? ACCENT_GREEN : textSub);
        }"""
ma_txt = ma_txt[:old_pill_block.start()] + new_pill_block + ma_txt[old_pill_block.end():]

old_sb_block = """        // Live Fast Charging Detection Banner (Visible when charging)
        speedBanner = new TextView(this);
        speedBanner.setTextSize(12);
        speedBanner.setTypeface(Typeface.DEFAULT_BOLD);
        speedBanner.setGravity(Gravity.CENTER);
        speedBanner.setPadding(dp(12), dp(8), dp(12), dp(8));
        LinearLayout.LayoutParams sblp = new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT);
        sblp.bottomMargin = dp(8);
        speedBanner.setLayoutParams(sblp);
        speedBanner.setVisibility(View.GONE);
        col.addView(speedBanner);"""

new_sb_block = """        // Compact Fast Charging Side Indicator (positioned inside gaugeWrap corner)
        speedBanner = new TextView(this);
        speedBanner.setTextSize(10f);
        speedBanner.setTypeface(Typeface.DEFAULT_BOLD);
        speedBanner.setGravity(Gravity.CENTER);
        speedBanner.setPadding(dp(8), dp(3), dp(8), dp(3));
        speedBanner.setVisibility(View.GONE);"""

assert old_sb_block in ma_txt, "old_sb_block not found"
ma_txt = ma_txt.replace(old_sb_block, new_sb_block, 1)

ma_txt = ma_txt.replace(
    "        gaugeWrap.addView(gaugeView,",
    "        FrameLayout.LayoutParams sbCorner = new FrameLayout.LayoutParams(\n"
    "                FrameLayout.LayoutParams.WRAP_CONTENT, FrameLayout.LayoutParams.WRAP_CONTENT, Gravity.TOP | Gravity.END);\n"
    "        sbCorner.topMargin = dp(4);\n"
    "        sbCorner.rightMargin = dp(4);\n"
    "        gaugeWrap.addView(speedBanner, sbCorner);\n"
    "        speedBanner.setZ(dp(4));\n"
    "        gaugeWrap.addView(gaugeView,",
    1
)

ma_txt = ma_txt.replace(
    "        col.addView(monitorProfileBar);",
    "        monitorProfileBar.setVisibility(View.GONE);\n        col.addView(monitorProfileBar);",
    1
)

ma_txt = ma_txt.replace(
    "            if (monitorProfileBar != null && monitorAvatarView != null && monitorGreetingBanner != null) {",
    "            if (topProfileAvatar != null) {\n"
    "                if (bmp != null) {\n"
    "                    topProfileAvatar.clearColorFilter();\n"
    "                    topProfileAvatar.setImageBitmap(bmp);\n"
    "                    topProfileAvatar.setPadding(0, 0, 0, 0);\n"
    "                } else {\n"
    "                    topProfileAvatar.setImageResource(android.R.drawable.ic_menu_myplaces);\n"
    "                    topProfileAvatar.setColorFilter(onPrimaryContainer);\n"
    "                    topProfileAvatar.setPadding(dp(6), dp(6), dp(6), dp(6));\n"
    "                }\n"
    "            }\n"
    "            if (false && monitorProfileBar != null && monitorAvatarView != null && monitorGreetingBanner != null) {",
    1
)

m_quiet_sw = re.search(
    r'(addSwitchRow\(\s*(\w+)\s*,[^;]*?Prefs\.QUIET_HOURS_ENABLED[^;]*?\);)',
    ma_txt,
    re.S
)
assert m_quiet_sw is not None, "QUIET_HOURS_ENABLED switch not found"
q_card = m_quiet_sw.group(2)
quiet_and_widget_switches = (
    m_quiet_sw.group(1)
    + f'\n        addSwitchRow({q_card},\n'
    + '                tr("🌙 फोन DND व स्लीप मोड ऑटो-सिंक", "🌙 Auto-Sync with Phone DND & Sleep Mode"),\n'
    + '                tr("फोन का DND या स्लीप मोड चालू होते ही रात वाला साइलेंट मोड अपने-आप सिंक होगा",\n'
    + '                   "Automatically syncs Quiet Hours whenever phone DND or Sleep Mode is active"),\n'
    + '                Prefs.QUIET_AUTO_SYNC_DND, this::refreshStats);\n'
    + f'        addSwitchRow({q_card},\n'
    + '                tr("📊 लॉक स्क्रीन स्मार्ट चार्जिंग विजेट", "📊 Lock Screen Smart Charging Widget"),\n'
    + '                tr("केवल चार्जिंग के दौरान लॉक स्क्रीन पर तापमान और समय का लाइव ग्राफ (अनप्लग पर 0 RAM)",\n'
    + '                   "Shows live Temperature & ETA graph on Lock Screen while charging only (0 RAM unplugged)"),\n'
    + '                Prefs.LOCKSCREEN_WIDGET_ENABLED, null);'
)
ma_txt = ma_txt[:m_quiet_sw.start()] + quiet_and_widget_switches + ma_txt[m_quiet_sw.end():]

ma_txt = ma_txt.replace(
    "if (!DeviceCompat.isLowSpecDevice(this)) {",
    "if (DeviceCompat.isSafeForTransitions(this)) {"
)

ma_txt = ma_txt.replace(
    "    private Bundle makeVoiceVolumeBundle() {",
    "    private void openSettingsTab() {\n"
    "        currentTabId = R.id.nav_settings;\n"
    "        if (tabMonitor != null) tabMonitor.setVisibility(View.GONE);\n"
    "        if (tabAlarms != null) tabAlarms.setVisibility(View.GONE);\n"
    "        if (tabSafety != null) tabSafety.setVisibility(View.GONE);\n"
    "        if (tabHistory != null) tabHistory.setVisibility(View.GONE);\n"
    "        if (tabSettings != null) {\n"
    "            tabSettings.setVisibility(View.VISIBLE);\n"
    "            int animMs = DeviceCompat.tabAnimDurationMs(this);\n"
    "            if (animMs > 0) {\n"
    "                tabSettings.setAlpha(0f);\n"
    "                tabSettings.animate().alpha(1f).setDuration(animMs).start();\n"
    "            } else {\n"
    "                tabSettings.setAlpha(1f);\n"
    "            }\n"
    "        }\n"
    "        updateSettingsTopBtnStyle(true);\n"
    "        VoiceGuideManager.speakTabGuide(this, R.id.nav_settings);\n"
    "    }\n\n"
    "    private void updateSettingsTopBtnStyle(boolean active) {\n"
    "        if (settingsTopBtn == null) return;\n"
    "        settingsTopBtn.setBackgroundTintList(ColorStateList.valueOf(active ? primaryContainer : bgTile));\n"
    "        settingsTopBtn.setTextColor(active ? onPrimaryContainer : textPrimary);\n"
    "    }\n\n"
    "    private Bundle makeVoiceVolumeBundle() {",
    1
)

ma_p.write_text(ma_txt, encoding="utf-8")
print("All v14.0 Master Update patches applied cleanly!")
EOF_V14
