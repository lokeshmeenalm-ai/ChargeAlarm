#!/usr/bin/env bash
set -euo pipefail

echo "=== Applying ChargeAlarm v26.1 (Principal Deep Audit, Pipeline Fixes, Zero-Emoji Polish & Public Guard Quick Tile) ==="

python3 - << 'PYEOF'
import os, re

# ------------------------------------------------------------------
# 1. BatteryInfo.java — Smart uA/mA normalization + CURRENT_AVERAGE fallback
#    + Dock plug support + zero emojis in speedLabel()
# ------------------------------------------------------------------
bi_path = "app/src/main/java/com/chargealarm/app/BatteryInfo.java"
with open(bi_path, "r", encoding="utf-8") as f:
    bi = f.read()

old_curr = """                int rawCurr = bm.getIntProperty(BatteryManager.BATTERY_PROPERTY_CURRENT_NOW);
                if (rawCurr != Integer.MIN_VALUE) {
                    b.currentNowMa = Math.abs(rawCurr / 1000);
                }"""
new_curr = """                int rawCurr = bm.getIntProperty(BatteryManager.BATTERY_PROPERTY_CURRENT_NOW);
                if (rawCurr == Integer.MIN_VALUE || rawCurr == 0) {
                    rawCurr = bm.getIntProperty(BatteryManager.BATTERY_PROPERTY_CURRENT_AVERAGE);
                }
                if (rawCurr != Integer.MIN_VALUE && rawCurr != 0) {
                    int absCurr = Math.abs(rawCurr);
                    b.currentNowMa = (absCurr >= 15000) ? (absCurr / 1000) : absCurr;
                }"""
assert old_curr in bi, "BatteryInfo current anchor not found"
bi = bi.replace(old_curr, new_curr, 1)

old_plug = """        if (plugged == BatteryManager.BATTERY_PLUGGED_WIRELESS) return "Wireless";
        return "Unplugged";"""
new_plug = """        if (plugged == BatteryManager.BATTERY_PLUGGED_WIRELESS) return "Wireless";
        if (android.os.Build.VERSION.SDK_INT >= 33 && plugged == BatteryManager.BATTERY_PLUGGED_DOCK) return "Dock";
        return "Unplugged";"""
assert old_plug in bi, "BatteryInfo plugText anchor not found"
bi = bi.replace(old_plug, new_plug, 1)

bi = bi.replace('"⚡ Super Fast"', '"Super Fast"').replace('"⚡ Fast Charge"', '"Fast Charge"')
with open(bi_path, "w", encoding="utf-8") as f:
    f.write(bi)
print("OK: BatteryInfo.java hardened (uA/mA normalization + Dock + zero emojis)")

# ------------------------------------------------------------------
# 2. ChargeAlarmApp.java — Stop VoiceGuideManager on SCREEN_OFF & USER_PRESENT
#    + Bump crash header to v26.1
# ------------------------------------------------------------------
app_path = "app/src/main/java/com/chargealarm/app/ChargeAlarmApp.java"
with open(app_path, "r", encoding="utf-8") as f:
    app_src = f.read()

old_app_off = """                            VoiceAnnouncer.stopSpeaking();
                        } catch (Throwable ignored) {}
                    } else if (Intent.ACTION_USER_PRESENT.equals(act)) {
                        try {
                            VoiceAnnouncer.stopSpeaking();"""
new_app_off = """                            VoiceAnnouncer.stopSpeaking();
                            VoiceGuideManager.stop();
                        } catch (Throwable ignored) {}
                    } else if (Intent.ACTION_USER_PRESENT.equals(act)) {
                        try {
                            VoiceAnnouncer.stopSpeaking();
                            VoiceGuideManager.stop();"""
assert old_app_off in app_src, "ChargeAlarmApp screenOff/userPresent anchor not found"
app_src = app_src.replace(old_app_off, new_app_off, 1)
app_src = app_src.replace('pw.println("ChargeAlarm v26.0 Crash Report");', 'pw.println("ChargeAlarm v26.1 Crash Report");')
with open(app_path, "w", encoding="utf-8") as f:
    f.write(app_src)
print("OK: ChargeAlarmApp.java hardened")

# ------------------------------------------------------------------
# 3. PowerReceiver.java, BootReceiver.java, ChargerTriggerJobService.java, SnoozeReceiver.java
# ------------------------------------------------------------------
pr_path = "app/src/main/java/com/chargealarm/app/PowerReceiver.java"
with open(pr_path, "r", encoding="utf-8") as f:
    pr = f.read()
pr = pr.replace(
    "            ContextCompat.startForegroundService(context, s);",
    "            try { ContextCompat.startForegroundService(context, s); } catch (Throwable ignored) {}"
)
pr = pr.replace(
    "                ContextCompat.startForegroundService(context, s);",
    "                try { ContextCompat.startForegroundService(context, s); } catch (Throwable ignored) {}"
)
with open(pr_path, "w", encoding="utf-8") as f:
    f.write(pr)

br_path = "app/src/main/java/com/chargealarm/app/BootReceiver.java"
with open(br_path, "r", encoding="utf-8") as f:
    br = f.read()
br = br.replace(
    "            ContextCompat.startForegroundService(context, s);",
    "            try { ContextCompat.startForegroundService(context, s); } catch (Throwable ignored) {}"
)
with open(br_path, "w", encoding="utf-8") as f:
    f.write(br)

job_path = "app/src/main/java/com/chargealarm/app/ChargerTriggerJobService.java"
with open(job_path, "r", encoding="utf-8") as f:
    job = f.read()
old_job_start = """            // Start Foreground Monitoring Service immediately
            Intent s = new Intent(this, BatteryMonitorService.class);"""
new_job_start = """            // Reset per-session flags (matches PowerReceiver so Auto-Disarm re-arms on plug-in)
            Prefs.get(this).edit()
                    .putBoolean(Prefs.LOW_BATTERY_ALERTED, false)
                    .putInt(Prefs.LAST_STANDBY_PCT, -1)
                    .putBoolean(Prefs.SECURITY_DISARMED_SESSION, false)
                    .apply();

            // Start Foreground Monitoring Service immediately
            Intent s = new Intent(this, BatteryMonitorService.class);"""
assert old_job_start in job, "ChargerTriggerJobService anchor not found"
job = job.replace(old_job_start, new_job_start, 1)
job = job.replace(
    "            ContextCompat.startForegroundService(this, s);",
    "            try { ContextCompat.startForegroundService(this, s); } catch (Throwable ignored) {}"
)
with open(job_path, "w", encoding="utf-8") as f:
    f.write(job)

snooze_path = "app/src/main/java/com/chargealarm/app/SnoozeReceiver.java"
snooze_code = """package com.chargealarm.app;

import android.content.BroadcastReceiver;
import android.content.Context;
import android.content.Intent;

public class SnoozeReceiver extends BroadcastReceiver {
    @Override
    public void onReceive(Context context, Intent intent) {
        if (context == null || intent == null) return;
        try {
            Prefs.ensureDefaults(context);
            String type = intent.getStringExtra("type");
            if (type == null) type = "charge";
            int pct = intent.getIntExtra("percent", 100);

            if (!"test".equals(type) && Prefs.shouldSilenceForCall(context)) return;

            boolean isChargeType = "charge".equals(type) || "full".equals(type)
                    || "over".equals(type) || "milestone".equals(type) || "night_limit".equals(type);
            if (isChargeType && !BatteryInfo.read(context).charging) return;

            Intent a = new Intent(context, AlarmActivity.class);
            a.putExtra("percent", pct);
            a.putExtra("type", type);
            a.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK);
            try {
                context.startActivity(a);
            } catch (Exception e) {
                VoiceAnnouncer.speakOnce(context, VoiceAnnouncer.alarmSpokenText(context, type, pct));
            }
        } catch (Throwable ignored) {}
    }
}
"""
with open(snooze_path, "w", encoding="utf-8") as f:
    f.write(snooze_code)
print("OK: PowerReceiver, BootReceiver, ChargerTriggerJobService & SnoozeReceiver hardened")

# ------------------------------------------------------------------
# 4. VoiceAnnouncer.java — Async session token (zero stale TTS after stop),
#    fix double-greeting on "low", complete English strings + etaTarget
# ------------------------------------------------------------------
va_path = "app/src/main/java/com/chargealarm/app/VoiceAnnouncer.java"
with open(va_path, "r", encoding="utf-8") as f:
    va = f.read()

old_va_stop = """    private static volatile TextToSpeech activeEngine;
    private static final Handler activeHandler = new Handler(Looper.getMainLooper());

    public static void stopSpeaking() {
        try { activeHandler.removeCallbacksAndMessages(null); } catch (Exception ignored) {}
        TextToSpeech eng = activeEngine;"""
new_va_stop = """    private static volatile TextToSpeech activeEngine;
    private static volatile long speakSessionId = 0L;
    private static final Handler activeHandler = new Handler(Looper.getMainLooper());

    public static void stopSpeaking() {
        speakSessionId++;
        try { activeHandler.removeCallbacksAndMessages(null); } catch (Exception ignored) {}
        TextToSpeech eng = activeEngine;"""
assert old_va_stop in va, "VoiceAnnouncer stopSpeaking anchor not found"
va = va.replace(old_va_stop, new_va_stop, 1)

old_va_init = """        stopSpeaking();
        final Context appCtx = context.getApplicationContext();
        final TextToSpeech[] holder = new TextToSpeech[1];

        holder[0] = new TextToSpeech(appCtx, status -> {
            TextToSpeech engine = holder[0];
            if (status == TextToSpeech.SUCCESS && engine != null) {"""
new_va_init = """        stopSpeaking();
        final long mySession = ++speakSessionId;
        final Context appCtx = context.getApplicationContext();
        final TextToSpeech[] holder = new TextToSpeech[1];

        holder[0] = new TextToSpeech(appCtx, status -> {
            TextToSpeech engine = holder[0];
            if (mySession != speakSessionId) {
                safeShutdown(engine);
                return;
            }
            if (status == TextToSpeech.SUCCESS && engine != null) {"""
assert old_va_init in va, "VoiceAnnouncer speakForce anchor not found"
va = va.replace(old_va_init, new_va_init, 1)

old_va_conn_en = """        String base = "Hello, your charger is connected. Charging has started.";
        if (etaFull > 0) base += " Estimated time to full charge is about " + etaFull + " minutes.";
        return base;"""
new_va_conn_en = """        String base = "Hello, your charger is connected. Charging has started.";
        if (etaTarget > 0) base += " Estimated time to " + targetPct + " percent is about " + etaTarget + " minutes.";
        else if (etaFull > 0) base += " Estimated time to full charge is about " + etaFull + " minutes.";
        return base;"""
assert old_va_conn_en in va, "VoiceAnnouncer connectedTextBody EN anchor not found"
va = va.replace(old_va_conn_en, new_va_conn_en, 1)

old_va_bodies = """                case "low": return lowBatteryText(c, value);
                case "test": return testVoiceSample(c);
                default: return "बैटरी आपके निर्धारित स्तर, " + value + " प्रतिशत तक पहुँच गई है। कृपया चार्ज बंद कर दें।";
            }
        }
        switch (type) {
            case "full": return "Attention please, your battery is full. Please unplug the charger to stay safe.";
            case "temp": return "Attention please, your battery is getting warm. Please check your phone.";
            case "theft": return "Alert! Your charger has been unplugged.";
            case "motion": return "Alert! Someone moved your phone while charging.";
            case "low": return lowBatteryText(c, value);
            default: return "Battery reached your target level of " + value + " percent. Please turn off charging.";
        }"""
new_va_bodies = """                case "low": return "कृपया ध्यान दें, बैटरी कम होकर " + value + " प्रतिशत रह गई है, कृपया फोन को चार्ज पर लगा लें।";
                case "test": return testVoiceSample(c);
                default: return "बैटरी आपके निर्धारित स्तर, " + value + " प्रतिशत तक पहुँच गई है। कृपया चार्ज बंद कर दें।";
            }
        }
        switch (type) {
            case "full": return "Attention please, your battery is full. Please unplug the charger to stay safe.";
            case "over": return "Attention please, your battery is overcharging past " + value + " percent. Please unplug the charger.";
            case "temp": return "Attention please, your battery is getting warm. Please check your phone.";
            case "theft": return "Alert! Your charger has been unplugged.";
            case "motion": return "Alert! Someone moved your phone while charging.";
            case "night_limit": return "Attention please, smart night charging limit of " + value + " percent reached. Please turn off charging.";
            case "milestone": return "Battery reached your custom alert level of " + value + " percent.";
            case "low": return "Attention please, battery has dropped to " + value + " percent. Please connect your charger.";
            case "test": return testVoiceSample(c);
            default: return "Battery reached your target level of " + value + " percent. Please turn off charging.";
        }"""
assert old_va_bodies in va, "VoiceAnnouncer alarmSpokenBody anchor not found"
va = va.replace(old_va_bodies, new_va_bodies, 1)

with open(va_path, "w", encoding="utf-8") as f:
    f.write(va)
print("OK: VoiceAnnouncer.java hardened (session token, no double-greeting, complete EN)")

# ------------------------------------------------------------------
# 5. AlarmActivity.java — Safe ringtone fallback, null guards, ducking flag,
#    async TTS cancel guard, log wrong_pin to ChargeHistoryStore, zero emojis
# ------------------------------------------------------------------
aa_path = "app/src/main/java/com/chargealarm/app/AlarmActivity.java"
with open(aa_path, "r", encoding="utf-8") as f:
    aa = f.read()

aa = aa.replace("    private float volume = 0.15f;", "    private float volume = 0.15f;\n    private volatile boolean ttsDucking = false;")
aa = aa.replace(
    'badge.setText("temp".equals(type) ? (value + "°C") : ("motion".equals(type) ? "⚠" : (value + "%")));',
    'badge.setText("temp".equals(type) ? (value + "°C") : ("motion".equals(type) ? "!" : (value + "%")));'
)
aa = aa.replace(
    'bioBtn.setText(hi ? "🔓 फोन लॉक से अनलॉक करें (फिंगरप्रिंट / फेस / PIN)"\n                        : "🔓 Unlock with Phone Lock (Fingerprint / Face / PIN)");',
    'bioBtn.setText(hi ? "फोन लॉक से अनलॉक करें (फिंगरप्रिंट / फेस / PIN)"\n                        : "Unlock with Phone Lock (Fingerprint / Face / PIN)");\n                bioBtn.setIconResource(R.drawable.ic_ui_unlock);\n                bioBtn.setIconTint(ColorStateList.valueOf(0xFFFFFFFF));'
)

old_wrong_pin = """                IntruderSelfieManager.captureSilently(this, "गलत PIN प्रयास", "Wrong PIN attempt");"""
new_wrong_pin = """                try { new ChargeHistoryStore(this).addSecurityAlert("wrong_pin", BatteryInfo.read(this).percent); } catch (Exception ignored) {}
                IntruderSelfieManager.captureSilently(this, "गलत PIN प्रयास", "Wrong PIN attempt");"""
assert old_wrong_pin in aa, "AlarmActivity wrong_pin anchor not found"
aa = aa.replace(old_wrong_pin, new_wrong_pin, 1)

old_aa_tts = """        tts = new TextToSpeech(getApplicationContext(), status -> {
            if (status == TextToSpeech.SUCCESS && tts != null) {"""
new_aa_tts = """        tts = new TextToSpeech(getApplicationContext(), status -> {
            if (isFinishing() || isDestroyed()) {
                try { if (tts != null) { tts.stop(); tts.shutdown(); tts = null; } } catch (Exception ignored) {}
                return;
            }
            if (status == TextToSpeech.SUCCESS && tts != null) {"""
assert old_aa_tts in aa, "AlarmActivity tts init anchor not found"
aa = aa.replace(old_aa_tts, new_aa_tts, 1)

old_aa_duck = """                            @Override public void onStart(String utteranceId) {
                                try { if (player != null) player.setVolume(volume * 0.28f, volume * 0.28f); } catch (Exception ignored) {}
                            }
                            @Override public void onDone(String utteranceId) {
                                try { if (player != null) player.setVolume(volume, volume); } catch (Exception ignored) {}
                            }
                            @Override public void onError(String utteranceId) {
                                try { if (player != null) player.setVolume(volume, volume); } catch (Exception ignored) {}
                            }"""
new_aa_duck = """                            @Override public void onStart(String utteranceId) {
                                ttsDucking = true;
                                try { if (player != null) player.setVolume(volume * 0.28f, volume * 0.28f); } catch (Exception ignored) {}
                            }
                            @Override public void onDone(String utteranceId) {
                                ttsDucking = false;
                                try { if (player != null) player.setVolume(volume, volume); } catch (Exception ignored) {}
                            }
                            @Override public void onError(String utteranceId) {
                                ttsDucking = false;
                                try { if (player != null) player.setVolume(volume, volume); } catch (Exception ignored) {}
                            }"""
assert old_aa_duck in aa, "AlarmActivity ducking anchor not found"
aa = aa.replace(old_aa_duck, new_aa_duck, 1)

old_aa_player = """            player = new MediaPlayer();
            player.setDataSource(this, uri);"""
new_aa_player = """            player = new MediaPlayer();
            try {
                player.setDataSource(this, uri);
            } catch (Exception uriErr) {
                Uri fallback = RingtoneManager.getDefaultUri(RingtoneManager.TYPE_ALARM);
                if (fallback == null) fallback = RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION);
                if (fallback != null) player.setDataSource(this, fallback);
                else throw uriErr;
            }"""
assert old_aa_player in aa, "AlarmActivity player setDataSource anchor not found"
aa = aa.replace(old_aa_player, new_aa_player, 1)

old_aa_volup = """                    @Override public void run() {
                        volume = Math.min(1f, volume + 0.1f);
                        if (player != null) player.setVolume(volume, volume);
                        if (volume < 1f) handler.postDelayed(this, 2000);
                    }"""
new_aa_volup = """                    @Override public void run() {
                        volume = Math.min(1f, volume + 0.1f);
                        float applied = ttsDucking ? (volume * 0.28f) : volume;
                        try { if (player != null) player.setVolume(applied, applied); } catch (Exception ignored) {}
                        if (volume < 1f) handler.postDelayed(this, 2000);
                    }"""
assert old_aa_volup in aa, "AlarmActivity volumeUp anchor not found"
aa = aa.replace(old_aa_volup, new_aa_volup, 1)

old_aa_vib = """            VibratorManager vm = (VibratorManager) getSystemService(VIBRATOR_MANAGER_SERVICE);
            vibrator = vm.getDefaultVibrator();"""
new_aa_vib = """            VibratorManager vm = (VibratorManager) getSystemService(VIBRATOR_MANAGER_SERVICE);
            vibrator = (vm != null) ? vm.getDefaultVibrator() : null;"""
assert old_aa_vib in aa, "AlarmActivity vibrator anchor not found"
aa = aa.replace(old_aa_vib, new_aa_vib, 1)

old_aa_snooze = """        AlarmManager am = (AlarmManager) getSystemService(Context.ALARM_SERVICE);
        Intent i = new Intent(this, SnoozeReceiver.class);"""
new_aa_snooze = """        AlarmManager am = (AlarmManager) getSystemService(Context.ALARM_SERVICE);
        if (am == null) return;
        Intent i = new Intent(this, SnoozeReceiver.class);"""
assert old_aa_snooze in aa, "AlarmActivity snooze anchor not found"
aa = aa.replace(old_aa_snooze, new_aa_snooze, 1)

with open(aa_path, "w", encoding="utf-8") as f:
    f.write(aa)
print("OK: AlarmActivity.java hardened")

# ------------------------------------------------------------------
# 6. BatteryMonitorService.java — Unified 3-Way Custom Alerts, No Double-Speak
#    on Cooldown, Reset repeatCountFired, No Duplicate 100% Fire, Async TTS
#    Session Token, Dynamic Repeat Sec, Call-Silence Check on Repeat,
#    Ringtone Fallback, API 34+ safeStartForeground, Null-Safe NM, Live Wattage
# ------------------------------------------------------------------
bms_path = "app/src/main/java/com/chargealarm/app/BatteryMonitorService.java"
with open(bms_path, "r", encoding="utf-8") as f:
    bms = f.read()

old_bms_field = "    private final Handler svcAlarmHandler = new Handler(Looper.getMainLooper());"
new_bms_field = """    private final Handler svcAlarmHandler = new Handler(Looper.getMainLooper());
    private volatile long svcAlarmSessionId = 0L;"""
assert old_bms_field in bms, "BMS svcAlarmHandler anchor not found"
bms = bms.replace(old_bms_field, new_bms_field, 1)

old_bms_reset = """        lastRepeatTime = 0;
        sessionStartPct = b.percent;"""
new_bms_reset = """        lastRepeatTime = 0;
        repeatCountFired = 0;
        sessionStartPct = b.percent;"""
assert old_bms_reset in bms, "BMS lastRepeatTime anchor not found"
bms = bms.replace(old_bms_reset, new_bms_reset, 1)

# Add safeStartForeground helper right before stopMonitoring()
old_stop_mon = "    private void stopMonitoring() {"
new_stop_mon = """    private void safeStartForeground(int id, Notification n) {
        try {
            if (Build.VERSION.SDK_INT >= 34) {
                androidx.core.app.ServiceCompat.startForeground(this, id, n,
                        android.content.pm.ServiceInfo.FOREGROUND_SERVICE_TYPE_SPECIAL_USE);
            } else {
                startForeground(id, n);
            }
        } catch (Throwable ignored) {}
    }

    private void stopMonitoring() {"""
assert old_stop_mon in bms, "BMS stopMonitoring anchor not found"
bms = bms.replace(old_stop_mon, new_stop_mon, 1)

bms = bms.replace("startForeground(N_MONITOR, ", "safeStartForeground(N_MONITOR, ")

# Prevent duplicate charge + full alarm when target == 100
old_target_full = """        if (monitor && !targetFired && b.percent >= target) {
            targetFired = true;
            autoDisarmSecurityIfAllowed();
            lastRepeatTime = System.currentTimeMillis();
            fireAlarm(b.percent, "charge");
        }
        if (prefs.getBoolean(Prefs.FULL_CHARGE_ALARM, true) && !fullFired && b.percent >= 100) {
            fullFired = true;
            autoDisarmSecurityIfAllowed();
            lastRepeatTime = System.currentTimeMillis();
            fireAlarm(100, "full");
        }"""
new_target_full = """        boolean fullEnabled = prefs.getBoolean(Prefs.FULL_CHARGE_ALARM, true);
        if (fullEnabled && !fullFired && b.percent >= 100) {
            fullFired = true;
            if (target >= 100) targetFired = true;
            autoDisarmSecurityIfAllowed();
            lastRepeatTime = System.currentTimeMillis();
            fireAlarm(100, "full");
        } else if (monitor && !targetFired && b.percent >= target) {
            targetFired = true;
            autoDisarmSecurityIfAllowed();
            lastRepeatTime = System.currentTimeMillis();
            fireAlarm(b.percent, "charge");
        }"""
assert old_target_full in bms, "BMS target/full anchor not found"
bms = bms.replace(old_target_full, new_target_full, 1)

# Fix cooldown double-speak
old_cd_dup = """            if (prefs.getBoolean(Prefs.COOLDOWN_ALERT_ENABLED, true)) {
                notifyCooldown(b.temperatureC);
                if (!Prefs.isQuietNow(this)) {
                    VoiceAnnouncer.speakOnce(this, VoiceAnnouncer.cooldownText(this));
                }
            }"""
new_cd_dup = """            if (prefs.getBoolean(Prefs.COOLDOWN_ALERT_ENABLED, true)) {
                notifyCooldown(b.temperatureC);
            }"""
assert old_cd_dup in bms, "BMS cooldown double-speak anchor not found"
bms = bms.replace(old_cd_dup, new_cd_dup, 1)

# Fix custom % alerts to strictly follow unified 3-way alertMode
old_custom_fire = """                    int customMode = prefs.getInt(Prefs.CUSTOM_ALERT_MODE, 0);
                    if (customMode == 2) {
                        if (!Prefs.isQuietNow(this)) {
                            VoiceAnnouncer.speakOnce(this, VoiceAnnouncer.alarmSpokenText(this, "milestone", lvl));
                        }
                    } else {
                        fireAlarm(lvl, "milestone");
                    }"""
new_custom_fire = """                    fireAlarm(lvl, "milestone");"""
assert old_custom_fire in bms, "BMS customMode anchor not found"
bms = bms.replace(old_custom_fire, new_custom_fire, 1)

# Quiet-hours check inside notifyCooldown + null-safe NotificationManager
bms = bms.replace(
    "VoiceAnnouncer.speakOnce(this, VoiceAnnouncer.cooldownText(this));",
    "if (!Prefs.isQuietNow(this)) VoiceAnnouncer.speakOnce(this, VoiceAnnouncer.cooldownText(this));"
)
bms = bms.replace(
    "getSystemService(NotificationManager.class).notify(",
    "NotificationManager _nm = getSystemService(NotificationManager.class); if (_nm != null) _nm.notify("
)

# Custom ringtone fallback in startServiceAlarmPlayback
old_bms_ds = """                svcPlayer = new MediaPlayer();
                svcPlayer.setDataSource(this, uri);"""
new_bms_ds = """                svcPlayer = new MediaPlayer();
                try {
                    svcPlayer.setDataSource(this, uri);
                } catch (Exception uriErr) {
                    Uri fallback = RingtoneManager.getDefaultUri(RingtoneManager.TYPE_ALARM);
                    if (fallback == null) fallback = RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION);
                    if (fallback != null) svcPlayer.setDataSource(this, fallback);
                    else throw uriErr;
                }"""
assert old_bms_ds in bms, "BMS svcPlayer setDataSource anchor not found"
bms = bms.replace(old_bms_ds, new_bms_ds, 1)

# Async svcTts session token + dynamic SECURITY_TTS_REPEAT_SEC + live call silence check
old_bms_tts = """                final boolean isSecurity = "theft".equals(type) || "motion".equals(type);
                svcTts = new TextToSpeech(getApplicationContext(), status -> {
                    if (status == TextToSpeech.SUCCESS && svcTts != null) {"""
new_bms_tts = """                final boolean isSecurity = "theft".equals(type) || "motion".equals(type);
                final long myAlarmSession = ++svcAlarmSessionId;
                final TextToSpeech[] ttsHolder = new TextToSpeech[1];
                ttsHolder[0] = new TextToSpeech(getApplicationContext(), status -> {
                    TextToSpeech eng = ttsHolder[0];
                    if (myAlarmSession != svcAlarmSessionId) {
                        try { if (eng != null) { eng.stop(); eng.shutdown(); } } catch (Exception ignored) {}
                        return;
                    }
                    svcTts = eng;
                    if (status == TextToSpeech.SUCCESS && svcTts != null) {"""
assert old_bms_tts in bms, "BMS svcTts init anchor not found"
bms = bms.replace(old_bms_tts, new_bms_tts, 1)

old_bms_rep = """                        if (isSecurity) {
                            Runnable rep = new Runnable() {
                                @Override public void run() {
                                    if (svcTts != null) {
                                        svcTts.speak(msg, TextToSpeech.QUEUE_FLUSH, params, "svc_alarm_tts_rep");
                                        svcAlarmHandler.postDelayed(this, 7000L);
                                    }
                                }
                            };
                            svcAlarmHandler.postDelayed(rep, 7000L);
                        }"""
new_bms_rep = """                        if (isSecurity) {
                            final long repMs = Math.max(4, Math.min(20, prefs.getInt(Prefs.SECURITY_TTS_REPEAT_SEC, 7))) * 1000L;
                            Runnable rep = new Runnable() {
                                @Override public void run() {
                                    if (myAlarmSession != svcAlarmSessionId || svcTts == null) return;
                                    if (Prefs.shouldSilenceForCall(BatteryMonitorService.this)) {
                                        stopServiceAlarmPlayback();
                                        return;
                                    }
                                    try { svcTts.speak(msg, TextToSpeech.QUEUE_FLUSH, params, "svc_alarm_tts_rep"); } catch (Exception ignored) {}
                                    svcAlarmHandler.postDelayed(this, repMs);
                                }
                            };
                            svcAlarmHandler.postDelayed(rep, repMs);
                        }"""
assert old_bms_rep in bms, "BMS security repeat anchor not found"
bms = bms.replace(old_bms_rep, new_bms_rep, 1)

old_bms_stopplay = """    private void stopServiceAlarmPlayback() {
        svcAlarmHandler.removeCallbacksAndMessages(null);"""
new_bms_stopplay = """    private void stopServiceAlarmPlayback() {
        svcAlarmSessionId++;
        svcAlarmHandler.removeCallbacksAndMessages(null);"""
assert old_bms_stopplay in bms, "BMS stopServiceAlarmPlayback anchor not found"
bms = bms.replace(old_bms_stopplay, new_bms_stopplay, 1)

# Clean monitorNotification (zero emojis + live Wattage) + null-safe createChannels
old_bms_notif = """        String schedTag = Prefs.isInScheduleWindow(this) ? " • 📅" : "";
        String text = String.format(Locale.US, "%d%% • %.1f°C • %s • Target %d%%%s",
                b.percent, b.temperatureExactC, b.speedLabel(), target, schedTag);"""
new_bms_notif = """        String schedTag = Prefs.isInScheduleWindow(this) ? (hi ? " • शेड्यूल" : " • Sched") : "";
        String wattTag = b.wattageW > 0.2 ? String.format(Locale.US, " • %.1fW", b.wattageW) : "";
        String text = String.format(Locale.US, "%d%%%s • %.1f°C • %s • Target %d%%%s",
                b.percent, wattTag, b.temperatureExactC, b.speedLabel(), target, schedTag);"""
assert old_bms_notif in bms, "BMS monitorNotification text anchor not found"
bms = bms.replace(old_bms_notif, new_bms_notif, 1)

bms = bms.replace(
    '.setContentTitle(hi ? "⚡ चार्ज अलार्म चालू (हटाते ही बंद)" : "⚡ ChargeAlarm Active (Zero-RAM)")',
    '.setContentTitle(hi ? "चार्ज अलार्म चालू (हटाते ही बंद)" : "ChargeAlarm Active (Zero-RAM)")'
)
bms = bms.replace('? ("⚡ स्मार्ट चार्जिंग विजेट • " + b.percent + "%")', '? ("स्मार्ट चार्जिंग विजेट • " + b.percent + "%")')
bms = bms.replace(': ("⚡ Smart Charging Widget • " + b.percent + "%"))', ': ("Smart Charging Widget • " + b.percent + "%"))')
bms = bms.replace(
    "NotificationManager m = getSystemService(NotificationManager.class);\n            m.createNotificationChannel(",
    "NotificationManager m = getSystemService(NotificationManager.class);\n            if (m == null) return;\n            m.createNotificationChannel("
)

with open(bms_path, "w", encoding="utf-8") as f:
    f.write(bms)
print("OK: BatteryMonitorService.java hardened (all 8 pipeline fixes applied)")

# ------------------------------------------------------------------
# 7. ChargeHistoryStore.java — Session & Alert Deduplication + Zero Emojis
# ------------------------------------------------------------------
chs_path = "app/src/main/java/com/chargealarm/app/ChargeHistoryStore.java"
with open(chs_path, "r", encoding="utf-8") as f:
    chs = f.read()

old_add_sess = """            JSONArray arr = new JSONArray(prefs.getString("sessions", "[]"));
            JSONObject o = new JSONObject();"""
new_add_sess = """            JSONArray arr = new JSONArray(prefs.getString("sessions", "[]"));
            if (arr.length() > 0 && Math.abs(arr.getJSONObject(0).optLong("start", -1L) - start) < 5000L) return;
            JSONObject o = new JSONObject();"""
assert old_add_sess in chs, "ChargeHistoryStore addSession anchor not found"
chs = chs.replace(old_add_sess, new_add_sess, 1)

old_add_alert = """            JSONArray oldArr = new JSONArray(prefs.getString(KEY_ALERTS, "[]"));
            JSONArray newArr = new JSONArray();
            JSONObject obj = new JSONObject();
            obj.put("t", System.currentTimeMillis());"""
new_add_alert = """            long nowMs = System.currentTimeMillis();
            String safeType = (type == null ? "alert" : type);
            JSONArray oldArr = new JSONArray(prefs.getString(KEY_ALERTS, "[]"));
            if (oldArr.length() > 0) {
                JSONObject last = oldArr.optJSONObject(0);
                if (last != null && safeType.equals(last.optString("type")) && Math.abs(nowMs - last.optLong("t", 0L)) < 3000L) {
                    return;
                }
            }
            JSONArray newArr = new JSONArray();
            JSONObject obj = new JSONObject();
            obj.put("t", nowMs);"""
assert old_add_alert in chs, "ChargeHistoryStore addSecurityAlert anchor not found"
chs = chs.replace(old_add_alert, new_add_alert, 1)

for em in ["📱 ", "🚨 ", "🔐 ", "🌡️ ", "🐢 ", "🛡️ "]:
    chs = chs.replace(em, "")

with open(chs_path, "w", encoding="utf-8") as f:
    f.write(chs)
print("OK: ChargeHistoryStore.java hardened (dedupe + zero emojis)")

# ------------------------------------------------------------------
# 8. LockScreenChartRenderer.java — Zero Emojis Clean Typography
# ------------------------------------------------------------------
lsc_path = "app/src/main/java/com/chargealarm/app/LockScreenChartRenderer.java"
with open(lsc_path, "r", encoding="utf-8") as f:
    lsc = f.read()

lsc = lsc.replace('"⚡ " + percent + "%  •  🌡️ "', 'percent + "%  •  "')
lsc = lsc.replace('"🔔 अलार्म सक्रिय ("', '"अलार्म सक्रिय ("').replace('"🔔 Alarm Active ("', '"Alarm Active ("')
lsc = lsc.replace('"🔕 अलार्म बंद"', '"अलार्म बंद"').replace('"🔕 Alarm Off"', '"Alarm Off"')
lsc = lsc.replace('"📱 मोशन ✓"', '"मोशन: चालू"').replace('"📱 Motion ✓"', '"Motion: ON"')
lsc = lsc.replace('"📱 मोशन ✕"', '"मोशन: बंद"').replace('"📱 Motion ✕"', '"Motion: OFF"')
lsc = lsc.replace('(lockOnlyActive ? "🔒 " : "") + (hi ? "🚨 एंटी-थेफ्ट ✓" : "🚨 Theft ✓")',
                  '(lockOnlyActive ? (hi ? "लॉक • " : "Lock • ") : "") + (hi ? "एंटी-थेफ्ट: चालू" : "Theft: ON")')
lsc = lsc.replace('"🚨 एंटी-थेफ्ट ✕"', '"एंटी-थेफ्ट: बंद"').replace('"🚨 Theft ✕"', '"Theft: OFF"')

with open(lsc_path, "w", encoding="utf-8") as f:
    f.write(lsc)
print("OK: LockScreenChartRenderer.java cleaned (zero emojis)")

# ------------------------------------------------------------------
# 9. MainActivity.java — Remove dead customAlertMode methods + strip ALL remaining emojis
# ------------------------------------------------------------------
ma_path = "app/src/main/java/com/chargealarm/app/MainActivity.java"
with open(ma_path, "r", encoding="utf-8") as f:
    ma = f.read()

dead_block = """    private void updateCustomAlertModeLabel() {
        if (customAlertModeLabel == null) return;
        int m = prefs.getInt(Prefs.CUSTOM_ALERT_MODE, 0);
        String modeText = m == 1
                ? tr("केवल अलार्म साउंड", "Alarm Sound Only")
                : (m == 2 ? tr("केवल वॉइस अनाउंसमेंट", "Voice Announcement Only")
                : tr("दोनों (अलार्म + वॉइस)", "Both (Alarm + Voice)"));
        customAlertModeLabel.setText(tr("चुना गया अलर्ट प्रकार: ", "Selected Alert Type: ") + modeText);
    }

    private void showCustomAlertModeDialog() {
        String[] opts = new String[]{
                tr("दोनों (अलार्म + वॉइस)", "Both (Alarm + Voice)"),
                tr("केवल अलार्म साउंड", "Alarm Sound Only"),
                tr("केवल वॉइस अनाउंसमेंट", "Voice Announcement Only")
        };
        int cur = prefs.getInt(Prefs.CUSTOM_ALERT_MODE, 0);
        new AlertDialog.Builder(this)
                .setTitle(tr("कस्टम प्रतिशत अलर्ट प्रकार", "Custom % Alert Type"))
                .setSingleChoiceItems(opts, cur, (d, which) -> {
                    prefs.edit().putInt(Prefs.CUSTOM_ALERT_MODE, which).apply();
                    updateCustomAlertModeLabel();
                    d.dismiss();
                })
                .setNegativeButton(tr("रद्द करें", "Cancel"), null)
                .show();
    }

"""
assert dead_block in ma, "MainActivity dead customAlertMode block not found"
ma = ma.replace(dead_block, "", 1)

# Strip all remaining emojis + orphaned \uFE0F variation selectors in MainActivity.java
for em in ["🔉 ", "💡 ", "💬 ", "🎵 ", "📳 ", "♻️ ", " ✅", "✅ ", "️ ", "\uFE0F"]:
    ma = ma.replace(em, "")

with open(ma_path, "w", encoding="utf-8") as f:
    f.write(ma)
print("OK: MainActivity.java cleaned (dead code removed + 100% zero emojis)")

# ------------------------------------------------------------------
# 10. Smart Zero-RAM Addition: PublicGuardTileService.java (API 24+)
#     + AndroidManifest.xml registration + SettingsSearchEngine keywords
# ------------------------------------------------------------------
tile_path = "app/src/main/java/com/chargealarm/app/PublicGuardTileService.java"
tile_code = """package com.chargealarm.app;

import android.content.SharedPreferences;
import android.os.Build;
import android.service.quicksettings.Tile;
import android.service.quicksettings.TileService;
import android.widget.Toast;

import androidx.annotation.RequiresApi;

/**
 * Zero-RAM Quick Settings Tile to toggle Public Guard Mode directly from Android's notification shade.
 * Managed on-demand by Android OS only when the shade is expanded (0 background RAM when idle).
 */
@RequiresApi(api = Build.VERSION_CODES.N)
public class PublicGuardTileService extends TileService {

    @Override
    public void onStartListening() {
        super.onStartListening();
        updateTileState();
    }

    @Override
    public void onClick() {
        super.onClick();
        try {
            Prefs.ensureDefaults(this);
            SharedPreferences p = Prefs.get(this);
            boolean nextOn = !p.getBoolean(Prefs.PUBLIC_GUARD_ACTIVE, false);
            SharedPreferences.Editor ed = p.edit()
                    .putBoolean(Prefs.PUBLIC_GUARD_ACTIVE, nextOn)
                    .putBoolean(Prefs.SECURITY_DISARMED_SESSION, false);
            if (nextOn) {
                ed.putBoolean(Prefs.ANTITHEFT_ENABLED, true)
                        .putBoolean(Prefs.MOTION_ALARM_ENABLED, true)
                        .putBoolean(Prefs.GUARD_ONLY_WHEN_LOCKED, true);
            }
            ed.apply();
            updateTileState();
            boolean hi = Prefs.isHindi(this);
            Toast.makeText(this,
                    nextOn ? (hi ? "पब्लिक गार्ड चालू (एंटी-थेफ्ट + मोशन सक्रिय)" : "Public Guard ON (Anti-Theft + Motion Active)")
                           : (hi ? "पब्लिक गार्ड बंद" : "Public Guard OFF"),
                    Toast.LENGTH_SHORT).show();
        } catch (Throwable ignored) {}
    }

    private void updateTileState() {
        try {
            Tile tile = getQsTile();
            if (tile == null) return;
            Prefs.ensureDefaults(this);
            boolean on = Prefs.get(this).getBoolean(Prefs.PUBLIC_GUARD_ACTIVE, false);
            boolean hi = Prefs.isHindi(this);
            tile.setState(on ? Tile.STATE_ACTIVE : Tile.STATE_INACTIVE);
            tile.setLabel(hi ? "पब्लिक गार्ड" : "Public Guard");
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                tile.setSubtitle(on ? (hi ? "चालू" : "Active") : (hi ? "बंद" : "Off"));
            }
            tile.updateTile();
        } catch (Throwable ignored) {}
    }
}
"""
with open(tile_path, "w", encoding="utf-8") as f:
    f.write(tile_code)

manifest_path = "app/src/main/AndroidManifest.xml"
with open(manifest_path, "r", encoding="utf-8") as f:
    mf = f.read()

if "PublicGuardTileService" not in mf:
    tile_decl = """        <service
            android:name=".PublicGuardTileService"
            android:icon="@drawable/ic_sec_shield"
            android:label="Public Guard"
            android:permission="android.permission.BIND_QUICK_SETTINGS_TILE"
            android:exported="true">
            <intent-filter>
                <action android:name="android.service.quicksettings.action.QS_TILE" />
            </intent-filter>
        </service>
    </application>"""
    assert "    </application>" in mf, "AndroidManifest </application> anchor not found"
    mf = mf.replace("    </application>", tile_decl, 1)
    with open(manifest_path, "w", encoding="utf-8") as f:
        f.write(mf)

sse_path = "app/src/main/java/com/chargealarm/app/SettingsSearchEngine.java"
with open(sse_path, "r", encoding="utf-8") as f:
    sse = f.read()
old_pg_kw = 'KEYWORD_BANK.put(Prefs.PUBLIC_GUARD_ACTIVE, "public guard mode outdoor bahar safety security antitheft motion chori पब्लिक गार्ड मोड बाहरी सुरक्षा एंटी थेफ्ट मोशन");'
new_pg_kw = 'KEYWORD_BANK.put(Prefs.PUBLIC_GUARD_ACTIVE, "public guard mode outdoor bahar safety security antitheft motion chori quick settings tile notification shade पब्लिक गार्ड मोड बाहरी सुरक्षा एंटी थेफ्ट मोशन क्विक सेटिंग्स टाइल");'
assert old_pg_kw in sse, "SettingsSearchEngine PUBLIC_GUARD_ACTIVE anchor not found"
sse = sse.replace(old_pg_kw, new_pg_kw, 1)
with open(sse_path, "w", encoding="utf-8") as f:
    f.write(sse)
print("OK: PublicGuardTileService (Zero-RAM Quick Settings Tile) added & indexed")

# ------------------------------------------------------------------
# 11. Bump version to v26.1 (versionCode 38)
# ------------------------------------------------------------------
bg_path = "app/build.gradle"
with open(bg_path, "r", encoding="utf-8") as f:
    bg = f.read()
bg = bg.replace("versionCode 37", "versionCode 38").replace("versionName '26.0'", "versionName '26.1'")
with open(bg_path, "w", encoding="utf-8") as f:
    f.write(bg)
print("OK: Bumped to v26.1 (versionCode 38)")
PYEOF
