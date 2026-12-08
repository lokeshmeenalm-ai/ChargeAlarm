package com.chargealarm.app;

import android.content.Context;
import android.content.Intent;
import android.content.IntentFilter;
import android.os.BatteryManager;

public class BatteryInfo {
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
            b.voltageMv = i.getIntExtra(BatteryManager.EXTRA_VOLTAGE, 0);
            b.status = i.getIntExtra(BatteryManager.EXTRA_STATUS, -1);
            b.plugged = i.getIntExtra(BatteryManager.EXTRA_PLUGGED, 0);
            b.health = i.getIntExtra(BatteryManager.EXTRA_HEALTH, 0);
            b.charging = b.status == BatteryManager.BATTERY_STATUS_CHARGING
                    || b.status == BatteryManager.BATTERY_STATUS_FULL
                    || b.plugged != 0;
        }
        BatteryManager bm = (BatteryManager) ctx.getSystemService(Context.BATTERY_SERVICE);
        if (bm != null) {
            b.currentNowMa = Math.abs(bm.getIntProperty(BatteryManager.BATTERY_PROPERTY_CURRENT_NOW) / 1000);
            b.chargeCounterUah = bm.getLongProperty(BatteryManager.BATTERY_PROPERTY_CHARGE_COUNTER);
        }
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
        return "Unplugged";
    }

    public String speedLabel() {
        if (!charging) return "Idle";
        if (wattageW >= 25.0) return "⚡ Super Fast";
        if (wattageW >= 12.0) return "⚡ Fast Charge";
        if (wattageW >= 5.0 || currentNowMa >= 1000) return "Normal";
        if (currentNowMa > 0) return "Slow Cable";
        return "Charging";
    }

    public String tempBadge() {
        if (temperatureExactC >= 43.0) return "Hot";
        if (temperatureExactC >= 37.0) return "Warm";
        return "Cool";
    }

    public int estimatedFullCapacityMah() {
        if (chargeCounterUah <= 0 || percent <= 5) return -1;
        int mah = (int) Math.round((chargeCounterUah / 1000.0) / (percent / 100.0));
        return (mah >= 1000 && mah <= 15000) ? mah : -1;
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
