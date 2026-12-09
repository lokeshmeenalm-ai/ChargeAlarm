package com.chargealarm.app;

import android.app.ActivityManager;
import android.content.Context;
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
                if (mi.totalMem > 0 && mi.totalMem <= 2684354560L) {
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

    public static int tabAnimDurationMs(Context ctx) {
        return isLowSpecDevice(ctx) ? 0 : 180;
    }

    public static long statsRefreshIntervalMs(Context ctx) {
        return isLowSpecDevice(ctx) ? 4000L : 2000L;
    }

    public static int maxSelfieBitmapDim(Context ctx, int normalDim) {
        return isLowSpecDevice(ctx) ? Math.min(normalDim, 420) : normalDim;
    }
}
