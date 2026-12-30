package com.chargealarm.app;

import android.content.Context;
import android.os.Build;
import android.app.NotificationManager;
import android.app.KeyguardManager;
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
    public static final String REPEAT_REMINDER_ENABLED = "repeat_reminder_enabled";
    public static final String REPEAT_INTERVAL_MIN = "repeat_interval_min";
    public static final String OVERRIDE_SILENT_MODE = "override_silent_mode";
    public static final String SILENT_DURING_CALL = "silent_during_call";
    public static final String COOLDOWN_ALERT_ENABLED = "cooldown_alert_enabled";
    public static final String SLOW_CHARGER_ALERT = "slow_charger_alert";
    public static final String CUSTOM_ALERTS_ENABLED = "custom_alerts_enabled";
    public static final String CUSTOM_ALERTS = "custom_alerts";
    public static final String LOW_BATTERY_ENABLED = "low_battery_enabled";
    public static final String LOW_BATTERY_PERCENT = "low_battery_percent";
    public static final String LOW_BATTERY_ALERTED = "low_battery_alerted";
    public static final String STANDBY_DRAIN_ENABLED = "standby_drain_enabled";
    public static final String LAST_STANDBY_PCT = "last_standby_pct";
    public static final String LAST_STANDBY_TIME = "last_standby_time";
    public static final String AUTO_BG_CLEAN_ENABLED = "auto_bg_clean_enabled";
    public static final String FAST_CHARGE_DETECTOR_ENABLED = "fast_charge_detector_enabled";
    public static final String SCHEDULER_ENABLED = "scheduler_enabled";
    public static final String SCHED_START_HOUR = "sched_start_hour";
    public static final String SCHED_END_HOUR = "sched_end_hour";
    public static final String SCHED_TARGET_PERCENT = "sched_target_percent";
    public static final String TEMP_WARNING_ENABLED = "temp_warning_enabled";
    public static final String TEMP_WARNING_LEVEL = "temp_warning_level";
    public static final String ANTITHEFT_ENABLED = "antitheft_enabled";
    public static final String MOTION_ALARM_ENABLED = "motion_alarm_enabled";
    public static final String SMART_NIGHT_LIMIT = "smart_night_limit";
    public static final String ANTITHEFT_PIN = "antitheft_pin";
    public static final String INTRUDER_SELFIE_ENABLED = "intruder_selfie_enabled";
    public static final String USE_DEVICE_LOCK = "use_device_lock";
    public static final String CUSTOM_ALERT_MODE = "custom_alert_mode";
    public static final String ANTITHEFT_GRACE_SECONDS = "antitheft_grace_seconds";
    public static final String GUARD_ONLY_WHEN_LOCKED = "guard_only_when_locked";
    public static final String AUTO_DISARM_ON_TARGET = "auto_disarm_on_target";
    public static final String PUBLIC_GUARD_ACTIVE = "public_guard_active";
    public static final String SECURITY_DISARMED_SESSION = "security_disarmed_session";
    public static final String MOTION_SENSITIVITY = "motion_sensitivity";
    public static final String MOTION_DELAY_SECONDS = "motion_delay_seconds";
    public static final String DEVELOPER_OPTIONS_ENABLED = "developer_options_enabled";
    public static final String USER_NAME = "user_name";
    public static final String USER_SALUTATION_MODE = "user_salutation_mode";
    public static final String GUIDED_MODE_ENABLED = "guided_mode_enabled";
    public static final String PROFILE_PERSONAL_VOICE = "profile_personal_voice";
    public static final String CUSTOM_PLUG_GREETING = "custom_plug_greeting";
    public static final String AUTO_CLOUD_SYNC = "auto_cloud_sync";
    public static final String LAST_CLOUD_BACKUP_TIME = "last_cloud_backup_time";
    public static final String LAST_CLOUD_SYNC_TIME = "last_cloud_sync_time";
    public static final String LAST_BACKUP_DEST = "last_backup_dest";
    public static final String LAST_BACKUP_ITEMS = "last_backup_items";
    public static final String LAST_BACKUP_BYTES = "last_backup_bytes";
    public static final String BACKUP_SCHEDULE_MODE = "backup_schedule_mode";
    public static final String BACKUP_INCLUDE_HISTORY = "backup_include_history";
    public static final String BACKUP_INCLUDE_GREETINGS = "backup_include_greetings";
    // v19.0 Section-level Advanced Settings (100% Zero-RAM & wired)
    public static final String MONITOR_SHOW_MV = "monitor_show_mv";
    public static final String TEMP_UNIT_FAHRENHEIT = "temp_unit_fahrenheit";
    public static final String PRE_TARGET_NOTIFY = "pre_target_notify";
    public static final String OVERCHARGE_STEP_PCT = "overcharge_step_pct";
    public static final String SLOW_CHARGER_MA_LIMIT = "slow_charger_ma_limit";
    public static final String COOLDOWN_DROP_C = "cooldown_drop_c";
    public static final String NIGHT_LIMIT_PERCENT = "night_limit_percent";
    public static final String ALARM_WAKE_SCREEN = "alarm_wake_screen";
    public static final String LOW_BATT_VOICE_ONLY = "low_batt_voice_only";
    public static final String MILESTONE_VIBRATE = "milestone_vibrate";
    public static final String SECURITY_TTS_REPEAT_SEC = "security_tts_repeat_sec";
    public static final String AUTO_DISMISS_ON_UNPLUG = "auto_dismiss_on_unplug";
    public static final String UNPLUG_STOP_DELAY_SEC = "unplug_stop_delay_sec";
    public static final String SCHED_WEEKDAYS_ONLY = "sched_weekdays_only";
    public static final String WRONG_PIN_ALERT_COUNT = "wrong_pin_alert_count";
    public static final String THERMAL_FORCE_MAX_VOL = "thermal_force_max_vol";
    public static final String MAX_INTRUDER_PHOTOS = "max_intruder_photos";
    public static final String CUSTOM_DESIGN_MAH = "custom_design_mah";
    public static final String HEALTH_TARGET_SCORE = "health_target_score";
    public static final String IDLE_MIN_MINUTES = "idle_min_minutes";
    public static final String HISTORY_MAX_SESSIONS = "history_max_sessions";
    public static final String MIN_SESSION_MINUTES = "min_session_minutes";
    public static final String LOG_SLOW_CHARGER_ALERTS = "log_slow_charger_alerts";
    public static final String APP_LOCK_RELOCK_SEC = "app_lock_relock_sec";
    public static final String COMPACT_UI_MODE = "compact_ui_mode";
    public static final String REDUCE_ANIMATIONS = "reduce_animations";
    public static final String TTS_AUDIO_DUCKING = "tts_audio_ducking";
    public static final String TTS_USE_ALARM_STREAM = "tts_use_alarm_stream";
    // v21.0 Target Lock & Non-Duplicate Zero-RAM Smart Advanced Controls
    public static final String TARGET_SLIDER_LOCKED = "target_slider_locked";
    public static final String SHOW_EXACT_WATTS = "show_exact_watts";
    public static final String MAX_REPEAT_COUNT = "max_repeat_count";
    public static final String GENTLE_FADE_IN_SEC = "gentle_fade_in_sec";
    public static final String AUTO_CLEAR_LOW_ON_PLUG = "auto_clear_low_on_plug";
    public static final String USB_SLOW_NOTICE = "usb_slow_notice";
    public static final String CANCEL_THEFT_ON_REPLUG = "cancel_theft_on_replug";
    public static final String IGNORE_TINY_SESSIONS = "ignore_tiny_sessions";
    public static final String TTS_SPEAK_TEMP = "tts_speak_temp";
    public static final String CUSTOM_UNPLUG_GREETING = "custom_unplug_greeting";
    public static final String THEME_PALETTE = "theme_palette";
    public static final String AMOLED_DARK_MODE = "amoled_dark_mode";
    public static final String ALARM_VOLUME = "alarm_volume";
    public static final String VOICE_VOLUME = "voice_volume";
    public static final String QUIET_AUTO_SYNC_DND = "quiet_auto_sync_dnd";
    public static final String LOCKSCREEN_WIDGET_ENABLED = "lockscreen_widget_enabled";
    public static final String DND_MAX_VOLUME = "dnd_max_volume";
    public static final String APP_LOCK_ENABLED = "app_lock_enabled";
    public static final String APP_LOCK_UNLOCKED_UNTIL_SCREEN_OFF = "app_lock_unlocked_until_screen_off";
    public static final String LAST_UNPLUG_PCT = "last_unplug_pct";
    public static final String LAST_UNPLUG_TIME = "last_unplug_time";
    public static final String RISING_VOLUME = "rising_volume";
    public static final String FLASHLIGHT_ENABLED = "flashlight_enabled";
    public static final String AUTO_STOP_SECONDS = "auto_stop_seconds";
    public static final String SNOOZE_MINUTES = "snooze_minutes";
    public static final String QUIET_HOURS_ENABLED = "quiet_hours_enabled";
    public static final String QUIET_START_HOUR = "quiet_start_hour";
    public static final String QUIET_END_HOUR = "quiet_end_hour";
    public static final String VOICE_ANNOUNCE_ENABLED = "voice_announce_enabled";
    public static final String PLUG_VOICE_ENABLED = "plug_voice_enabled";
    public static final String TTS_VOICE_NAME = "tts_voice_name";
    public static final String TTS_SPEED_PCT = "tts_speed_pct";
    public static final String TTS_PITCH_PCT = "tts_pitch_pct";
    public static final String FORCE_SPEAKER_ENABLED = "force_speaker_enabled";
    public static final String ALARM_RINGTONE_URI = "alarm_ringtone_uri";
    public static final String AUTO_OPEN_ON_PLUG = "auto_open_on_plug";
    public static final String AUTO_OPEN_MODE = "auto_open_mode"; // 0=Lock-Screen Only (Default), 1=Always, 2=Background Only
    public static final String MEDIA_AUDIO_MODE = "media_audio_mode"; // 0=Audio Ducking (Default), 1=Silent Notif Only, 2=Speak Normally
    public static final String SILENT_RESPECT_GENERAL_ALERTS = "silent_respect_general_alerts";
    public static final String SESSION_MUTED = "session_muted";
    public static final String TEST_SAFE_VOLUME = "test_safe_volume";
    public static final String MOTION_GRACE_SECONDS = "motion_grace_seconds";
    public static final String SLIDER_LOCK_MODE = "slider_lock_mode"; // 0=Home Target Only (Default), 1=All Sliders, 2=Off
    public static final String INTRUDER_WRONG_LIMIT = "intruder_wrong_limit"; // 1, 2, or 3
    public static final String INTRUDER_AUTO_CLEAN_DAYS = "intruder_auto_clean_days"; // 7, 30, or 0 (Never)
    public static final String APP_LOCK_TIMEOUT_MODE = "app_lock_timeout_mode"; // 0=Device Lock Only, 1=Immediate, 2=1m, 3=5m
    public static final String APP_LOCK_LAST_BG_MS = "app_lock_last_bg_ms";
    public static final String DISMISS_PERM_UNTIL = "dismiss_perm_until";
    public static final String ACTIVE_PROFILE_PRESET = "active_profile_preset"; // 0=Custom, 1=Home, 2=Public, 3=Night
    public static final String AUTO_CLOSE_ON_UNPLUG = "auto_close_on_unplug";
    public static final String APP_LANG = "app_lang";
    public static final String DARK_MODE = "dark_mode";
    public static final String THEME_MODE = "theme_mode"; // 0=System, 1=Light, 2=Dark
    public static final String DYNAMIC_COLOR_ENABLED = "dynamic_color_enabled";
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
        if (!p.contains(REPEAT_REMINDER_ENABLED)) e.putBoolean(REPEAT_REMINDER_ENABLED, true);
        if (!p.contains(REPEAT_INTERVAL_MIN)) e.putInt(REPEAT_INTERVAL_MIN, 3);
        if (!p.contains(OVERRIDE_SILENT_MODE)) e.putBoolean(OVERRIDE_SILENT_MODE, true);
        if (!p.contains(SILENT_DURING_CALL)) e.putBoolean(SILENT_DURING_CALL, true);
        if (!p.contains(COOLDOWN_ALERT_ENABLED)) e.putBoolean(COOLDOWN_ALERT_ENABLED, true);
        if (!p.contains(SLOW_CHARGER_ALERT)) e.putBoolean(SLOW_CHARGER_ALERT, true);
        if (!p.contains(CUSTOM_ALERTS_ENABLED)) e.putBoolean(CUSTOM_ALERTS_ENABLED, true);
        if (!p.contains(CUSTOM_ALERTS)) e.putString(CUSTOM_ALERTS, "50,90");
        if (!p.contains(LOW_BATTERY_ENABLED)) e.putBoolean(LOW_BATTERY_ENABLED, true);
        if (!p.contains(LOW_BATTERY_PERCENT)) e.putInt(LOW_BATTERY_PERCENT, 15);
        if (!p.contains(STANDBY_DRAIN_ENABLED)) e.putBoolean(STANDBY_DRAIN_ENABLED, true);
        if (!p.contains(AUTO_BG_CLEAN_ENABLED)) e.putBoolean(AUTO_BG_CLEAN_ENABLED, true);
        if (!p.contains(FAST_CHARGE_DETECTOR_ENABLED)) e.putBoolean(FAST_CHARGE_DETECTOR_ENABLED, true);
        if (!p.contains(SCHEDULER_ENABLED)) e.putBoolean(SCHEDULER_ENABLED, false);
        if (!p.contains(SCHED_START_HOUR)) e.putInt(SCHED_START_HOUR, 22);
        if (!p.contains(SCHED_END_HOUR)) e.putInt(SCHED_END_HOUR, 7);
        if (!p.contains(SCHED_TARGET_PERCENT)) e.putInt(SCHED_TARGET_PERCENT, 80);
        if (!p.contains(TEMP_WARNING_ENABLED)) e.putBoolean(TEMP_WARNING_ENABLED, true);
        if (!p.contains(TEMP_WARNING_LEVEL)) e.putInt(TEMP_WARNING_LEVEL, 45);
        if (!p.contains(ANTITHEFT_ENABLED)) e.putBoolean(ANTITHEFT_ENABLED, false);
        if (!p.contains(MOTION_ALARM_ENABLED)) e.putBoolean(MOTION_ALARM_ENABLED, false);
        if (!p.contains(SMART_NIGHT_LIMIT)) e.putBoolean(SMART_NIGHT_LIMIT, false);
        if (!p.contains(ANTITHEFT_PIN)) e.putString(ANTITHEFT_PIN, "1234");
        if (!p.contains(INTRUDER_SELFIE_ENABLED)) e.putBoolean(INTRUDER_SELFIE_ENABLED, false);
        if (!p.contains(USE_DEVICE_LOCK)) e.putBoolean(USE_DEVICE_LOCK, true);
        if (!p.contains(CUSTOM_ALERT_MODE)) e.putInt(CUSTOM_ALERT_MODE, 0);
        if (!p.contains(ANTITHEFT_GRACE_SECONDS)) e.putInt(ANTITHEFT_GRACE_SECONDS, 10);
        if (!p.contains(GUARD_ONLY_WHEN_LOCKED)) e.putBoolean(GUARD_ONLY_WHEN_LOCKED, true);
        if (!p.contains(AUTO_DISARM_ON_TARGET)) e.putBoolean(AUTO_DISARM_ON_TARGET, true);
        if (!p.contains(PUBLIC_GUARD_ACTIVE)) e.putBoolean(PUBLIC_GUARD_ACTIVE, false);
        if (!p.contains(SECURITY_DISARMED_SESSION)) e.putBoolean(SECURITY_DISARMED_SESSION, false);
        if (!p.contains(MOTION_SENSITIVITY)) e.putInt(MOTION_SENSITIVITY, 1);
        if (!p.contains(MOTION_DELAY_SECONDS)) e.putInt(MOTION_DELAY_SECONDS, 5);
        if (!p.contains(DEVELOPER_OPTIONS_ENABLED)) e.putBoolean(DEVELOPER_OPTIONS_ENABLED, false);
        if (!p.contains(USER_NAME)) e.putString(USER_NAME, "");
        if (!p.contains(USER_SALUTATION_MODE)) e.putInt(USER_SALUTATION_MODE, 0);
        if (!p.contains(GUIDED_MODE_ENABLED)) e.putBoolean(GUIDED_MODE_ENABLED, false);
        if (!p.contains(PROFILE_PERSONAL_VOICE)) e.putBoolean(PROFILE_PERSONAL_VOICE, true);
        if (!p.contains(CUSTOM_PLUG_GREETING)) e.putString(CUSTOM_PLUG_GREETING, "");
        if (!p.contains(CUSTOM_UNPLUG_GREETING)) e.putString(CUSTOM_UNPLUG_GREETING, "");
        if (!p.contains(THEME_PALETTE)) e.putInt(THEME_PALETTE, 0);
        if (!p.contains(AMOLED_DARK_MODE)) e.putBoolean(AMOLED_DARK_MODE, false);
        if (!p.contains(ALARM_VOLUME)) e.putInt(ALARM_VOLUME, 100);
        if (!p.contains(VOICE_VOLUME)) e.putInt(VOICE_VOLUME, 100);
        if (!p.contains(QUIET_AUTO_SYNC_DND)) e.putBoolean(QUIET_AUTO_SYNC_DND, true);
        if (!p.contains(LOCKSCREEN_WIDGET_ENABLED)) e.putBoolean(LOCKSCREEN_WIDGET_ENABLED, true);
        if (!p.contains(DND_MAX_VOLUME)) e.putInt(DND_MAX_VOLUME, 25);
        if (!p.contains(APP_LOCK_ENABLED)) e.putBoolean(APP_LOCK_ENABLED, false);
        if (!p.contains(RISING_VOLUME)) e.putBoolean(RISING_VOLUME, true);
        if (!p.contains(FLASHLIGHT_ENABLED)) e.putBoolean(FLASHLIGHT_ENABLED, false);
        if (!p.contains(AUTO_STOP_SECONDS)) e.putInt(AUTO_STOP_SECONDS, 120);
        if (!p.contains(SNOOZE_MINUTES)) e.putInt(SNOOZE_MINUTES, 5);
        if (!p.contains(QUIET_HOURS_ENABLED)) e.putBoolean(QUIET_HOURS_ENABLED, false);
        if (!p.contains(QUIET_START_HOUR)) e.putInt(QUIET_START_HOUR, 23);
        if (!p.contains(QUIET_END_HOUR)) e.putInt(QUIET_END_HOUR, 7);
        if (!p.contains(VOICE_ANNOUNCE_ENABLED)) e.putBoolean(VOICE_ANNOUNCE_ENABLED, true);
        if (!p.contains(PLUG_VOICE_ENABLED)) e.putBoolean(PLUG_VOICE_ENABLED, true);
        if (!p.contains(TTS_VOICE_NAME)) e.putString(TTS_VOICE_NAME, "");
        if (!p.contains(TTS_SPEED_PCT)) e.putInt(TTS_SPEED_PCT, 100);
        if (!p.contains(TTS_PITCH_PCT)) e.putInt(TTS_PITCH_PCT, 100);
        if (!p.contains(FORCE_SPEAKER_ENABLED)) e.putBoolean(FORCE_SPEAKER_ENABLED, true);
        if (!p.contains(ALARM_RINGTONE_URI)) e.putString(ALARM_RINGTONE_URI, "");
        if (!p.contains(AUTO_OPEN_ON_PLUG)) e.putBoolean(AUTO_OPEN_ON_PLUG, true);
        if (!p.contains(AUTO_OPEN_MODE)) e.putInt(AUTO_OPEN_MODE, p.getBoolean(AUTO_OPEN_ON_PLUG, true) ? 0 : 2);
        if (!p.contains(MEDIA_AUDIO_MODE)) e.putInt(MEDIA_AUDIO_MODE, 0);
        if (!p.contains(SILENT_RESPECT_GENERAL_ALERTS)) e.putBoolean(SILENT_RESPECT_GENERAL_ALERTS, true);
        if (!p.contains(SESSION_MUTED)) e.putBoolean(SESSION_MUTED, false);
        if (!p.contains(TEST_SAFE_VOLUME)) e.putBoolean(TEST_SAFE_VOLUME, true);
        if (!p.contains(MOTION_GRACE_SECONDS)) e.putInt(MOTION_GRACE_SECONDS, 3);
        if (!p.contains(SLIDER_LOCK_MODE)) e.putInt(SLIDER_LOCK_MODE, 0);
        if (!p.contains(INTRUDER_WRONG_LIMIT)) e.putInt(INTRUDER_WRONG_LIMIT, 2);
        if (!p.contains(INTRUDER_AUTO_CLEAN_DAYS)) e.putInt(INTRUDER_AUTO_CLEAN_DAYS, 30);
        if (!p.contains(APP_LOCK_TIMEOUT_MODE)) e.putInt(APP_LOCK_TIMEOUT_MODE, 0);
        if (!p.contains(ACTIVE_PROFILE_PRESET)) e.putInt(ACTIVE_PROFILE_PRESET, 0);
        if (!p.contains(AUTO_CLOSE_ON_UNPLUG)) e.putBoolean(AUTO_CLOSE_ON_UNPLUG, true);
        if (!p.contains(APP_LANG)) e.putString(APP_LANG, "hi");
        if (!p.contains(DARK_MODE)) e.putBoolean(DARK_MODE, true);
        if (!p.contains(DYNAMIC_COLOR_ENABLED)) e.putBoolean(DYNAMIC_COLOR_ENABLED, true);
        e.apply();
    }

    public static String formatUserGreeting(Context c) {
        try {
            SharedPreferences p = get(c);
            if (!p.getBoolean(PROFILE_PERSONAL_VOICE, true)) return "";
            String raw = p.getString(USER_NAME, "");
            String name = raw == null ? "" : raw.trim();
            int mode = p.getInt(USER_SALUTATION_MODE, 0);
            boolean hi = isHindi(c);
            if (name.isEmpty()) {
                if (mode == 1) return hi ? "सर" : "Sir";
                if (mode == 2) return hi ? "मैडम" : "Ma'am";
                return "";
            }
            if (mode == 1) return hi ? (name + " सर") : ("Sir " + name);
            if (mode == 2) return hi ? (name + " मैडम") : ("Ma'am " + name);
            if (mode == 3) return name;
            return hi ? (name + " जी") : name;
        } catch (Exception e) { return ""; }
    }

    public static boolean isDndSyncedQuiet(Context c) {
        try {
            return get(c).getBoolean(QUIET_AUTO_SYNC_DND, true) && isSystemDndOrSleepActive(c);
        } catch (Exception e) { return false; }
    }

    public static float getDndMaxVolumeFloat(Context c) {
        try {
            int v = get(c).getInt(DND_MAX_VOLUME, 25);
            return Math.max(0.05f, Math.min(0.60f, v / 100f));
        } catch (Exception e) { return 0.25f; }
    }

    public static float getEffectiveAlarmVolumeFloat(Context c) {
        float base = getAlarmVolumeFloat(c);
        return isDndSyncedQuiet(c) ? Math.min(base, getDndMaxVolumeFloat(c)) : base;
    }

    public static float getEffectiveVoiceVolumeFloat(Context c) {
        float base = getVoiceVolumeFloat(c);
        return isDndSyncedQuiet(c) ? Math.min(base, getDndMaxVolumeFloat(c)) : base;
    }

    public static float getAlarmVolumeFloat(Context c) {
        try {
            int v = get(c).getInt(ALARM_VOLUME, 100);
            return Math.max(0.1f, Math.min(1.0f, v / 100f));
        } catch (Exception e) { return 1.0f; }
    }

    public static float getVoiceVolumeFloat(Context c) {
        try {
            int v = get(c).getInt(VOICE_VOLUME, 100);
            return Math.max(0.1f, Math.min(1.0f, v / 100f));
        } catch (Exception e) { return 1.0f; }
    }

    public static boolean isHindi(Context c) {
        return "hi".equals(get(c).getString(APP_LANG, "hi"));
    }

    public static boolean shouldSuppressSecurityAfterTarget(Context c) {
        if (c == null) return false;
        SharedPreferences p = get(c);
        if (!p.getBoolean(AUTO_DISARM_ON_TARGET, true)) return false;
        if (p.getBoolean(PUBLIC_GUARD_ACTIVE, false)) return false;
        return p.getBoolean(SECURITY_DISARMED_SESSION, false);
    }

    public static boolean isDeviceLocked(Context c) {
        try {
            KeyguardManager km = (KeyguardManager) c.getSystemService(Context.KEYGUARD_SERVICE);
            return km != null && km.isKeyguardLocked();
        } catch (Exception e) { return false; }
    }

    public static int getThemeMode(Context c) {
        if (c == null) return 0;
        SharedPreferences p = get(c);
        if (p.contains(THEME_MODE)) {
            int m = p.getInt(THEME_MODE, 0);
            return (m >= 0 && m <= 2) ? m : 0;
        }
        return p.getBoolean(DARK_MODE, true) ? 2 : 1;
    }

    public static void setThemeMode(Context c, int mode) {
        if (c == null) return;
        int safe = (mode < 0 || mode > 2) ? 0 : mode;
        SharedPreferences.Editor e = get(c).edit().putInt(THEME_MODE, safe);
        if (safe == 1) e.putBoolean(DARK_MODE, false);
        else if (safe == 2) e.putBoolean(DARK_MODE, true);
        e.apply();
    }

    public static boolean isDark(Context c) {
        if (c == null) return true;
        int m = getThemeMode(c);
        if (m == 1) return false;
        if (m == 2) return true;
        try {
            int nightFlags = c.getResources().getConfiguration().uiMode
                    & android.content.res.Configuration.UI_MODE_NIGHT_MASK;
            return nightFlags == android.content.res.Configuration.UI_MODE_NIGHT_YES;
        } catch (Exception e) {
            return get(c).getBoolean(DARK_MODE, true);
        }
    }

    public static boolean isSystemDndOrSleepActive(Context c) {
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                NotificationManager nm = (NotificationManager) c.getApplicationContext()
                        .getSystemService(Context.NOTIFICATION_SERVICE);
                if (nm != null) {
                    int filter = nm.getCurrentInterruptionFilter();
                    if (filter == NotificationManager.INTERRUPTION_FILTER_PRIORITY
                            || filter == NotificationManager.INTERRUPTION_FILTER_NONE
                            || filter == NotificationManager.INTERRUPTION_FILTER_ALARMS) {
                        return true;
                    }
                }
            }
        } catch (Throwable ignored) {}
        return false;
    }

    public static final String ALERT_MODE_PREFIX = "alert_mode_";
    public static final int ALERT_MODE_BOTH = 0;
    public static final int ALERT_MODE_ALARM_ONLY = 1;
    public static final int ALERT_MODE_TTS_ONLY = 2;

    public static String normalizeAlertType(String type) {
        if (type == null || type.isEmpty() || "target".equals(type)) return "charge";
        return type;
    }

    public static int getAlertMode(Context c, String type) {
        if (c == null) return ALERT_MODE_BOTH;
        String norm = normalizeAlertType(type);
        int v = get(c).getInt(ALERT_MODE_PREFIX + norm, ALERT_MODE_BOTH);
        if (v < 0 || v > 2) return ALERT_MODE_BOTH;
        return v;
    }

    public static void setAlertMode(Context c, String type, int mode) {
        if (c == null) return;
        String norm = normalizeAlertType(type);
        int safe = (mode < 0 || mode > 2) ? ALERT_MODE_BOTH : mode;
        get(c).edit().putInt(ALERT_MODE_PREFIX + norm, safe).apply();
    }

    public static String alertModeLabel(Context c, int mode) {
        boolean hi = isHindi(c);
        if (mode == ALERT_MODE_ALARM_ONLY) return hi ? "केवल अलार्म" : "Alarm Only";
        if (mode == ALERT_MODE_TTS_ONLY) return hi ? "केवल TTS" : "TTS Only";
        return hi ? "दोनों (अलार्म + TTS)" : "Both (Alarm + TTS)";
    }

    public static boolean shouldAutoOpenNow(Context c) {
        if (c == null) return false;
        SharedPreferences p = get(c);
        int mode = p.getInt(AUTO_OPEN_MODE, p.getBoolean(AUTO_OPEN_ON_PLUG, true) ? 0 : 2);
        if (mode == 2) return false; // Background monitor only
        if (mode == 0) return isDeviceLocked(c); // Lock-screen only (Smart Default)
        return true; // Always open
    }

    public static boolean isMediaPlaying(Context c) {
        if (c == null) return false;
        try {
            android.media.AudioManager am = (android.media.AudioManager) c.getApplicationContext()
                    .getSystemService(Context.AUDIO_SERVICE);
            return am != null && am.isMusicActive();
        } catch (Throwable ignored) {
            return false;
        }
    }

    public static boolean isGeneralAlertSilencedByRinger(Context c) {
        if (c == null) return false;
        if (!get(c).getBoolean(SILENT_RESPECT_GENERAL_ALERTS, true)) return false;
        try {
            android.media.AudioManager am = (android.media.AudioManager) c.getApplicationContext()
                    .getSystemService(Context.AUDIO_SERVICE);
            return am != null && am.getRingerMode() != android.media.AudioManager.RINGER_MODE_NORMAL;
        } catch (Throwable ignored) {
            return false;
        }
    }

    public static boolean shouldSilenceForCall(Context c) {
        if (c == null) return false;
        return get(c).getBoolean(SILENT_DURING_CALL, true) && DeviceCompat.isInActiveCall(c);
    }

    public static boolean isQuietNow(Context c) {
        SharedPreferences p = get(c);
        if (p.getBoolean(QUIET_AUTO_SYNC_DND, true) && isSystemDndOrSleepActive(c)) {
            return true;
        }
        if (!p.getBoolean(QUIET_HOURS_ENABLED, false)) return false;
        return isHourInRange(p.getInt(QUIET_START_HOUR, 23), p.getInt(QUIET_END_HOUR, 7));
    }

    public static boolean isInScheduleWindow(Context c) {
        SharedPreferences p = get(c);
        if (!p.getBoolean(SCHEDULER_ENABLED, false)) return false;
        return isHourInRange(p.getInt(SCHED_START_HOUR, 22), p.getInt(SCHED_END_HOUR, 7));
    }

    public static int effectiveTargetPercent(Context c) {
        SharedPreferences p = get(c);
        if (isInScheduleWindow(c)) {
            if (p.getBoolean(SCHED_WEEKDAYS_ONLY, false)) {
                int dow = Calendar.getInstance().get(Calendar.DAY_OF_WEEK);
                if (dow == Calendar.SATURDAY || dow == Calendar.SUNDAY) {
                    return p.getInt(TARGET_PERCENT, 80);
                }
            }
            return p.getInt(SCHED_TARGET_PERCENT, 80);
        }
        return p.getInt(TARGET_PERCENT, 80);
    }

    public static boolean isNightNow() {
        return isHourInRange(22, 7);
    }

    private static boolean isHourInRange(int start, int end) {
        int hour = Calendar.getInstance().get(Calendar.HOUR_OF_DAY);
        if (start > end) return hour >= start || hour < end;
        if (start == end) return true;
        return hour >= start && hour < end;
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
            case 1: return new long[]{0, 200, 150, 200, 150, 200, 300, 600, 150, 600, 150, 600};
            case 2: return new long[]{0, 300, 600, 300, 600};
            case 3: return new long[]{0, 150, 100, 150, 100, 150, 100};
            default: return new long[]{0, 600, 300, 600, 300, 900};
        }
    }
}
