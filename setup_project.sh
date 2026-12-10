#!/usr/bin/env bash
set -euo pipefail

python3 - << 'EOF_FIX_V19'
import pathlib, re

ma_p = pathlib.Path("app/src/main/java/com/chargealarm/app/MainActivity.java")
ma_txt = ma_p.read_text(encoding="utf-8")

# Fix the literal newline inside labels[i] = files[i].getName() + "\n" + ...
pattern = re.compile(
    r'labels\[i\] = files\[i\]\.getName\(\) \+ "\s*\n\s*" \+ fmt\.format\(new java\.util\.Date\(files\[i\]\.lastModified\(\)\)\) \+ "[^"]*" \+ kb;'
)
m = pattern.search(ma_txt)
assert m is not None, "broken labels[i] line not found"
fixed = r'labels[i] = files[i].getName() + "\n" + fmt.format(new java.util.Date(files[i].lastModified())) + " - " + kb;'
ma_txt = ma_txt[:m.start()] + fixed + ma_txt[m.end():]

ma_p.write_text(ma_txt, encoding="utf-8")
print("Fixed unclosed string literal in MainActivity.java!")
EOF_FIX_V19
