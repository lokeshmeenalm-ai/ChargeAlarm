package com.chargealarm.app;

import android.app.ActivityManager;
import android.content.Context;

import java.util.List;

public class BackgroundTaskOptimizer {
    public static int clean(Context context) {
        int count = 0;
        try {
            ActivityManager am = (ActivityManager) context.getSystemService(Context.ACTIVITY_SERVICE);
            if (am == null) return 0;
            String selfPkg = context.getPackageName();
            List<ActivityManager.RunningAppProcessInfo> procs = am.getRunningAppProcesses();
            if (procs != null) {
                for (ActivityManager.RunningAppProcessInfo p : procs) {
                    if (p.importance >= ActivityManager.RunningAppProcessInfo.IMPORTANCE_BACKGROUND && p.pkgList != null) {
                        for (String pkg : p.pkgList) {
                            if (pkg != null && !pkg.equals(selfPkg) && !pkg.startsWith("com.android.systemui")) {
                                am.killBackgroundProcesses(pkg);
                                count++;
                            }
                        }
                    }
                }
            }
            System.gc();
        } catch (Exception ignored) {}
        return count;
    }
}
