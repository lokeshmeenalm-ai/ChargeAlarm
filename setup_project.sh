#!/usr/bin/env bash
set -euo pipefail

python3 - << 'EOF_FIX_PREFS'
import pathlib

p = pathlib.Path("app/src/main/java/com/chargealarm/app/Prefs.java")
txt = p.read_text(encoding="utf-8")
dup = '    public static final String LOCKSCREEN_WIDGET_ENABLED = "lockscreen_widget_enabled";\n'
assert txt.count(dup) >= 2, f"Expected duplicate LOCKSCREEN_WIDGET_ENABLED, found {txt.count(dup)}"
txt = txt.replace(dup, "", 1)
p.write_text(txt, encoding="utf-8")
print("Removed duplicate LOCKSCREEN_WIDGET_ENABLED from Prefs.java!")
EOF_FIX_PREFS
