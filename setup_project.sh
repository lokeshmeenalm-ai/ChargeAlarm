#!/usr/bin/env bash
set -euo pipefail

cat > app/src/main/java/com/chargealarm/app/BatteryGaugeView.java << 'EOF_GAUGE'
package com.chargealarm.app;

import android.animation.ValueAnimator;
import android.content.Context;
import android.graphics.Canvas;
import android.graphics.Paint;
import android.graphics.RectF;
import android.graphics.SweepGradient;
import android.graphics.Typeface;
import android.view.View;
import android.view.animation.DecelerateInterpolator;

public class BatteryGaugeView extends View {

    private float animatedPercent = 0f;
    private int targetPercent = 80;
    private boolean charging = false;
    private boolean darkTheme = true;
    private int primaryAccent = 0xFF0EA5E9;
    private String subtitle = "";

    private final Paint trackPaint = new Paint(Paint.ANTI_ALIAS_FLAG);
    private final Paint glowPaint = new Paint(Paint.ANTI_ALIAS_FLAG);
    private final Paint progressPaint = new Paint(Paint.ANTI_ALIAS_FLAG);
    private final Paint markerPaint = new Paint(Paint.ANTI_ALIAS_FLAG);
    private final Paint percentPaint = new Paint(Paint.ANTI_ALIAS_FLAG);
    private final Paint statusPaint = new Paint(Paint.ANTI_ALIAS_FLAG);
    private final Paint subPaint = new Paint(Paint.ANTI_ALIAS_FLAG);
    private final RectF arcRect = new RectF();
    private ValueAnimator animator;

    public BatteryGaugeView(Context context) {
        super(context);
        trackPaint.setStyle(Paint.Style.STROKE);
        trackPaint.setStrokeCap(Paint.Cap.ROUND);

        glowPaint.setStyle(Paint.Style.STROKE);
        glowPaint.setStrokeCap(Paint.Cap.ROUND);

        progressPaint.setStyle(Paint.Style.STROKE);
        progressPaint.setStrokeCap(Paint.Cap.ROUND);

        markerPaint.setStyle(Paint.Style.FILL);

        percentPaint.setTextAlign(Paint.Align.CENTER);
        percentPaint.setTypeface(Typeface.create(Typeface.SANS_SERIF, Typeface.BOLD));

        statusPaint.setTextAlign(Paint.Align.CENTER);
        statusPaint.setTypeface(Typeface.create(Typeface.SANS_SERIF, Typeface.BOLD));

        subPaint.setTextAlign(Paint.Align.CENTER);

        setThemeColors(true, 0xFF0EA5E9, 0xFFF8FAFC, 0xFF94A3B8, 0xFF1E293B);
    }

    public void setThemeColors(boolean dark, int primary, int onSurface, int onSurfaceVariant, int trackColor) {
        this.darkTheme = dark;
        this.primaryAccent = primary;
        trackPaint.setColor(trackColor);
        markerPaint.setColor(onSurface);
        percentPaint.setColor(onSurface);
        subPaint.setColor(onSurfaceVariant);
        invalidate();
    }

    public void update(int percent, int target, boolean isCharging, String subText) {
        this.targetPercent = target;
        this.charging = isCharging;
        this.subtitle = subText != null ? subText : "";

        if (animator != null) animator.cancel();
        animator = ValueAnimator.ofFloat(animatedPercent, percent);
        animator.setDuration(420);
        animator.setInterpolator(new DecelerateInterpolator());
        animator.addUpdateListener(a -> {
            animatedPercent = (float) a.getAnimatedValue();
            invalidate();
        });
        animator.start();
    }

    @Override
    protected void onMeasure(int widthMeasureSpec, int heightMeasureSpec) {
        float d = getResources().getDisplayMetrics().density;
        int pref = (int) (176 * d);
        int w = resolveSize(pref, widthMeasureSpec);
        int h = resolveSize(pref, heightMeasureSpec);
        int min = Math.min(w, h);
        setMeasuredDimension(min, min);
    }

    @Override
    protected void onDraw(Canvas canvas) {
        super.onDraw(canvas);
        int size = Math.min(getWidth(), getHeight());
        if (size <= 0) return;

        float s = size / 192f;
        float pad = 16f * s;
        float cx = getWidth() / 2f;
        float cy = getHeight() / 2f;

        trackPaint.setStrokeWidth(13f * s);
        glowPaint.setStrokeWidth(20f * s);
        progressPaint.setStrokeWidth(13f * s);

        statusPaint.setTextSize(11.5f * s);
        percentPaint.setTextSize(38f * s);
        subPaint.setTextSize(10.5f * s);

        arcRect.set(pad, pad, getWidth() - pad, getHeight() - pad);

        int accent = accentColor((int) animatedPercent);
        glowPaint.setColor((accent & 0x00FFFFFF) | (darkTheme ? 0x28000000 : 0x1E000000));
        statusPaint.setColor(accent);

        float startAngle = 135f;
        float maxSweep = 270f;
        float sweep = maxSweep * (Math.max(0f, Math.min(100f, animatedPercent)) / 100f);

        canvas.drawArc(arcRect, startAngle, maxSweep, false, trackPaint);

        if (sweep > 0.5f) {
            progressPaint.setShader(new SweepGradient(cx, cy,
                    new int[]{primaryAccent, accent, 0xFF10B981, primaryAccent}, null));
            canvas.drawArc(arcRect, startAngle, sweep, false, glowPaint);
            canvas.drawArc(arcRect, startAngle, sweep, false, progressPaint);
        }

        float targetAngleDeg = startAngle + maxSweep * (targetPercent / 100f);
        double rad = Math.toRadians(targetAngleDeg);
        float radius = (getWidth() - 2f * pad) / 2f;
        float mx = cx + (float) (radius * Math.cos(rad));
        float my = cy + (float) (radius * Math.sin(rad));
        canvas.drawCircle(mx, my, 4.5f * s, markerPaint);

        canvas.drawText(charging ? "⚡ CHARGING" : "• ON BATTERY", cx, cy - 28f * s, statusPaint);
        canvas.drawText(Math.round(animatedPercent) + "%", cx, cy + 12f * s, percentPaint);

        String sub = subtitle;
        if (sub.length() > 20) sub = sub.substring(0, 19) + "…";
        canvas.drawText(sub, cx, cy + 34f * s, subPaint);
    }

    private int accentColor(int pct) {
        if (pct <= 20) return 0xFFEF4444;
        if (pct < 50) return 0xFFF59E0B;
        if (pct >= 80) return 0xFF10B981;
        return primaryAccent;
    }
}
EOF_GAUGE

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

    public static synchronized Bitmap render(
            Context ctx, int percent, float tempC, int etaTargetMin, int etaFullMin,
            boolean alarmActive, int targetPct, boolean motionActive, boolean antiTheftActive, boolean lockOnlyActive) {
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
            float left = 20f * scale;
            float right = w - 20f * scale;

            Paint titlePaint = new Paint(Paint.ANTI_ALIAS_FLAG);
            titlePaint.setColor(Color.WHITE);
            titlePaint.setTextSize(22f * scale);
            titlePaint.setFakeBoldText(true);
            String title = "⚡ " + percent + "%  •  🌡️ " + String.format(java.util.Locale.US, "%.1f°C", tempC);
            canvas.drawText(title, left, 30f * scale, titlePaint);

            Paint etaPaint = new Paint(Paint.ANTI_ALIAS_FLAG);
            etaPaint.setColor(0xFF7DD3FC);
            etaPaint.setTextSize(19f * scale);
            etaPaint.setFakeBoldText(true);
            String etaStr = etaFullMin > 0
                    ? (hi ? ("फुल ETA: ~" + etaFullMin + " मि.") : ("Full ETA: ~" + etaFullMin + "m"))
                    : (hi ? "100% लगभग फुल" : "Almost 100%");
            float etaW = etaPaint.measureText(etaStr);
            canvas.drawText(etaStr, right - etaW, 30f * scale, etaPaint);

            Paint chipBg = new Paint(Paint.ANTI_ALIAS_FLAG);
            Paint chipTxt = new Paint(Paint.ANTI_ALIAS_FLAG);
            chipTxt.setTextSize(13.5f * scale);
            chipTxt.setFakeBoldText(true);

            String alarmTxt = alarmActive
                    ? (hi ? ("🔔 अलार्म सक्रिय (" + targetPct + "%)") : ("🔔 Alarm Active (" + targetPct + "%)"))
                    : (hi ? "🔕 अलार्म बंद" : "🔕 Alarm Off");
            float aw = chipTxt.measureText(alarmTxt) + 18f * scale;
            RectF aRect = new RectF(left, 39f * scale, left + aw, 63f * scale);
            chipBg.setColor(alarmActive ? 0x3310B981 : 0x2694A3B8);
            canvas.drawRoundRect(aRect, 12f * scale, 12f * scale, chipBg);
            chipTxt.setColor(alarmActive ? 0xFF34D399 : 0xFFCBD5E1);
            canvas.drawText(alarmTxt, left + 9f * scale, 55.5f * scale, chipTxt);

            float sx = left + aw + 8f * scale;
            String motionTxt = motionActive ? (hi ? "📱 मोशन ✓" : "📱 Motion ✓") : (hi ? "📱 मोशन ✕" : "📱 Motion ✕");
            float mw = chipTxt.measureText(motionTxt) + 16f * scale;
            RectF mRect = new RectF(sx, 39f * scale, sx + mw, 63f * scale);
            chipBg.setColor(motionActive ? 0x3338BDF8 : 0x1F94A3B8);
            canvas.drawRoundRect(mRect, 12f * scale, 12f * scale, chipBg);
            chipTxt.setColor(motionActive ? 0xFF7DD3FC : 0xFF94A3B8);
            canvas.drawText(motionTxt, sx + 8f * scale, 55.5f * scale, chipTxt);

            sx += mw + 8f * scale;
            String theftTxt = antiTheftActive
                    ? ((lockOnlyActive ? "🔒 " : "") + (hi ? "🚨 एंटी-थेफ्ट ✓" : "🚨 Theft ✓"))
                    : (hi ? "🚨 एंटी-थेफ्ट ✕" : "🚨 Theft ✕");
            float twChip = chipTxt.measureText(theftTxt) + 16f * scale;
            RectF tRect = new RectF(sx, 39f * scale, sx + twChip, 63f * scale);
            chipBg.setColor(antiTheftActive ? 0x33F59E0B : 0x1F94A3B8);
            canvas.drawRoundRect(tRect, 12f * scale, 12f * scale, chipBg);
            chipTxt.setColor(antiTheftActive ? 0xFFFBBF24 : 0xFF94A3B8);
            canvas.drawText(theftTxt, sx + 8f * scale, 55.5f * scale, chipTxt);

            float top = 74f * scale;
            float bottom = h - 30f * scale;
            float gw = right - left;
            float gh = bottom - top;

            Paint gridPaint = new Paint(Paint.ANTI_ALIAS_FLAG);
            gridPaint.setColor(0x26FFFFFF);
            gridPaint.setStrokeWidth(1.2f * scale);
            for (int g = 0; g <= 2; g++) {
                float y = top + (gh * g / 2f);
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
            tempLine.setStrokeWidth(3.8f * scale);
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
            etaLine.setStrokeWidth(3.8f * scale);
            etaLine.setStrokeCap(Paint.Cap.ROUND);
            etaLine.setColor(0xFF38BDF8);
            canvas.drawPath(etaPath, etaLine);

            Paint legPaint = new Paint(Paint.ANTI_ALIAS_FLAG);
            legPaint.setTextSize(14f * scale);
            legPaint.setColor(0xFFFBBF24);
            canvas.drawText(hi ? "● तापमान (°C)" : "● Temp (°C)", left, h - 8f * scale, legPaint);

            legPaint.setColor(0xFF38BDF8);
            canvas.drawText(hi ? "● फुल ETA (मिनट)" : "● Full ETA (min)", left + 150f * scale, h - 8f * scale, legPaint);

            legPaint.setColor(0xFF94A3B8);
            String tTarget = etaTargetMin > 0
                    ? (hi ? ("टारगेट: ~" + etaTargetMin + " मि.") : ("Target: ~" + etaTargetMin + "m"))
                    : (hi ? "टारगेट पूर्ण" : "Target Done");
            float tw = legPaint.measureText(tTarget);
            canvas.drawText(tTarget, right - tw, h - 8f * scale, legPaint);

            return bmp;
        } catch (Throwable t) {
            return null;
        }
    }
}
EOF_CHART

python3 - << 'EOF_V16'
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
    ("versionCode 20", "versionCode 21"),
    ("versionName '15.0'", "versionName '16.0'")
])

patch_file("app/src/main/java/com/chargealarm/app/Prefs.java", [
    (
        'public static final String DND_MAX_VOLUME = "dnd_max_volume";',
        'public static final String DND_MAX_VOLUME = "dnd_max_volume";\n'
        '    public static final String APP_LOCK_ENABLED = "app_lock_enabled";'
    ),
    (
        'if (!p.contains(DND_MAX_VOLUME)) e.putInt(DND_MAX_VOLUME, 25);',
        'if (!p.contains(DND_MAX_VOLUME)) e.putInt(DND_MAX_VOLUME, 25);\n'
        '        if (!p.contains(APP_LOCK_ENABLED)) e.putBoolean(APP_LOCK_ENABLED, false);'
    )
])

bms_p = pathlib.Path("app/src/main/java/com/chargealarm/app/BatteryMonitorService.java")
bms_txt = bms_p.read_text(encoding="utf-8")
if "LockScreenChartRenderer.render(" in bms_txt:
    bms_txt = bms_txt.replace(
        "Bitmap _chart = LockScreenChartRenderer.render(this, _bi.percent, _tempVal, _etaT, _etaF);",
        "boolean _alarmOn = prefs.getBoolean(Prefs.MONITOR_ENABLED, true) || prefs.getBoolean(Prefs.FULL_CHARGE_ALARM, true);\n"
        "                boolean _motionOn = prefs.getBoolean(Prefs.MOTION_ALARM_ENABLED, false);\n"
        "                boolean _theftOn = prefs.getBoolean(Prefs.ANTITHEFT_ENABLED, false);\n"
        "                boolean _lockOnly = prefs.getBoolean(Prefs.GUARD_ONLY_WHEN_LOCKED, true);\n"
        "                Bitmap _chart = LockScreenChartRenderer.render(this, _bi.percent, _tempVal, _etaT, _etaF,\n"
        "                        _alarmOn, _tgt, _motionOn, _theftOn, _lockOnly);",
        1
    )
else:
    m_mn = re.search(
        r'return new NotificationCompat\.Builder\(this, CH_MONITOR\)(.*?)\.build\(\);',
        bms_txt,
        re.S
    )
    assert m_mn is not None, "CH_MONITOR NotificationCompat.Builder not found in BatteryMonitorService.java"
    builder_chain = m_mn.group(1)
    widget_block = (
        "NotificationCompat.Builder _nb = new NotificationCompat.Builder(this, CH_MONITOR)"
        + builder_chain
        + "\n                .setVisibility(NotificationCompat.VISIBILITY_PUBLIC);\n"
        + "        try {\n"
        + "            if (b != null && b.charging && prefs != null && prefs.getBoolean(Prefs.LOCKSCREEN_WIDGET_ENABLED, true)) {\n"
        + "                int _tgt = Prefs.effectiveTargetPercent(this);\n"
        + "                float _tempVal = (float) b.temperatureC;\n"
        + "                double _minPerPct = (b.currentNowMa >= 200) ? Math.max(0.4, Math.min(3.5, 2400.0 / b.currentNowMa)) : 1.2;\n"
        + "                int _etaT = Math.max(0, (int) Math.round(Math.max(0, _tgt - b.percent) * _minPerPct));\n"
        + "                int _etaF = Math.max(0, (int) Math.round(Math.max(0, 100 - b.percent) * _minPerPct));\n"
        + "                LockScreenChartRenderer.recordPoint(_tempVal, _etaF);\n"
        + "                boolean _alarmOn = prefs.getBoolean(Prefs.MONITOR_ENABLED, true) || prefs.getBoolean(Prefs.FULL_CHARGE_ALARM, true);\n"
        + "                boolean _motionOn = prefs.getBoolean(Prefs.MOTION_ALARM_ENABLED, false);\n"
        + "                boolean _theftOn = prefs.getBoolean(Prefs.ANTITHEFT_ENABLED, false);\n"
        + "                boolean _lockOnly = prefs.getBoolean(Prefs.GUARD_ONLY_WHEN_LOCKED, true);\n"
        + "                Bitmap _chart = LockScreenChartRenderer.render(this, b.percent, _tempVal, _etaT, _etaF,\n"
        + "                        _alarmOn, _tgt, _motionOn, _theftOn, _lockOnly);\n"
        + "                if (_chart != null) {\n"
        + "                    _nb.setStyle(new NotificationCompat.BigPictureStyle()\n"
        + "                            .bigPicture(_chart)\n"
        + "                            .setBigContentTitle(Prefs.isHindi(this)\n"
        + "                                    ? (\"⚡ स्मार्ट चार्जिंग विजेट • \" + b.percent + \"%\")\n"
        + "                                    : (\"⚡ Smart Charging Widget • \" + b.percent + \"%\"))\n"
        + "                            .setSummaryText(Prefs.isHindi(this)\n"
        + "                                    ? (\"तापमान, फुल ETA व सुरक्षा स्थिति ग्राफ\")\n"
        + "                                    : (\"Temp, Full ETA & Protection Status Graph\")));\n"
        + "                }\n"
        + "            }\n"
        + "        } catch (Throwable ignored) {}\n"
        + "        return _nb.build();"
    )
    bms_txt = bms_txt[:m_mn.start()] + widget_block + bms_txt[m_mn.end():]
bms_p.write_text(bms_txt, encoding="utf-8")
ensure_import("app/src/main/java/com/chargealarm/app/MainActivity.java", "import androidx.biometric.BiometricManager;")
ensure_import("app/src/main/java/com/chargealarm/app/MainActivity.java", "import androidx.biometric.BiometricPrompt;")
ensure_import("app/src/main/java/com/chargealarm/app/MainActivity.java", "import androidx.core.content.ContextCompat;")

ma_p = pathlib.Path("app/src/main/java/com/chargealarm/app/MainActivity.java")
ma_txt = ma_p.read_text(encoding="utf-8")

ma_txt = ma_txt.replace("Material You v15.0", "Material You v16.0")

patch_file("app/src/main/java/com/chargealarm/app/MainActivity.java", [
    (
        "private int lastMainTabId = R.id.nav_monitor;",
        "private int lastMainTabId = R.id.nav_monitor;\n"
        "    private static boolean sessionAppUnlocked = false;\n"
        "    private LinearLayout appLockOverlay;"
    )
])
ma_txt = ma_p.read_text(encoding="utf-8")

ma_txt = ma_txt.replace(
    "topBar.setPadding(dp(20), dp(14), dp(20), dp(8));",
    "topBar.setPadding(dp(16), dp(8), dp(16), dp(4));",
    1
)

ma_txt = ma_txt.replace(
    "col.setPadding(dp(10), dp(4), dp(10), dp(6));",
    "col.setPadding(dp(12), dp(2), dp(12), dp(6));",
    1
)

m_mpb = re.search(
    r'        monitorProfileBar = new LinearLayout\(this\);.*?col\.addView\(monitorProfileBar\);\s*\n',
    ma_txt,
    re.S
)
if m_mpb:
    ma_txt = ma_txt[:m_mpb.start()] + ma_txt[m_mpb.end():]

old_gauge_block = """        LinearLayout gaugeWrap = new LinearLayout(this);
        gaugeWrap.setGravity(Gravity.CENTER);
        gaugeWrap.setLayoutParams(new LinearLayout.LayoutParams(LinearLayout.LayoutParams.MATCH_PARENT, DeviceCompat.isLowSpecDevice(this) ? dp(126) : dp(142)));
        gaugeView = new BatteryGaugeView(this);
        gaugeView.setThemeColors(isDark, accentPrimary, textPrimary, textSub, bgTile);
        gaugeWrap.addView(gaugeView);"""

new_gauge_block = """        FrameLayout gaugeWrap = new FrameLayout(this);
        gaugeWrap.setLayoutParams(new LinearLayout.LayoutParams(LinearLayout.LayoutParams.MATCH_PARENT, DeviceCompat.isLowSpecDevice(this) ? dp(152) : dp(172)));
        gaugeView = new BatteryGaugeView(this);
        gaugeView.setThemeColors(isDark, accentPrimary, textPrimary, textSub, bgTile);
        gaugeWrap.addView(gaugeView, new FrameLayout.LayoutParams(
                FrameLayout.LayoutParams.WRAP_CONTENT, FrameLayout.LayoutParams.WRAP_CONTENT, Gravity.CENTER));
        FrameLayout.LayoutParams sbCorner = new FrameLayout.LayoutParams(
                FrameLayout.LayoutParams.WRAP_CONTENT, FrameLayout.LayoutParams.WRAP_CONTENT, Gravity.TOP | Gravity.END);
        sbCorner.topMargin = dp(2);
        sbCorner.rightMargin = dp(2);
        speedBanner.setZ(dp(4));
        gaugeWrap.addView(speedBanner, sbCorner);"""

assert old_gauge_block in ma_txt, "old_gauge_block not found"
ma_txt = ma_txt.replace(old_gauge_block, new_gauge_block, 1)

m_chips = re.search(
    r'        ChipGroup presets = new ChipGroup\(this\);.*?topTarget\.addView\(presets\);\s*\n',
    ma_txt,
    re.S
)
assert m_chips is not None, "Target ChipGroup presets (80%, 85%, 90%, 100%) not found"
ma_txt = ma_txt[:m_chips.start()] + ma_txt[m_chips.end():]

prof_msg_anchor = "        customMsgBtn.setOnClickListener(v -> showCustomGreetingsDialog());\n        profileCard.addView(customMsgBtn);"
assert prof_msg_anchor in ma_txt, "prof_msg_anchor not found in buildSettingsTab"

new_profile_features = """        customMsgBtn.setOnClickListener(v -> showCustomGreetingsDialog());
        profileCard.addView(customMsgBtn);

        addSwitchRow(profileCard,
                tr("🌙 डार्क मोड (प्रोफ़ाइल से सीधा बदलाव)", "🌙 Dark Mode (Direct Toggle)"),
                tr("यहीं से लाइट या डार्क थीम तुरंत बदलें", "Switch Light or Dark theme directly from Profile"),
                Prefs.DARK_MODE, this::recreate);

        MaterialButton notifPrefBtn = makePillOutlinedButton(tr("🔔 नोटिफिकेशन व अलर्ट प्रेफरेंस (टोन / वाइब्रेशन)", "🔔 Notification & Alert Preferences (Tone / Vibration)"));
        notifPrefBtn.setOnClickListener(v -> showNotificationPreferencesDialog());
        profileCard.addView(notifPrefBtn);

        addSwitchRow(profileCard,
                tr("🔐 ऐप लॉक व बायोमेट्रिक सुरक्षा", "🔐 App Lock & Biometric Security"),
                tr("सेटिंग्स और अलार्म को पिन, पैटर्न या फिंगरप्रिंट से सुरक्षित रखें",
                   "Lock app settings & alarms with PIN, Pattern or Fingerprint"),
                Prefs.APP_LOCK_ENABLED, () -> {
                    boolean wantLock = prefs.getBoolean(Prefs.APP_LOCK_ENABLED, false);
                    if (wantLock) {
                        sessionAppUnlocked = true;
                        verifyDeviceSecurityAvailable();
                    }
                });"""

ma_txt = ma_txt.replace(prof_msg_anchor, new_profile_features, 1)

m_scv = re.search(r'(setContentView\([^)]+\);)', ma_txt)
assert m_scv is not None, "setContentView not found in MainActivity"
ma_txt = ma_txt.replace(
    m_scv.group(1),
    m_scv.group(1) + "\n        enforceAppLockIfNeeded();",
    1
)

helper_anchor = "    private void openSettingsTab() {"
assert helper_anchor in ma_txt, "openSettingsTab anchor not found"
v16_helpers = """    private void showNotificationPreferencesDialog() {
        LinearLayout box = new LinearLayout(this);
        box.setOrientation(LinearLayout.VERTICAL);
        box.setPadding(dp(18), dp(12), dp(18), dp(8));

        MaterialButton ringBtn = makePillOutlinedButton(tr("🎵 अलार्म रिंगटोन / आवाज़ चुनें", "🎵 Choose Alarm Ringtone / Sound"));
        ringBtn.setOnClickListener(v -> pickRingtone());
        box.addView(ringBtn);

        MaterialButton vibBtn = makePillOutlinedButton(tr("📳 वाइब्रेशन पैटर्न चुनें", "📳 Choose Vibration Pattern"));
        vibBtn.setOnClickListener(v -> showVibPatternDialog());
        LinearLayout.LayoutParams vlp = new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT);
        vlp.topMargin = dp(8);
        box.addView(vibBtn, vlp);

        MaterialButton voiceBtn = makePillOutlinedButton(tr("🗣️ टीटीएस वॉइस सुनकर जाँचें", "🗣️ Test TTS Voice & Tone"));
        voiceBtn.setOnClickListener(v -> VoiceGuideManager.speakNow(this,
                tr("चार्ज अलार्म नोटिफिकेशन और आवाज़ पूरी तरह सक्रिय है।",
                   "ChargeAlarm notification sound and voice alert are active.")));
        LinearLayout.LayoutParams tlp = new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT);
        tlp.topMargin = dp(8);
        box.addView(voiceBtn, tlp);

        new AlertDialog.Builder(this)
                .setTitle(tr("नोटिफिकेशन और अलर्ट प्रेफरेंस", "Notification & Alert Preferences"))
                .setView(box)
                .setPositiveButton(tr("ठीक है", "Done"), null)
                .show();
    }

    private void verifyDeviceSecurityAvailable() {
        try {
            BiometricManager bm = BiometricManager.from(this);
            int res = bm.canAuthenticate(BiometricManager.Authenticators.BIOMETRIC_WEAK
                    | BiometricManager.Authenticators.DEVICE_CREDENTIAL);
            if (res != BiometricManager.BIOMETRIC_SUCCESS) {
                prefs.edit().putBoolean(Prefs.APP_LOCK_ENABLED, false).apply();
                Toast.makeText(this,
                        tr("कृपया पहले फोन की सेटिंग्स में PIN, पैटर्न या फिंगरप्रिंट लॉक सेट करें",
                           "Please set a phone PIN, Pattern or Fingerprint lock first"),
                        Toast.LENGTH_LONG).show();
                recreate();
            } else {
                Toast.makeText(this,
                        tr("ऐप लॉक व बायोमेट्रिक सुरक्षा चालू हो गई", "App Lock & Biometric Security enabled"),
                        Toast.LENGTH_SHORT).show();
            }
        } catch (Exception e) {
            Toast.makeText(this, tr("ऐप लॉक चालू किया गया", "App Lock enabled"), Toast.LENGTH_SHORT).show();
        }
    }

    private void enforceAppLockIfNeeded() {
        if (!prefs.getBoolean(Prefs.APP_LOCK_ENABLED, false) || sessionAppUnlocked) return;
        try {
            BiometricManager bm = BiometricManager.from(this);
            int can = bm.canAuthenticate(BiometricManager.Authenticators.BIOMETRIC_WEAK
                    | BiometricManager.Authenticators.DEVICE_CREDENTIAL);
            if (can != BiometricManager.BIOMETRIC_SUCCESS) {
                sessionAppUnlocked = true;
                return;
            }
            if (appLockOverlay == null) {
                appLockOverlay = new LinearLayout(this);
                appLockOverlay.setOrientation(LinearLayout.VERTICAL);
                appLockOverlay.setGravity(Gravity.CENTER);
                appLockOverlay.setBackgroundColor(bgMain);
                appLockOverlay.setClickable(true);
                appLockOverlay.setZ(dp(30));

                TextView ico = new TextView(this);
                ico.setText("🔐");
                ico.setTextSize(42f);
                ico.setGravity(Gravity.CENTER);
                appLockOverlay.addView(ico);

                TextView msg = new TextView(this);
                msg.setText(tr("चार्ज अलार्म लॉक है\\nसेटिंग्स और अलार्म की सुरक्षा के लिए अनलॉक करें",
                        "ChargeAlarm is Locked\\nAuthenticate to access settings & alarms"));
                msg.setTextSize(15f);
                msg.setTypeface(Typeface.DEFAULT_BOLD);
                msg.setTextColor(textPrimary);
                msg.setGravity(Gravity.CENTER);
                msg.setPadding(dp(24), dp(12), dp(24), dp(18));
                appLockOverlay.addView(msg);

                MaterialButton unlockBtn = makePillOutlinedButton(tr("🔓 अनलॉक करें", "🔓 Unlock App"));
                unlockBtn.setOnClickListener(v -> triggerAppUnlockPrompt());
                appLockOverlay.addView(unlockBtn);

                addContentView(appLockOverlay, new android.view.ViewGroup.LayoutParams(
                        android.view.ViewGroup.LayoutParams.MATCH_PARENT,
                        android.view.ViewGroup.LayoutParams.MATCH_PARENT));
            }
            appLockOverlay.setVisibility(View.VISIBLE);
            triggerAppUnlockPrompt();
        } catch (Exception e) {
            sessionAppUnlocked = true;
        }
    }

    private void triggerAppUnlockPrompt() {
        try {
            BiometricPrompt prompt = new BiometricPrompt(this, ContextCompat.getMainExecutor(this),
                    new BiometricPrompt.AuthenticationCallback() {
                        @Override
                        public void onAuthenticationSucceeded(BiometricPrompt.AuthenticationResult result) {
                            sessionAppUnlocked = true;
                            if (appLockOverlay != null) appLockOverlay.setVisibility(View.GONE);
                        }
                    });
            BiometricPrompt.PromptInfo info = new BiometricPrompt.PromptInfo.Builder()
                    .setTitle(tr("चार्ज अलार्म अनलॉक करें", "Unlock ChargeAlarm"))
                    .setSubtitle(tr("फिंगरप्रिंट, पिन या पैटर्न का उपयोग करें", "Use Fingerprint, PIN or Pattern"))
                    .setAllowedAuthenticators(BiometricManager.Authenticators.BIOMETRIC_WEAK
                            | BiometricManager.Authenticators.DEVICE_CREDENTIAL)
                    .build();
            prompt.authenticate(info);
        } catch (Exception e) {
            sessionAppUnlocked = true;
            if (appLockOverlay != null) appLockOverlay.setVisibility(View.GONE);
        }
    }

"""
ma_txt = ma_txt.replace(helper_anchor, v16_helpers + helper_anchor, 1)

ma_p.write_text(ma_txt, encoding="utf-8")
print("All v16.0 patches applied cleanly!")
EOF_V16
