#!/usr/bin/env bash
set -euo pipefail
python3 - << 'PYEOF'
# 1. Fix infinite recursion in MainActivity.recreatePreservingState()
ma_path = "app/src/main/java/com/chargealarm/app/MainActivity.java"
with open(ma_path, "r", encoding="utf-8") as f:
    ma = f.read()

old_rec = "    private void recreatePreservingState() {\n        captureNavStateForRecreate();\n        recreatePreservingState();\n    }"

new_rec = "    private void recreatePreservingState() {\n        captureNavStateForRecreate();\n        super.recreate();\n    }"

assert old_rec in ma, "recreatePreservingState recursive block not found!"
ma = ma.replace(old_rec, new_rec, 1)
with open(ma_path, "w", encoding="utf-8") as f:
    f.write(ma)

# 2. Bump version to v23.1 (versionCode 30)
bg_path = "app/build.gradle"
with open(bg_path, "r", encoding="utf-8") as f:
    bg = f.read()
bg = bg.replace("versionCode 29", "versionCode 30").replace("versionName '23.0'", "versionName '23.1'")
with open(bg_path, "w", encoding="utf-8") as f:
    f.write(bg)

app_path = "app/src/main/java/com/chargealarm/app/ChargeAlarmApp.java"
with open(app_path, "r", encoding="utf-8") as f:
    app_src = f.read()
app_src = app_src.replace('pw.println("ChargeAlarm v23.0 Crash Report");', 'pw.println("ChargeAlarm v23.1 Crash Report");')
with open(app_path, "w", encoding="utf-8") as f:
    f.write(app_src)

print("OK: v23.1 recreatePreservingState crash fix applied cleanly!")
PYEOF
