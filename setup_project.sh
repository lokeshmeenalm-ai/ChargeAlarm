#!/usr/bin/env bash
set -euo pipefail
python3 - << 'PYEOF'
sse_path = "app/src/main/java/com/chargealarm/app/SettingsSearchEngine.java"
with open(sse_path, "r", encoding="utf-8") as f:
    s = f.read()

replacements = {
    "Prefs.DND_AUTO_SYNC": "Prefs.QUIET_AUTO_SYNC_DND",
    "Prefs.FLASHLIGHT_ALERT": "Prefs.FLASHLIGHT_ENABLED",
    "Prefs.AUTO_STOP_MIN": "Prefs.AUTO_STOP_SECONDS",
    "Prefs.SNOOZE_MIN": "Prefs.SNOOZE_MINUTES",
    "Prefs.MOTION_ALERT_ENABLED": "Prefs.MOTION_ALARM_ENABLED",
    "Prefs.MAX_INTRUDER_SELFIES": "Prefs.MAX_INTRUDER_PHOTOS",
    "Prefs.SELFIE_LOCK_SCREEN_ONLY": "Prefs.GUARD_ONLY_WHEN_LOCKED",
    "Prefs.ANTITHEFT_GRACE_SEC": "Prefs.ANTITHEFT_GRACE_SECONDS",
    "Prefs.ANTITHEFT_UNLOCK_WITH_PHONE_LOCK": "Prefs.USE_DEVICE_LOCK",
    "Prefs.AMOLED_BLACK": "Prefs.AMOLED_DARK_MODE",
    "Prefs.LANGUAGE": "Prefs.APP_LANG",
    "Prefs.VOICE_ENABLED": "Prefs.VOICE_ANNOUNCE_ENABLED",
    "Prefs.VOICE_PITCH": "Prefs.TTS_PITCH_PCT",
    "Prefs.VOICE_RATE": "Prefs.TTS_SPEED_PCT",
    "Prefs.GUIDE_VOICE_ENABLED": "Prefs.GUIDED_MODE_ENABLED",
    "Prefs.AUTO_BACKUP_ON_UNPLUG": "Prefs.AUTO_CLOUD_SYNC",
}
for old_k, new_k in replacements.items():
    s = s.replace(old_k, new_k)

with open(sse_path, "w", encoding="utf-8") as f:
    f.write(s)
print("OK: Fixed all Prefs constants in SettingsSearchEngine.java")
PYEOF
