#!/usr/bin/env bash
set -euo pipefail
python3 - << 'PYEOF'
p = "app/src/main/java/com/chargealarm/app/MainActivity.java"
with open(p, "r", encoding="utf-8") as f:
    s = f.read()
s = s.replace('addAlertModeSelector(theftCard, "motion",', 'addAlertModeSelector(safeCard, "motion",')
s = s.replace('addAlertModeSelector(theftCard, "theft",', 'addAlertModeSelector(safeCard, "theft",')
s = s.replace('addAlertModeSelector(tempCard, "temp",', 'addAlertModeSelector(safeCard, "temp",')
with open(p, "w", encoding="utf-8") as f:
    f.write(s)
print("OK: Fixed safeCard references in MainActivity.java")
PYEOF
