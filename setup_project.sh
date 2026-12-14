#!/usr/bin/env bash
set -euo pipefail
python3 - << 'PYEOF'
sse_path = "app/src/main/java/com/chargealarm/app/SettingsSearchEngine.java"
with open(sse_path, "r", encoding="utf-8") as f:
    s = f.read()

s = s.replace('q.split("\\s+")', 'q.split("\\\\s+")')
s = s.replace('blob.split("[^\\p{L}\\p{N}%+]+")', 'blob.split("[^\\\\p{L}\\\\p{N}%+]+")')
# Also handle single-backslash literal if python previously unescaped it
s = s.replace('q.split("\s+")', 'q.split("\\\\s+")')
s = s.replace('blob.split("[^\p{L}\p{N}%+]+")', 'blob.split("[^\\\\p{L}\\\\p{N}%+]+")')

with open(sse_path, "w", encoding="utf-8") as f:
    f.write(s)
print("OK: Fixed regex escapes in SettingsSearchEngine.java")
PYEOF
