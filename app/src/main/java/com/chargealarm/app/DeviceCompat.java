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
        if (Prefs.get(ctx).getBoolean(Prefs.REDUCE_ANIMATIONS, false)) return false;
        return !isLowSpecDevice(ctx) && Build.VERSION.SDK_INT >= Build.VERSION_CODES.O;
    }

    public static int tabAnimDurationMs(Context ctx) {
        if (Prefs.get(ctx).getBoolean(Prefs.REDUCE_ANIMATIONS, false)) return 0;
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
