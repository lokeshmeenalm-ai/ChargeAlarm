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
            String title = percent + "%  •  " + String.format(java.util.Locale.US, "%.1f°C", tempC);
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
                    ? (hi ? ("अलार्म सक्रिय (" + targetPct + "%)") : ("Alarm Active (" + targetPct + "%)"))
                    : (hi ? "अलार्म बंद" : "Alarm Off");
            float aw = chipTxt.measureText(alarmTxt) + 18f * scale;
            RectF aRect = new RectF(left, 39f * scale, left + aw, 63f * scale);
            chipBg.setColor(alarmActive ? 0x3310B981 : 0x2694A3B8);
            canvas.drawRoundRect(aRect, 12f * scale, 12f * scale, chipBg);
            chipTxt.setColor(alarmActive ? 0xFF34D399 : 0xFFCBD5E1);
            canvas.drawText(alarmTxt, left + 9f * scale, 55.5f * scale, chipTxt);

            float sx = left + aw + 8f * scale;
            String motionTxt = motionActive ? (hi ? "मोशन: चालू" : "Motion: ON") : (hi ? "मोशन: बंद" : "Motion: OFF");
            float mw = chipTxt.measureText(motionTxt) + 16f * scale;
            RectF mRect = new RectF(sx, 39f * scale, sx + mw, 63f * scale);
            chipBg.setColor(motionActive ? 0x3338BDF8 : 0x1F94A3B8);
            canvas.drawRoundRect(mRect, 12f * scale, 12f * scale, chipBg);
            chipTxt.setColor(motionActive ? 0xFF7DD3FC : 0xFF94A3B8);
            canvas.drawText(motionTxt, sx + 8f * scale, 55.5f * scale, chipTxt);

            sx += mw + 8f * scale;
            String theftTxt = antiTheftActive
                    ? ((lockOnlyActive ? (hi ? "लॉक • " : "Lock • ") : "") + (hi ? "एंटी-थेफ्ट: चालू" : "Theft: ON"))
                    : (hi ? "एंटी-थेफ्ट: बंद" : "Theft: OFF");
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
