package com.chargealarm.app;

import android.content.Context;
import android.content.SharedPreferences;

public class Prefs {
    public static final String NAME = "settings";

    public static final String TARGET_PERCENT = "target_percent";
    public static final String MONITOR_ENABLED = "monitor_enabled";
    public static final String VIBRATE_ENABLED = "vibrate_enabled";
    public static final String FULL_CHARGE_ALARM = "full_charge_alarm";
    public static final String OVERCHARGE_REMINDER = "overcharge_reminder";
    public static final String LOW_BATTERY_ENABLED = "low_battery_enabled";
    public static final String LOW_BATTERY_PERCENT = "low_battery_percent";
    public static final String TEMP_WARNING_ENABLED = "temp_warning_enabled";
    public static final String TEMP_WARNING_LEVEL = "temp_warning_level";
    public static final String ANTITHEFT_ENABLED = "antitheft_enabled";
    public static final String RISING_VOLUME = "rising_volume";
    public static final String FLASHLIGHT_ENABLED = "flashlight_enabled";
    public static final String AUTO_STOP_SECONDS = "auto_stop_seconds";
    public static final String SNOOZE_MINUTES = "snooze_minutes";

    public static SharedPreferences get(Context c) {
        return c.getSharedPreferences(NAME, Context.MODE_PRIVATE);
    }

    public static void ensureDefaults(Context c) {
        SharedPreferences p = get(c);
        if (p.contains(TARGET_PERCENT)) return;
        p.edit()
            .putInt(TARGET_PERCENT, 80)
            .putBoolean(MONITOR_ENABLED, true)
            .putBoolean(VIBRATE_ENABLED, true)
            .putBoolean(FULL_CHARGE_ALARM, true)
            .putBoolean(OVERCHARGE_REMINDER, true)
            .putBoolean(LOW_BATTERY_ENABLED, true)
            .putInt(LOW_BATTERY_PERCENT, 20)
            .putBoolean(TEMP_WARNING_ENABLED, true)
            .putInt(TEMP_WARNING_LEVEL, 45)
            .putBoolean(ANTITHEFT_ENABLED, false)
            .putBoolean(RISING_VOLUME, true)
            .putBoolean(FLASHLIGHT_ENABLED, false)
            .putInt(AUTO_STOP_SECONDS, 120)
            .putInt(SNOOZE_MINUTES, 5)
            .apply();
    }
}
