#!/usr/bin/env bash
set -euo pipefail

echo "=== Applying ChargeAlarm v25.3 (Dedicated Public Guard ON/OFF Switch next to Auto-Disarm + Search Index) ==="

python3 - << 'PYEOF'
# ------------------------------------------------------------------
# 1. MainActivity.java — Add dedicated Public Guard ON/OFF switch row
#    right next to AUTO_DISARM_ON_TARGET inside safeCard
# ------------------------------------------------------------------
ma_path = "app/src/main/java/com/chargealarm/app/MainActivity.java"
with open(ma_path, "r", encoding="utf-8") as f:
    ma = f.read()

anchor = """                Prefs.AUTO_DISARM_ON_TARGET, null);"""
addition = """                Prefs.AUTO_DISARM_ON_TARGET, null);
        addSwitchRow(safeCard,
                tr("पब्लिक गार्ड मोड (बाहरी सुरक्षा)", "Public Guard Mode (Outdoor Security)"),
                tr("चालू होने पर एंटी-थेफ्ट व मोशन अलार्म सक्रिय रहते हैं और टारगेट पूरा होने पर भी ऑटो-बंद नहीं होते",
                   "Keeps Anti-Theft & Motion active even after target/100% is reached (stops only on unlock)"),
                Prefs.PUBLIC_GUARD_ACTIVE, () -> {
                    boolean pgOn = prefs.getBoolean(Prefs.PUBLIC_GUARD_ACTIVE, false);
                    prefs.edit()
                            .putBoolean(Prefs.ANTITHEFT_ENABLED, pgOn)
                            .putBoolean(Prefs.MOTION_ALARM_ENABLED, pgOn)
                            .putBoolean(Prefs.GUARD_ONLY_WHEN_LOCKED, true)
                            .putBoolean(Prefs.SECURITY_DISARMED_SESSION, false)
                            .apply();
                    Toast.makeText(this,
                            pgOn ? tr("पब्लिक गार्ड चालू (एंटी-थेफ्ट + मोशन सक्रिय)", "Public Guard ON (Anti-Theft + Motion Active)")
                                 : tr("पब्लिक गार्ड बंद किया गया", "Public Guard turned OFF"),
                            Toast.LENGTH_SHORT).show();
                    recreatePreservingState();
                });"""
if 'tr("पब्लिक गार्ड मोड (बाहरी सुरक्षा)"' not in ma:
    assert anchor in ma, "AUTO_DISARM_ON_TARGET anchor not found in MainActivity.java"
    ma = ma.replace(anchor, addition, 1)

with open(ma_path, "w", encoding="utf-8") as f:
    f.write(ma)
print("OK: MainActivity.java updated with dedicated Public Guard ON/OFF toggle")

# ------------------------------------------------------------------
# 2. SettingsSearchEngine.java — Index PUBLIC_GUARD_ACTIVE
# ------------------------------------------------------------------
sse_path = "app/src/main/java/com/chargealarm/app/SettingsSearchEngine.java"
with open(sse_path, "r", encoding="utf-8") as f:
    sse = f.read()

old_sse = '        KEYWORD_BANK.put(Prefs.AUTO_DISARM_ON_TARGET, "auto disarm target full charge stop security alarm antitheft motion public guard chori band hatana टारगेट फुल सुरक्षा अलर्ट ऑटो बंद एंटी थेफ्ट मोशन");'
new_sse = old_sse + '\n        KEYWORD_BANK.put(Prefs.PUBLIC_GUARD_ACTIVE, "public guard mode outdoor bahar safety security antitheft motion chori पब्लिक गार्ड मोड बाहरी सुरक्षा एंटी थेफ्ट मोशन");'
if "Prefs.PUBLIC_GUARD_ACTIVE" not in sse:
    assert old_sse in sse, "AUTO_DISARM_ON_TARGET search anchor not found"
    sse = sse.replace(old_sse, new_sse, 1)
    with open(sse_path, "w", encoding="utf-8") as f:
        f.write(sse)
print("OK: SettingsSearchEngine.java updated with PUBLIC_GUARD_ACTIVE keywords")

# ------------------------------------------------------------------
# 3. Bump version to v25.3 (versionCode 36)
# ------------------------------------------------------------------
bg_path = "app/build.gradle"
with open(bg_path, "r", encoding="utf-8") as f:
    bg = f.read()
bg = bg.replace("versionCode 35", "versionCode 36").replace("versionName '25.2'", "versionName '25.3'")
with open(bg_path, "w", encoding="utf-8") as f:
    f.write(bg)

app_path = "app/src/main/java/com/chargealarm/app/ChargeAlarmApp.java"
with open(app_path, "r", encoding="utf-8") as f:
    app_src = f.read()
app_src = app_src.replace('pw.println("ChargeAlarm v25.2 Crash Report");', 'pw.println("ChargeAlarm v25.3 Crash Report");')
with open(app_path, "w", encoding="utf-8") as f:
    f.write(app_src)

print("OK: Bumped to v25.3 (versionCode 36)")
PYEOF
