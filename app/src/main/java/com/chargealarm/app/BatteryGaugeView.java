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

        // Subtle inner dial ring for flagship depth
        Paint innerRing = new Paint(Paint.ANTI_ALIAS_FLAG);
        innerRing.setStyle(Paint.Style.STROKE);
        innerRing.setStrokeWidth(1.2f * s);
        innerRing.setColor(darkTheme ? 0x26FFFFFF : 0x1A000000);
        canvas.drawCircle(cx, cy, ((getWidth() - 2f * pad) / 2f) - 13f * s, innerRing);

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

        canvas.drawText(charging ? "CHARGING" : "ON BATTERY", cx, cy - 28f * s, statusPaint);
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
