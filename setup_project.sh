#!/usr/bin/env bash
set -euo pipefail

python3 - << 'EOF_FIX_V21'
import pathlib

p = pathlib.Path("app/src/main/java/com/chargealarm/app/MainActivity.java")
txt = p.read_text(encoding="utf-8")
old = "VoiceAnnouncer.connectedText(this)"
new = "VoiceAnnouncer.connectedText(this, pct, Prefs.effectiveTargetPercent(this), -1)"
assert old in txt, "VoiceAnnouncer.connectedText(this) not found"
txt = txt.replace(old, new, 1)
p.write_text(txt, encoding="utf-8")
print("Fixed VoiceAnnouncer.connectedText signature in MainActivity.java!")
EOF_FIX_V21
