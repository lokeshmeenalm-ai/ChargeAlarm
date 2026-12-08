package com.chargealarm.app;

import android.content.Context;
import android.content.SharedPreferences;

import java.util.ArrayList;
import java.util.Calendar;
import java.util.Collections;
import java.util.List;

public class Prefs {
    public static final String NAME = "settings";

    public static final String TARGET_PERCENT = "target_percent";
    public static final String MONITOR_ENABLED = "monitor_enabled";
    public static final String VIBRATE_ENABLED = "vibrate_enabled";
    public static final String VIBRATION_PATTERN = "vibration_pattern";
    public static final String FULL_CHARGE_ALARM = "full_charge_alarm";
    public static final String OVERCHARGE_REMINDER = "overcharge_reminder";
    public static final String SLOW_CHARGER_ALERT = "slow_charger_alert";
    public static final String CUSTOM_ALERTS = "custom_alerts";
    public static final String TEMP_WARNING_ENABLED = "temp_warning_enabled";
    public static final String TEMP_WARNING_LEVEL = "temp_warning_level";
    public static final String ANTITHEFT_ENABLED = "antitheft_enabled";
    public static final String MOTION_ALARM_ENABLED = "motion_alarm_enabled";
    public static final String SMART_NIGHT_LIMIT = "smart_night_limit";
    public static final String ANTITHEFT_PIN = "antitheft_pin";
    public static final String RISING_VOLUME = "rising_volume";
    public static final String FLASHLIGHT_ENABLED = "flashlight_enabled";
    public static final String AUTO_STOP_SECONDS = "auto_stop_seconds";
    public static final String SNOOZE_MINUTES = "snooze_minutes";
    public static final String QUIET_HOURS_ENABLED = "quiet_hours_enabled";
    public static final String QUIET_START_HOUR = "quiet_start_hour";
    public static final String QUIET_END_HOUR = "quiet_end_hour";
    public static final String VOICE_ANNOUNCE_ENABLED = "voice_announce_enabled";
    public static final String ALARM_RINGTONE_URI = "alarm_ringtone_uri";
    public static final String AUTO_OPEN_ON_PLUG = "auto_open_on_plug";
    public static final String AUTO_CLOSE_ON_UNPLUG = "auto_close_on_unplug";
    public static final String APP_LANG = "app_lang";
    public static final String DARK_MODE = "dark_mode";
    public static final String SERVICE_RUNNING = "service_running";

    public static final String ACTION_CLOSE_APP = "com.chargealarm.app.ACTION_CLOSE_APP";

    public static SharedPreferences get(Context c) {
        return c.getSharedPreferences(NAME, Context.MODE_PRIVATE);
    }

    public static void ensureDefaults(Context c) {
        SharedPreferences p = get(c);
        SharedPreferences.Editor e = p.edit();
        if (!p.contains(TARGET_PERCENT)) e.putInt(TARGET_PERCENT, 80);
        if (!p.contains(MONITOR_ENABLED)) e.putBoolean(MONITOR_ENABLED, true);
        if (!p.contains(VIBRATE_ENABLED)) e.putBoolean(VIBRATE_ENABLED, true);
        if (!p.contains(VIBRATION_PATTERN)) e.putInt(VIBRATION_PATTERN, 0);
        if (!p.contains(FULL_CHARGE_ALARM)) e.putBoolean(FULL_CHARGE_ALARM, true);
        if (!p.contains(OVERCHARGE_REMINDER)) e.putBoolean(OVERCHARGE_REMINDER, true);
        if (!p.contains(SLOW_CHARGER_ALERT)) e.putBoolean(SLOW_CHARGER_ALERT, true);
        if (!p.contains(CUSTOM_ALERTS)) e.putString(CUSTOM_ALERTS, "50,90");
        if (!p.contains(TEMP_WARNING_ENABLED)) e.putBoolean(TEMP_WARNING_ENABLED, true);
        if (!p.contains(TEMP_WARNING_LEVEL)) e.putInt(TEMP_WARNING_LEVEL, 45);
        if (!p.contains(ANTITHEFT_ENABLED)) e.putBoolean(ANTITHEFT_ENABLED, false);
        if (!p.contains(MOTION_ALARM_ENABLED)) e.putBoolean(MOTION_ALARM_ENABLED, false);
        if (!p.contains(SMART_NIGHT_LIMIT)) e.putBoolean(SMART_NIGHT_LIMIT, false);
        if (!p.contains(ANTITHEFT_PIN)) e.putString(ANTITHEFT_PIN, "1234");
        if (!p.contains(RISING_VOLUME)) e.putBoolean(RISING_VOLUME, true);
        if (!p.contains(FLASHLIGHT_ENABLED)) e.putBoolean(FLASHLIGHT_ENABLED, false);
        if (!p.contains(AUTO_STOP_SECONDS)) e.putInt(AUTO_STOP_SECONDS, 120);
        if (!p.contains(SNOOZE_MINUTES)) e.putInt(SNOOZE_MINUTES, 5);
        if (!p.contains(QUIET_HOURS_ENABLED)) e.putBoolean(QUIET_HOURS_ENABLED, false);
        if (!p.contains(QUIET_START_HOUR)) e.putInt(QUIET_START_HOUR, 23);
        if (!p.contains(QUIET_END_HOUR)) e.putInt(QUIET_END_HOUR, 7);
        if (!p.contains(VOICE_ANNOUNCE_ENABLED)) e.putBoolean(VOICE_ANNOUNCE_ENABLED, true);
        if (!p.contains(ALARM_RINGTONE_URI)) e.putString(ALARM_RINGTONE_URI, "");
        if (!p.contains(AUTO_OPEN_ON_PLUG)) e.putBoolean(AUTO_OPEN_ON_PLUG, true);
        if (!p.contains(AUTO_CLOSE_ON_UNPLUG)) e.putBoolean(AUTO_CLOSE_ON_UNPLUG, true);
        if (!p.contains(APP_LANG)) e.putString(APP_LANG, "hi");
        if (!p.contains(DARK_MODE)) e.putBoolean(DARK_MODE, true);
        e.apply();
    }

    public static boolean isHindi(Context c) {
        return "hi".equals(get(c).getString(APP_LANG, "hi"));
    }

    public static boolean isDark(Context c) {
        return get(c).getBoolean(DARK_MODE, true);
    }

    public static boolean isQuietNow(Context c) {
        SharedPreferences p = get(c);
        if (!p.getBoolean(QUIET_HOURS_ENABLED, false)) return false;
        int start = p.getInt(QUIET_START_HOUR, 23);
        int end = p.getInt(QUIET_END_HOUR, 7);
        int hour = Calendar.getInstance().get(Calendar.HOUR_OF_DAY);
        if (start > end) return hour >= start || hour < end;
        return hour >= start && hour < end;
    }

    public static boolean isNightNow() {
        int hour = Calendar.getInstance().get(Calendar.HOUR_OF_DAY);
        return hour >= 22 || hour < 7;
    }

    public static List<Integer> getCustomAlertLevels(Context c) {
        List<Integer> list = new ArrayList<>();
        String raw = get(c).getString(CUSTOM_ALERTS, "");
        if (raw == null || raw.trim().isEmpty()) return list;
        for (String part : raw.split(",")) {
            try {
                int v = Integer.parseInt(part.trim());
                if (v >= 5 && v <= 99 && !list.contains(v)) list.add(v);
            } catch (Exception ignored) {}
        }
        Collections.sort(list);
        return list;
    }

    public static void setCustomAlertLevels(Context c, List<Integer> levels) {
        Collections.sort(levels);
        StringBuilder sb = new StringBuilder();
        for (int i = 0; i < levels.size(); i++) {
            if (i > 0) sb.append(",");
            sb.append(levels.get(i));
        }
        get(c).edit().putString(CUSTOM_ALERTS, sb.toString()).apply();
    }

    public static long[] getVibrationPattern(Context c) {
        int mode = get(c).getInt(VIBRATION_PATTERN, 0);
        switch (mode) {
            case 1: return new long[]{0, 200, 150, 200, 150, 200, 300, 600, 150, 600, 150, 600}; // SOS
            case 2: return new long[]{0, 300, 600, 300, 600}; // Gentle
            case 3: return new long[]{0, 150, 100, 150, 100, 150, 100}; // Rapid
            default: return new long[]{0, 600, 300, 600, 300, 900}; // Strong Pulse
        }
    }
}
