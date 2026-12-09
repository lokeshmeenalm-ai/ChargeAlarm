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
