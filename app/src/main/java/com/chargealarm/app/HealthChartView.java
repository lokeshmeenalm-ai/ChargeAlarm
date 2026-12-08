package com.chargealarm.app;

import android.content.Context;
import android.graphics.Canvas;
import android.graphics.LinearGradient;
import android.graphics.Paint;
import android.graphics.Path;
import android.graphics.RectF;
import android.graphics.Shader;
import android.graphics.Typeface;
import android.view.View;

import java.util.ArrayList;
import java.util.List;

public class HealthChartView extends View {

    private List<String> labels = new ArrayList<>();
    private List<Integer> scores = new ArrayList<>();
    private boolean darkTheme = true;

    private final Paint gridPaint = new Paint(Paint.ANTI_ALIAS_FLAG);
    private final Paint barPaint = new Paint(Paint.ANTI_ALIAS_FLAG);
    private final Paint linePaint = new Paint(Paint.ANTI_ALIAS_FLAG);
    private final Paint dotPaint = new Paint(Paint.ANTI_ALIAS_FLAG);
    private final Paint labelPaint = new Paint(Paint.ANTI_ALIAS_FLAG);
    private final Paint valuePaint = new Paint(Paint.ANTI_ALIAS_FLAG);
    private final RectF barRect = new RectF();

    public HealthChartView(Context context) {
        super(context);
        float d = getResources().getDisplayMetrics().density;
        gridPaint.setStrokeWidth(1f * d);
        linePaint.setStyle(Paint.Style.STROKE);
        linePaint.setStrokeWidth(2.5f * d);
        linePaint.setColor(0xFF38BDF8);
        dotPaint.setStyle(Paint.Style.FILL);
        dotPaint.setColor(0xFF10B981);

        labelPaint.setTextAlign(Paint.Align.CENTER);
        labelPaint.setTextSize(10.5f * d);
        valuePaint.setTextAlign(Paint.Align.CENTER);
        valuePaint.setTextSize(10.5f * d);
        valuePaint.setTypeface(Typeface.DEFAULT_BOLD);
        setDarkTheme(true);
    }

    public void setDarkTheme(boolean dark) {
        this.darkTheme = dark;
        gridPaint.setColor(dark ? 0xFF1E2D4A : 0xFFE2E8F0);
        labelPaint.setColor(dark ? 0xFF94A3B8 : 0xFF475569);
        valuePaint.setColor(dark ? 0xFFF8FAFC : 0xFF0F172A);
        invalidate();
    }

    public void setData(List<String> lbls, List<Integer> scs) {
        this.labels = lbls != null ? lbls : new ArrayList<>();
        this.scores = scs != null ? scs : new ArrayList<>();
        invalidate();
    }

    @Override
    protected void onMeasure(int widthMeasureSpec, int heightMeasureSpec) {
        float d = getResources().getDisplayMetrics().density;
        int w = MeasureSpec.getSize(widthMeasureSpec);
        int h = (int) (165 * d);
        setMeasuredDimension(w, h);
    }

    @Override
    protected void onDraw(Canvas canvas) {
        super.onDraw(canvas);
        float d = getResources().getDisplayMetrics().density;
        int n = scores.size();
        if (n == 0) return;

        float padL = 16f * d, padR = 16f * d, padT = 24f * d, padB = 26f * d;
        float chartW = getWidth() - padL - padR;
        float chartH = getHeight() - padT - padB;

        // Horizontal reference lines (100%, 75%, 50%)
        for (int i = 0; i <= 2; i++) {
            float y = padT + (chartH * i / 2f);
            canvas.drawLine(padL, y, getWidth() - padR, y, gridPaint);
        }

        float slot = chartW / Math.max(1, n);
        float barW = Math.min(28f * d, slot * 0.48f);
        Path linePath = new Path();

        for (int i = 0; i < n; i++) {
            int sc = Math.max(50, Math.min(100, scores.get(i)));
            float norm = (sc - 50f) / 50f; // 50%..100% scale
            float cx = padL + slot * i + slot / 2f;
            float top = padT + chartH * (1f - norm);
            float bottom = padT + chartH;

            barPaint.setShader(new LinearGradient(cx, top, cx, bottom,
                    0xAA10B981, 0x3338BDF8, Shader.TileMode.CLAMP));
            barRect.set(cx - barW / 2f, top, cx + barW / 2f, bottom);
            canvas.drawRoundRect(barRect, 6f * d, 6f * d, barPaint);

            if (i == 0) linePath.moveTo(cx, top);
            else linePath.lineTo(cx, top);
        }

        if (n > 1) canvas.drawPath(linePath, linePaint);

        for (int i = 0; i < n; i++) {
            int sc = Math.max(50, Math.min(100, scores.get(i)));
            float norm = (sc - 50f) / 50f;
            float cx = padL + slot * i + slot / 2f;
            float top = padT + chartH * (1f - norm);

            canvas.drawCircle(cx, top, 4f * d, dotPaint);
            canvas.drawText(sc + "%", cx, top - 7f * d, valuePaint);
            String lbl = i < labels.size() ? labels.get(i) : ("W" + (i + 1));
            canvas.drawText(lbl, cx, getHeight() - 6f * d, labelPaint);
        }
    }
}
