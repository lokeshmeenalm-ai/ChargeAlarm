package com.chargealarm.app;

import android.content.Context;
import android.content.Intent;
import android.content.IntentFilter;
import android.os.BatteryManager;

public class BatteryInfo {
    private static double smoothedCapMah = -1;
    private static int lastStableCapMah = -1;
    public int percent, temperatureC, voltageMv, status, plugged, health, currentNowMa;
    public double temperatureExactC, wattageW;
    public long chargeCounterUah;
    public boolean charging;

    public static BatteryInfo read(Context ctx) {
        return from(ctx, ctx.registerReceiver(null, new IntentFilter(Intent.ACTION_BATTERY_CHANGED)));
    }

    public static BatteryInfo from(Context ctx, Intent i) {
        BatteryInfo b = new BatteryInfo();
        if (i != null) {
            int level = i.getIntExtra(BatteryManager.EXTRA_LEVEL, -1);
            int scale = i.getIntExtra(BatteryManager.EXTRA_SCALE, -1);
            b.percent = (level >= 0 && scale > 0) ? level * 100 / scale : 0;
            int rawTemp = i.getIntExtra(BatteryManager.EXTRA_TEMPERATURE, 0);
            b.temperatureExactC = rawTemp / 10.0;
            b.temperatureC = rawTemp / 10;
            b.status = i.getIntExtra(BatteryManager.EXTRA_STATUS, -1);
            b.plugged = i.getIntExtra(BatteryManager.EXTRA_PLUGGED, 0);
            b.health = i.getIntExtra(BatteryManager.EXTRA_HEALTH, 0);
            b.charging = b.status == BatteryManager.BATTERY_STATUS_CHARGING
                    || b.status == BatteryManager.BATTERY_STATUS_FULL
                    || b.plugged != 0;
            int rawV = i.getIntExtra(BatteryManager.EXTRA_VOLTAGE, 0);
            if (rawV > 100000) {
                rawV = rawV / 1000;
            } else if (rawV >= 100 && rawV < 1000) {
                rawV = rawV * 10;
            } else if (rawV < 100) {
                int sysMv = readSysfsVoltageMv();
                if (sysMv >= 2500 && sysMv <= 10000) {
                    rawV = sysMv;
                } else if (rawV >= 6 && rawV <= 12) {
                    rawV = rawV * 1000;
                } else {
                    int estMv = (int) Math.round(3500.0 + (b.percent * 6.8) + (b.charging ? 115.0 : 0.0));
                    rawV = Math.max(3400, Math.min(4450, estMv));
                }
            }
            b.voltageMv = rawV;
        }
        try {
            BatteryManager bm = (BatteryManager) ctx.getSystemService(Context.BATTERY_SERVICE);
            if (bm != null) {
                int rawCurr = bm.getIntProperty(BatteryManager.BATTERY_PROPERTY_CURRENT_NOW);
                if (rawCurr == Integer.MIN_VALUE || rawCurr == 0) {
                    rawCurr = bm.getIntProperty(BatteryManager.BATTERY_PROPERTY_CURRENT_AVERAGE);
                }
                if (rawCurr != Integer.MIN_VALUE && rawCurr != 0) {
                    int absCurr = Math.abs(rawCurr);
                    b.currentNowMa = (absCurr >= 15000) ? (absCurr / 1000) : absCurr;
                }
                long cc = bm.getLongProperty(BatteryManager.BATTERY_PROPERTY_CHARGE_COUNTER);
                if (cc != Long.MIN_VALUE && cc > 0) {
                    b.chargeCounterUah = cc;
                }
            }
        } catch (Throwable ignored) {}
        if (b.voltageMv > 0 && b.currentNowMa > 0) {
            b.wattageW = (b.voltageMv / 1000.0) * (b.currentNowMa / 1000.0);
        }
        return b;
    }

    public String healthText() {
        switch (health) {
            case BatteryManager.BATTERY_HEALTH_GOOD: return "Good";
            case BatteryManager.BATTERY_HEALTH_OVERHEAT: return "Overheat";
            case BatteryManager.BATTERY_HEALTH_DEAD: return "Dead";
            case BatteryManager.BATTERY_HEALTH_OVER_VOLTAGE: return "Over Voltage";
            case BatteryManager.BATTERY_HEALTH_COLD: return "Cold";
            default: return "Normal";
        }
    }

    public String plugText() {
        if (plugged == BatteryManager.BATTERY_PLUGGED_AC) return "AC Adapter";
        if (plugged == BatteryManager.BATTERY_PLUGGED_USB) return "USB Port";
        if (plugged == BatteryManager.BATTERY_PLUGGED_WIRELESS) return "Wireless";
        if (android.os.Build.VERSION.SDK_INT >= 33 && plugged == BatteryManager.BATTERY_PLUGGED_DOCK) return "Dock";
        return "Unplugged";
    }

    public String speedLabel() {
        if (!charging) return "Idle";
        if (wattageW >= 25.0) return "Super Fast";
        if (wattageW >= 12.0) return "Fast Charge";
        if (wattageW >= 5.0 || currentNowMa >= 1000) return "Normal";
        if (currentNowMa > 0) return "Slow Cable";
        return "Charging";
    }

    public String tempBadge() {
        if (temperatureExactC >= 43.0) return "Hot";
        if (temperatureExactC >= 37.0) return "Warm";
        return "Cool";
    }

    private static int readSysfsVoltageMv() {
        String[] paths = new String[]{
                "/sys/class/power_supply/battery/voltage_now",
                "/sys/class/power_supply/bms/voltage_now",
                "/sys/class/power_supply/battery/batt_vol",
                "/sys/class/power_supply/oplus_chg/voltage_now",
                "/sys/class/power_supply/battery/voltage_avg",
                "/sys/class/power_supply/battery/VoltageNow"
        };
        for (String path : paths) {
            try (java.io.BufferedReader br = new java.io.BufferedReader(new java.io.FileReader(path))) {
                String line = br.readLine();
                if (line != null) {
                    long v = Long.parseLong(line.trim());
                    if (v > 100000) v = v / 1000;
                    if (v >= 2500 && v <= 10000) return (int) v;
                }
            } catch (Exception ignored) {}
        }
        return -1;
    }

    public int estimatedFullCapacityMah() {
        if (chargeCounterUah <= 0 || percent <= 5) return lastStableCapMah;
        int raw = (int) Math.round((chargeCounterUah / 1000.0) / (percent / 100.0));
        if (raw < 1000 || raw > 15000) return lastStableCapMah;
        if (smoothedCapMah < 0) {
            smoothedCapMah = raw;
            lastStableCapMah = Math.round(raw / 50f) * 50;
        } else {
            smoothedCapMah = (smoothedCapMah * 0.88) + (raw * 0.12);
            if (Math.abs(smoothedCapMah - lastStableCapMah) >= 50) {
                lastStableCapMah = (int) (Math.round(smoothedCapMah / 50.0) * 50);
            }
        }
        return lastStableCapMah;
    }

    public int estimatedMinutesToTarget(int target) {
        if (!charging || percent >= target || currentNowMa <= 0 || chargeCounterUah <= 0 || percent <= 0) return -1;
        double fullUah = chargeCounterUah / (percent / 100.0);
        double needUah = fullUah * ((target - percent) / 100.0);
        double hours = needUah / (currentNowMa * 1000.0);
        int mins = (int) Math.round(hours * 60);
        return (mins > 0 && mins < 2000) ? mins : -1;
    }
}
